#!/bin/bash
# PokerTH 2.1.12 (cliente QML/Qt 6.8) para PortMaster (porter: Smok) — POC v1.8
# Texas Hold'em contra bots, en espanol sembrado, sin dinero real.
# Qt va empaquetado en pokerth/libs.aarch64 con su loader+glibc propios
# (compilado en Debian trixie arm64, glibc 2.41; Knulli no lo trae).
# Ventana X11 dentro de WestonPack: por defecto crusty_x11egl
# (Qt/xcb usa EGL; crusty traduce esa ventana X11/EGL a SDL2/Mali).
# En v1.6 con crusty_glx_gl4es + xcb_glx, Qt seguia eligiendo EGL
# (libEGL del firmware, sin X11: Cannot find EGLConfig, segfault) y
# el reintento software corria pero no presentaba (pantalla negra,
# solo overlay de bateria; raster X11 no pasa por crusty/SDL).
#
# Ajustes editables (variables de entorno o editar aqui):
#   POKERTH_GL=crusty_x11egl|crusty_glx_gl4es|system
#       Capa GL de WestonPack. Defecto crusty_x11egl (v1.7).
#   POKERTH_RENDER=opengl|software
#       Render QtQuick. software = CPU, solo diagnostico: en v1.6
#       corria pero no presentaba en Weston headless (negro).
#   POKERTH_XCB_GL=xcb_egl|xcb_glx
#       Integracion GL de Qt/xcb. Defecto xcb_egl con la libEGL de
#       crusty (NO la del firmware, que segfaulteo en v1.4/v1.6).
#       Si el intento EGL cae al arrancar, reintento automatico
#       crusty_glx_gl4es+xcb_glx ocultando el plugin EGL de Qt.
#   POKERTH_LANG=es_ES  Idioma sembrado solo en el primer arranque
#       (despues manda Ajustes dentro del juego; config en pokerth/home).
# Salir: Select+Start. Controles: ver README.md / pokerth.gptk.

XDG_DATA_HOME=${XDG_DATA_HOME:-$HOME/.local/share}
if [ -d "/opt/system/Tools/PortMaster/" ]; then
  controlfolder="/opt/system/Tools/PortMaster"
elif [ -d "/opt/tools/PortMaster/" ]; then
  controlfolder="/opt/tools/PortMaster"
elif [ -d "$XDG_DATA_HOME/PortMaster/" ]; then
  controlfolder="$XDG_DATA_HOME/PortMaster"
else
  controlfolder="/roms/ports/PortMaster"
fi

if [ -f "$controlfolder/control.txt" ]; then
  source "$controlfolder/control.txt"
  [ -f "${controlfolder}/mod_${CFW_NAME}.txt" ] && source "${controlfolder}/mod_${CFW_NAME}.txt"
  type get_controls >/dev/null 2>&1 && get_controls
fi
DEVICE_ARCH=${DEVICE_ARCH:-aarch64}
CLIENT="pokerth_qml-client.${DEVICE_ARCH}"
POKERTH_GL=${POKERTH_GL:-crusty_x11egl}
POKERTH_RENDER=${POKERTH_RENDER:-opengl}
POKERTH_XCB_GL=${POKERTH_XCB_GL:-xcb_egl}

SCRIPTDIR="$(cd "$(dirname "$0")" 2>/dev/null && pwd)"
CANDIDATES=""
[ -n "$directory" ] && CANDIDATES="$CANDIDATES /${directory#/}/ports/pokerth"
[ -n "$SCRIPTDIR" ] && CANDIDATES="$CANDIDATES $SCRIPTDIR/pokerth $SCRIPTDIR"
CANDIDATES="$CANDIDATES /userdata/roms/ports/pokerth /roms/ports/pokerth /storage/roms/ports/pokerth"

GAMEDIR=""
for d in $CANDIDATES; do
  if [ -f "$d/$CLIENT" ]; then GAMEDIR="$d"; break; fi
  if [ -f "$d/pokerth/$CLIENT" ]; then GAMEDIR="$d/pokerth"; break; fi
done

if [ -n "$GAMEDIR" ]; then LOGFILE="$GAMEDIR/log.txt"; else LOGFILE="/tmp/pokerth-log.txt"; fi
: > "$LOGFILE" 2>/dev/null || LOGFILE="/tmp/pokerth-log.txt"
exec >>"$LOGFILE" 2>&1

echo "=== PokerTH PortMaster launcher (Smok) POC v1.8 ==="
echo "date: $(date) script: $0"
echo "directory var: ${directory:-<unset>} DEVICE_ARCH: $DEVICE_ARCH CFW: ${CFW_NAME:-<unset>}"
echo "candidates:$CANDIDATES"
echo "GAMEDIR: ${GAMEDIR:-<not found>} GL: $POKERTH_GL render: $POKERTH_RENDER"

if [ -z "$GAMEDIR" ]; then
  echo "ERROR: $CLIENT not found in any candidate directory."
  exit 1
fi
cd "$GAMEDIR" || { echo "ERROR: cannot cd to $GAMEDIR"; exit 1; }
chmod +x "./$CLIENT" "./ld-linux-aarch64.so.1" 2>/dev/null

export HOME="$GAMEDIR/home"
mkdir -p "$HOME"
[ -n "$sdl_controllerconfig" ] && export SDL_GAMECONTROLLERCONFIG="$sdl_controllerconfig"

for gov in /sys/devices/system/cpu/cpu*/cpufreq/scaling_governor; do
  [ -w "$gov" ] && echo performance > "$gov" 2>/dev/null
done

# --- Entorno Qt empaquetado -------------------------------------------
# El loader va en la raiz de GAMEDIR a proposito: Qt deduce la ruta de
# datos de /proc/self/exe (applicationDirPath); si el loader estuviera
# en un subdirectorio, PokerTH buscaria data/ donde no esta.
export QT_QPA_PLATFORM=xcb
export QT_PLUGIN_PATH="$GAMEDIR/qtplugins"
export QML2_IMPORT_PATH="$GAMEDIR/qml"
export QML_IMPORT_PATH="$GAMEDIR/qml"
export QT_QPA_FONTDIR="$GAMEDIR/data/fonts"
export XDG_CACHE_HOME="$GAMEDIR/home/.cache"
mkdir -p "$XDG_CACHE_HOME" "$HOME/.config"
# Sin servidor de accesibilidad ni portal de escritorio en la consola:
export QT_ACCESSIBILITY=0
export NO_AT_BRIDGE=1
if [ "$POKERTH_RENDER" = "software" ]; then
  export QT_QUICK_BACKEND=software
  export QSG_RHI_BACKEND=null
else
  export QSG_RHI_BACKEND=opengl
fi
# Audio: QtMultimedia busca PulseAudio/PipeWire; si el firmware solo
# expone ALSA, el cliente sigue sin sonido (no debe tumbar el juego).
# OJO (v1.6): NADA de ";" en variables pasadas a westonwrap. En v1.5
# QT_LOGGING_RULES llevaba dos reglas separadas por ";" y westonwrap
# re-evalua el comando sin comillas: el ";" partia la linea, el shell
# intentaba ejecutar "qt.qpa.gl=true" como orden y PokerTH ni se
# lanzaba (log RG40XX H 2026-12-17 23:01, Weston OK, cliente ausente).
# Una sola regla, sin metacaracteres de shell en ningun argumento.
export QT_LOGGING_RULES="pokerth.audio.info=true"
export QT_XCB_GL_INTEGRATION="$POKERTH_XCB_GL"

LIBS="$GAMEDIR/libs.${DEVICE_ARCH}"
# libGL/libEGL NO van empaquetadas: las pone WestonPack/crusty o el sistema.
# IMPORTANTE (v1.2): NO exportar $LIBS en LD_LIBRARY_PATH del lanzador.
# Dentro va la glibc 2.41 empaquetada; si la heredan pkill/coreutils,
# gptokeyb o westonwrap (binarios del firmware con su loader), caen con
# "stack smashing"/segfault antes de arrancar Weston (log RG40XX H
# 2026-12-16). Las libs solo llegan al cliente: por --library-path del
# loader propio y por WRAPPED_LIBRARY_PATH, que westonwrap aplica
# unicamente al comando envuelto.
ORIG_LD_LIBRARY_PATH="${LD_LIBRARY_PATH:-}"
WRAPPED_LIBRARY_PATH="$LIBS${ORIG_LD_LIBRARY_PATH:+:$ORIG_LD_LIBRARY_PATH}"
export WRAPPED_LIBRARY_PATH

# --- WestonPack --------------------------------------------------------
weston_dir=/tmp/weston
weston_runtime="weston_pkg_0.2"
if [ -n "$ESUDO" ] || [ -f "$controlfolder/libs/${weston_runtime}.squashfs" ]; then
  $ESUDO mkdir -p "${weston_dir}"
  if [ ! -f "$controlfolder/libs/${weston_runtime}.squashfs" ]; then
    if [ ! -f "$controlfolder/harbourmaster" ]; then
      echo "ERROR: WestonPack runtime missing and no harbourmaster."
      type pm_message >/dev/null 2>&1 && pm_message "This port requires the latest PortMaster to run, please go to https://portmaster.games/ for more info."
      sleep 5
      exit 1
    fi
    $ESUDO $controlfolder/harbourmaster --quiet --no-check runtime_check "${weston_runtime}.squashfs"
  fi
  if [[ "$PM_CAN_MOUNT" != "N" ]]; then
    $ESUDO umount "${weston_dir}" 2>/dev/null
  fi
  $ESUDO mount "$controlfolder/libs/${weston_runtime}.squashfs" "${weston_dir}"
fi

GPTK_PID=""
cleanup() {
  [ -n "$GPTK_PID" ] && kill "$GPTK_PID" 2>/dev/null
}
trap cleanup EXIT INT TERM
# Matar un gptokeyb viejo de otra sesion (mapa anterior) si quedo vivo:
pkill -f "gptokeyb.*pokerth" 2>/dev/null
if [ -n "$GPTOKEYB" ]; then
  $GPTOKEYB "$CLIENT" -c "$GAMEDIR/pokerth.gptk" &
  GPTK_PID=$!
elif command -v gptokeyb >/dev/null 2>&1; then
  gptokeyb "$CLIENT" -c "$GAMEDIR/pokerth.gptk" &
  GPTK_PID=$!
else
  echo "WARNING: gptokeyb not found; gamepad will not work."
fi

type pm_platform_helper >/dev/null 2>&1 && pm_platform_helper "$GAMEDIR/$CLIENT"

# Lanzamiento con loader+glibc empaquetados.
# OJO (v1.3): --library-path SUSTITUYE a LD_LIBRARY_PATH, no se suma.
# En v1.2 eso borraba la ruta GL que westonwrap pone en LD_LIBRARY_PATH
# (gllib_path crusty/gl4es) y el cliente moria al cargar: libGL.so.1
# not found (log RG40XX H 2026-12-17 22:36, Weston y XWayland OK).
# Por eso la ruta incluye explicitamente las carpetas GL de WestonPack
# (las que no existan se ignoran) y las del firmware (/usr/lib64).
WESTON_GL_PATH="/tmp/weston/lib_aarch64/graphics/gl4es_glxpass:/tmp/weston/lib_aarch64/graphics/crusty_glx:/tmp/weston/lib_aarch64/graphics/crusty_x11egl:/tmp/weston/lib_aarch64/graphics/mesa_x11_stub:/tmp/weston/lib_aarch64/extra_wayland:/tmp/weston/lib_aarch64"
# OJO (v1.4): Qt 6.8 de Debian enlaza contra glvnd: pide libOpenGL.so.0
# y libGLX.so.0 (libQt6Gui), pero crusty/WestonPack solo ofrece
# libGL.so.1 (frontend GLX de gl4es). En v1.3 el cliente moria al
# cargar: "libOpenGL.so.0: cannot open shared object file" (log
# RG40XX H 2026-12-17 22:42). La libGL de crusty exporta gl* y glX*,
# asi que basta un shim de nombres: symlinks libOpenGL.so.0 y
# libGLX.so.0 -> libGL.so.1 de crusty, en una carpeta propia que va
# primera en --library-path. Igual para libEGL.so.1 si el firmware
# solo trae libEGL.so sin version. Diagnostico al log por si acaso.
GLSHIM="$GAMEDIR/glshim"
mkdir -p "$GLSHIM"
echo "--- GL libs disponibles (diagnostico v1.4) ---"
for d in /tmp/weston/lib_aarch64/graphics/gl4es_glxpass /tmp/weston/lib_aarch64/graphics/crusty_glx /tmp/weston/lib_aarch64/graphics/crusty_x11egl /tmp/weston/lib_aarch64/graphics/mesa_x11_stub; do
  echo "$d:"; ls "$d" 2>/dev/null | grep -iE '^(libGL|libEGL|libcrusty)' || echo "  (sin libGL/libEGL)"
done
ls /usr/lib64/libEGL* /usr/lib64/libGL* /usr/lib/libEGL* /usr/lib/libGL* 2>/dev/null
CRUSTY_LIBGL=""
for d in /tmp/weston/lib_aarch64/graphics/gl4es_glxpass /tmp/weston/lib_aarch64/graphics/crusty_glx /tmp/weston/lib_aarch64/graphics/mesa_x11_stub; do
  [ -f "$d/libGL.so.1" ] && { CRUSTY_LIBGL="$d/libGL.so.1"; break; }
done
if [ -n "$CRUSTY_LIBGL" ]; then
  ln -sf "$CRUSTY_LIBGL" "$GLSHIM/libOpenGL.so.0"
  ln -sf "$CRUSTY_LIBGL" "$GLSHIM/libGLX.so.0"
  ln -sf "$CRUSTY_LIBGL" "$GLSHIM/libGL.so.1"
  echo "glshim: libOpenGL.so.0/libGLX.so.0/libGL.so.1 -> $CRUSTY_LIBGL"
else
  echo "WARNING: no se encontro libGL.so.1 de crusty; sin shim glvnd"
fi
# v1.7: libEGL debe ser la de crusty_x11egl (frontend EGL->SDL/Mali),
# no la del firmware (Mali sin plataforma X11: Cannot find EGLConfig).
for e in /tmp/weston/lib_aarch64/graphics/crusty_x11egl/libEGL.so.1 /tmp/weston/lib_aarch64/graphics/crusty_x11egl/libEGL.so /usr/lib64/libEGL.so.1 /usr/lib/libEGL.so.1 /usr/lib64/libEGL.so /usr/lib/libEGL.so; do
  [ -f "$e" ] && { ln -sf "$e" "$GLSHIM/libEGL.so.1"; echo "glshim: libEGL.so.1 -> $e"; break; }
done
RUN=( "$GAMEDIR/ld-linux-aarch64.so.1" --library-path "$GLSHIM:$LIBS:$WESTON_GL_PATH:/usr/lib64:/lib/aarch64-linux-gnu:/usr/lib/aarch64-linux-gnu:/usr/lib" "$GAMEDIR/$CLIENT" )

run_once() {
  echo "--- launching PokerTH 640x480 WestonPack $POKERTH_GL render=$POKERTH_RENDER xcb_gl=$QT_XCB_GL_INTEGRATION ---"
  echo "Partida local contra bots: Partida local en el menu principal."
  if [ -x "$weston_dir/westonwrap.sh" ]; then
    $ESUDO env WRAPPED_LIBRARY_PATH="$WRAPPED_LIBRARY_PATH" \
      $weston_dir/westonwrap.sh headless noop kiosk "$POKERTH_GL" \
      HOME="$HOME" XDG_CACHE_HOME="$XDG_CACHE_HOME" \
      QT_QPA_PLATFORM=xcb QT_PLUGIN_PATH="$QT_PLUGIN_PATH" \
      QT_XCB_GL_INTEGRATION="$QT_XCB_GL_INTEGRATION" \
      QML2_IMPORT_PATH="$QML2_IMPORT_PATH" QML_IMPORT_PATH="$QML_IMPORT_PATH" \
      QT_QPA_FONTDIR="$QT_QPA_FONTDIR" QSG_RHI_BACKEND="$QSG_RHI_BACKEND" \
      QT_QUICK_BACKEND="${QT_QUICK_BACKEND:-}" QT_ACCESSIBILITY=0 NO_AT_BRIDGE=1 \
      QT_LOGGING_RULES="$QT_LOGGING_RULES" \
      "${RUN[@]}"
    CODE=$?
    $ESUDO $weston_dir/westonwrap.sh cleanup
  else
    echo "WARNING: WestonPack not available, trying direct launch (diagnostic)."
    "${RUN[@]}"
    CODE=$?
  fi
}
# OJO (v1.5): en v1.4 el cliente ya arrancaba (audio OK) pero Qt/xcb
# eligio la integracion EGL: la libEGL del firmware (Mali, sin X11)
# devolvio "Cannot find EGLConfig" y segfault. crusty es GLX/gl4es,
# asi que se fuerza xcb_glx. Y si aun asi segfaultea al arrancar
# (westonwrap enmascara el codigo, se mira el log), reintento unico
# en software rendering CPU para no dejar al usuario sin juego.
EGL_PLUGIN="$GAMEDIR/qtplugins/xcbglintegrations/libqxcb-egl-integration.so"
[ -f "$EGL_PLUGIN.off" ] && mv "$EGL_PLUGIN.off" "$EGL_PLUGIN"
LOGMARK=$(wc -l < "$LOGFILE" 2>/dev/null || echo 0)
run_once
# Reintento si segfaultea O si el cliente ni llego a imprimir su BOOT
# (en v1.5 el comando ni se ejecuto y no hubo segfault que detectar).
SEGMENT=$(tail -n +"$((LOGMARK+1))" "$LOGFILE" 2>/dev/null)
# v1.7: el reintento software de v1.5/v1.6 corria pero no presentaba
# (negro con overlay de bateria): raster X11 no pasa por crusty/SDL.
# Reintento util: la otra capa GL. Si EGL/crusty_x11egl cae, GLX/gl4es
# ocultando el plugin EGL de Qt para que xcb_glx no recaiga en EGL
# (en v1.6 QT_XCB_GL_INTEGRATION=xcb_glx no basto: eligio EGL igual).
if [ "$POKERTH_RENDER" != "software" ] && { echo "$SEGMENT" | grep -q "Segmentation fault" || ! echo "$SEGMENT" | grep -q "PokerTH QML client starting"; }; then
  if [ "$POKERTH_GL" != "crusty_glx_gl4es" ]; then
    echo "--- sin arranque limpio con $POKERTH_GL/$QT_XCB_GL_INTEGRATION; reintento crusty_glx_gl4es+xcb_glx sin plugin EGL ---"
    POKERTH_GL=crusty_glx_gl4es
    export QT_XCB_GL_INTEGRATION=xcb_glx
    [ -f "$EGL_PLUGIN" ] && mv "$EGL_PLUGIN" "$EGL_PLUGIN.off"
    run_once
    [ -f "$EGL_PLUGIN.off" ] && mv "$EGL_PLUGIN.off" "$EGL_PLUGIN"
  fi
fi
if [[ "$PM_CAN_MOUNT" != "N" ]]; then
  $ESUDO umount "${weston_dir}" 2>/dev/null
fi
echo "PokerTH exited with code $CODE"
cleanup
type pm_finish >/dev/null 2>&1 && pm_finish
exit $CODE
