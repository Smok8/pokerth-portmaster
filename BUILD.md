# 🔨 BUILD — reproducir PokerTH para PortMaster

Porter: **Smok**. Upstream: PokerTH **2.1.12**, tag `v2.1.12`,
commit `99e25e3d99013272fca724f4979cb5f8b081abf6`,
https://github.com/pokerth/pokerth (AGPL-3.0).

## Requisitos upstream

Qt ≥ 6.7, Boost ≥ 1.83, C++23, protobuf, OpenSSL. Ni Ubuntu 24.04
(Qt 6.4) ni Ubuntu 22.04 (Qt 6.2) cumplen: la compilación es **nativa
aarch64** en un servidor ARM dentro de Docker `debian:trixie-slim`
(Qt 6.8.2, Boost 1.83.0, gcc 14, glibc 2.41), sin tocar el sistema
anfitrión.

## Pasos

```sh
# 1. Fuente + parche en ~/pokerth-build/
git clone https://github.com/pokerth/pokerth ~/pokerth-build/src
cd ~/pokerth-build/src && git checkout v2.1.12
git apply /ruta/a/patches/portmaster.patch   # ver COMO-SE-HIZO.md §3 y v1.8

# 2. Compilar (Docker trixie aarch64; 252 pasos Ninja, BUILD_OK)
sudo docker run --rm -v "$HOME/pokerth-build:/work" -w /work \
  debian:trixie-slim bash /work/build-oracle.sh

# 3. Bundle: cierre ldd dereferenciado de Qt/glibc, sin libGL/libEGL
sudo docker run --rm -v "$HOME/pokerth-build:/work" -w /work \
  pokerth-build:trixie bash /work/bundle-oracle.sh

# 4. Empaquetar determinista + validador autoinstall
python3 scripts/assemble.py
```

Scripts en [scripts/](scripts/): `build-oracle.sh`, `bundle-oracle.sh`,
`assemble.py`, `test-oracle.sh`, `interact-v18.sh` (regresión solo
teclado en Xvfb 640×480: menú, configuración con scroll, mesa,
cantidad de apuesta, F1/F2/F3, Esc).

## Decisiones clave (detalle en COMO-SE-HIZO.md)

- **Cliente QML**, no Widgets: QML mesa ~380 MB RSS (viable en 1 GB),
  Widgets 92,5 MB pero discontinuado y su mesa 1024×621 no cabe en
  480 de alto. Widgets queda como plan B documentado, no se empaqueta.
- **Layout móvil forzado** (`isMobile: true`, ventana 640×480
  fullscreen): el layout de escritorio exige alto mínimo 600.
- **Datos recortados** 108 MB → ~8 MB: fuera datos solo-Widgets,
  traducciones Widgets, sonidos duplicados y temas con IP de terceros;
  5 mesas, 4 mazos, 6 reversos; fondos a 960 px.
- **Qt + glibc 2.41 empaquetados** (cierre ldd, stripped); **sin**
  libGL/libEGL/libGLX/libgbm/libdrm: las pone WestonPack/crusty o el
  sistema Mali. El loader va en la raíz de `pokerth/` porque Qt deduce
  la ruta de datos de `/proc/self/exe`.
- **Nunca exportar `LD_LIBRARY_PATH`** con las libs empaquetadas: la
  glibc 2.41 ajena tumbaba los binarios del firmware (v1.2). Las libs
  llegan solo al cliente vía `--library-path` del loader propio +
  `WRAPPED_LIBRARY_PATH` de westonwrap, incluyendo explícitamente las
  carpetas GL de WestonPack (v1.3) y un shim glvnd
  `libOpenGL.so.0`/`libGLX.so.0` → `libGL.so.1` de crusty (v1.4).
- **GL de serie**: `crusty_x11egl` + `QT_XCB_GL_INTEGRATION=xcb_egl`
  con la libEGL de crusty (v1.7); reintento automático
  `crusty_glx_gl4es`+`xcb_glx` ocultando el plugin EGL de Qt. El
  render software corre pero no presenta en Weston headless: solo
  diagnóstico.
- Ojo con westonwrap: re-evalúa el comando sin comillas; ningún
  argumento puede llevar `;` ni espacios (v1.6).
- `port.json` `version: 4` fijo (esquema PortMaster, no versión del
  paquete) y `reqs: []` (son requisitos de hardware, no runtimes;
  v1.1). Pasar el validador autoinstall antes de entregar.
- Paquete determinista (zip con fechas fijas y orden estable):
  reempaquetar con `assemble.py` da el mismo MD5.

## Pruebas por capa

Build nativo aarch64 → bundle (cierre ldd, sin symlinks, GLIBC máx
2.41) → GUI Xvfb 640×480 solo-teclado (menú en español, config,
mesa contra 5 bots, F1/F2/F3, cantidad con cruceta) → paquete
(validador, portada 640×480) → **hardware RG40XX H real**: v1.8
confirmada perfecta en partida local (2026-12-18). LAN/online sin
probar en consola. La regresión en servidor valida lógica y foco;
rótulos físicos y Mali los confirma la consola.
