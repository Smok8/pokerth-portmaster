#!/bin/bash
# Recoge el cierre de librerias + plugins Qt + modulos QML desde el
# contenedor Debian trixie, en /work/bundle/pokerth/ (estructura final).
set -eu
# Plugin SVG (cartas .svg): sin el, QML da 'Unsupported image format'
[ -f /usr/lib/aarch64-linux-gnu/qt6/plugins/imageformats/libqsvg.so ] || { apt-get update -qq && apt-get install -y -qq --no-install-recommends qt6-svg-plugins; }
SRC=/work/build/bin/pokerth_qml-client
OUT=/work/bundle/pokerth
LIBS=$OUT/libs.aarch64
rm -rf /work/bundle
mkdir -p "$LIBS" "$OUT/qtplugins" "$OUT/qml"
cp "$SRC" "$OUT/pokerth_qml-client.aarch64"
cp /work/build/bin/pokerth_client /work/bundle/pokerth_client.widgets.aarch64 || true

# Librerias que NO se empaquetan: GL/EGL/GBM/DRM las pone WestonPack o
# el sistema (Mali); mezclar las de Mesa/Debian romperia el render.
EXCLUDE='libGL\.|libEGL\.|libGLX\.|libOpenGL\.|libGLES|libgbm\.|libdrm\.|libvulkan|libva\.|libva-|libvdpau|libX11-xcb|libGLdispatch|libOpenCL'
copy_closure() {
  # $1 = fichero ELF; copia su ldd (dereferenciado) a $LIBS
  ldd "$1" 2>/dev/null | awk '/=> \//{print $3} /^\//{print $1}' | sort -u | while read -r lib; do
    base=$(basename "$lib")
    echo "$base" | grep -qE "$EXCLUDE" && continue
    [ -f "$LIBS/$base" ] || cp -L "$lib" "$LIBS/$base"
  done
}
copy_closure "$SRC"

QTPLUG=/usr/lib/aarch64-linux-gnu/qt6/plugins
for d in platforms imageformats iconengines sqldrivers tls xcbglintegrations platforminputcontexts multimedia; do
  if [ -d "$QTPLUG/$d" ]; then
    mkdir -p "$OUT/qtplugins/$d"
    # Solo plugins utiles: fuera wayland/eglfs/offscreen/minimal, gstreamer si pesa
    for so in "$QTPLUG/$d"/*.so; do
      b=$(basename "$so")
      case "$b" in
        *wayland*|*eglfs*|*offscreen*|*minimal*|*vnc*|*linuxfb*|*gstreamer*|*qmysql*|*qpsql*|*qodbc*|*qtiff*|*qwebp*|*qicns*|*qtga*|*qwbmp*|*qmng*|*qvkkhr*|*ibus*|*qgif*|*qico*|*certonly*) echo "skip plugin $b"; continue;;
      esac
      cp -L "$so" "$OUT/qtplugins/$d/$b"
      copy_closure "$so"
    done
  fi
done

QMLSRC=/usr/lib/aarch64-linux-gnu/qt6/qml
for m in QtQuick QtQml QtCore; do
  [ -d "$QMLSRC/$m" ] && cp -rL "$QMLSRC/$m" "$OUT/qml/"
done
# Cierre de los plugins QML copiados
find "$OUT/qml" -name '*.so' | while read -r so; do copy_closure "$so"; done
# Fuera modulos QML no usados y pesados si existen
# OJO: QtQuick.VectorImage SI se usa (SvgIcon con Qt>=6.8) y Shapes/Timeline
# pueden entrar por Controls: no recortar a ciegas, lo decide la prueba GUI.
rm -rf "$OUT/qml/QtQuick/Particles" "$OUT/qml/QtQuick/Scene3D" 2>/dev/null || true

# glibc 2.41 propia: loader en raiz de GAMEDIR (ver lanzador) + NSS/DNS
cp -L /lib/aarch64-linux-gnu/ld-linux-aarch64.so.1 "$OUT/ld-linux-aarch64.so.1"
for l in libc.so.6 libm.so.6 libdl.so.2 libpthread.so.0 librt.so.1 \
         libresolv.so.2 libnss_dns.so.2 libnss_files.so.2 libutil.so.1; do
  [ -f "/lib/aarch64-linux-gnu/$l" ] && cp -L "/lib/aarch64-linux-gnu/$l" "$LIBS/$l"
done

cat > "$OUT/qt.conf" <<'EOF'
[Paths]
Prefix = .
Plugins = qtplugins
Imports = qml
Qml2Imports = qml
EOF

# Strip binario y librerias (sin tocar el loader)
strip "$OUT/pokerth_qml-client.aarch64" || true
find "$LIBS" "$OUT/qtplugins" "$OUT/qml" -name '*.so*' -type f -exec strip {} + 2>/dev/null || true
chmod +x "$OUT/pokerth_qml-client.aarch64" "$OUT/ld-linux-aarch64.so.1"

echo "=== bundle sizes ==="
du -sh "$OUT" "$LIBS" "$OUT/qtplugins" "$OUT/qml"
ls "$LIBS" | wc -l; ls -S "$LIBS" | head -20
du -sh "$LIBS"/* | sort -h | tail -20
echo "=== ldd with bundled loader ==="
"$OUT/ld-linux-aarch64.so.1" --library-path "$LIBS" --list "$OUT/pokerth_qml-client.aarch64" 2>&1 | head -60
echo BUNDLE_OK
