# 🛠️ PokerTH a PortMaster — cómo se hizo

Porter público: **Smok**. Destino: RG40XX H (Allwinner H700, Mali-G31,
1 GB RAM, 640×480, Knulli, doble stick). Fecha: 2026-12-16.
Estado: v1.8 confirmada en RG40XX H (2026-12-18), partida local contra bots perfecta según prueba en hardware. LAN/online sin probar en consola.

## 1. Verificaciones previas

- **PortMaster**: buscado el 2026-12-16 por `pokerth`, `poker` y
  `poker-th` en portmaster.games y por `poker`/`pokerth` en el árbol del
  repo del catálogo `PortsMaster/PortMaster-New`: sin resultados. Ausencia
  muy probable, no absoluta (catálogo de 1.500+ ports, árbol truncado en
  la API): rebuscar en la app de la consola antes de publicar.
- **Upstream**: PokerTH **2.1.12** (2026-11-30), tag `v2.1.12`, commit
  `99e25e3d99013272fca724f4979cb5f8b081abf6`, repo
  https://github.com/pokerth/pokerth. La operación completa de teclado
  (foco visible, Enter/Esc, F1–F5) llegó en la 2.1.9 y sigue en la
  2.1.12; el cliente Qt Widgets quedó discontinuado en la 2.1.9
  (bugfix 2.1.9.4 dentro de la 2.1.12).
- **Español**: `src/gui/qt6-qml/i18n/pokerth_es_ES.ts` medido: 1024/1024
  cadenas finished, 0 unfinished, 0 vacías. Sembrado por parche de
  defecto `Language=es_ES` (ver §3); cambiable en ajustes.
- **Licencias**: código AGPL-3.0 (`COPYING`, con permiso adicional
  OpenSSL §7 en cabeceras). Assets: `data/data-copyright.txt` auditado —
  mazos default/default4c LGPL-3.0, fuentes DejaVu (libre) y Noto Color
  Emoji (OFL 1.1), Inter (OFL, embebida), sonidos donados/KDE, avatares
  donados/Wikimedia, mesas saloon/disco/greencasino con fondo generado
  con IA según el propio archivo. Recorte (§4) fuera los temas con IP de
  terceros más clara (discworld, star_trek, matrix, pirates, wanted,
  bbc_anthem, mile_high_club, terminus_hotel_2, danuxi, ivoire-chene,
  lemming, mute/mute2, tripsixes, xanax) y el mazo discworld (5,6 MB).
  Qt 6.8 de Debian: LGPL-3.0/GPL, textos en `pokerth/licenses/`.
  Redistribuible con créditos y fuentes enlazadas; no es un paquete
  «sin licencias», es AGPL con assets auditados.

## 2. QML o QtWidgets: decisión con evidencia

Requisitos upstream: Qt ≥ 6.7, Boost ≥ 1.83, C++23, protobuf, OpenSSL.
Ni el contenedor x86 (Ubuntu 24.04, Qt 6.4) ni el servidor ARM (Ubuntu 22.04,
Qt 6.2, gcc 11) cumplen. Compilación **nativa aarch64 en un servidor ARM aarch64**
dentro de Docker `debian:trixie-slim` (Qt 6.8.2, Boost 1.83.0, gcc 14,
glibc 2.41), en `~/pokerth-build/`, sin tocar el sistema anfitrión
ni MTProxy/OpenVPN. Se compilaron los dos clientes para comparar:
`pokerth_qml-client` y `pokerth_client` (Widgets).

Evidencia RAM (Xvfb 640×480 en un servidor ARM aarch64, render OpenGL/llvmpipe, RSS
del proceso): QML menú 296–298 MB, configuración de partida local
301 MB, **mesa contra bots 380 MB** (383 MB tras una acción F2);
Widgets menú **92,5 MB**. Conclusión: el QML es pesado pero viable en
1 GB (mesa ~380 MB + WestonPack/sistema, con margen), así que se
empaqueta el QML. El Widgets queda como plan B documentado si en
hardware hubiera OOM o pantalla negra: es 4× más ligero, pero exige
restaurar sus datos `gfx/gui`+`gfx/cards` recortados y escalar su mesa
1024×621.

El QML además escala de móvil a escritorio y es el cliente vivo; el
Widgets está discontinuado y su mesa 1024×621 no cabe en 480 de alto
sin escalar. La POC va con QML y el binario Widgets no se empaqueta.

## 3. Parches (`patches/portmaster.patch`, 5 archivos)

1. `config/Responsive.qml`: `isMobile: true`. En escritorio el cliente
   exige `minimumHeight: 600` > 480 del panel y usa layout de escritorio;
   como «móvil» usa layout compacto de teléfono en horizontal
   (phoneLandscape, action bar compacta), que es el que cabe.
2. `pokerth.qml`: ventana 640×480 (antes 1024×621) y
   `visibility: Window.FullScreen`.
3. `config/configfile.cpp` (solo valores por defecto de primer arranque,
   todo cambiable en ajustes y persistente en `pokerth/home/.pokerth/`):
   `Language=es_ES`, `DarkMode=1` (sin tema de sistema en consola),
   `QmlReduceEffects=1` (sin sombras/glow en Mali/software),
   `NumberOfPlayers=6` (asientos legibles a 640×480; hasta 10 en ajustes).

4. `components/SafeAreaInsets.qml`: insets a 0. `SafeArea` es tipo de
   Qt 6.9; con Qt 6.8 daba ReferenceError en cada arranque (inofensivo,
   pero ruido en el log y valores undefined).
5. `config/Parameters.qml`: `guideOffered: true`. La oferta de la
   «Ayuda del As» tapaba el menú en el primer arranque y su foco no
   salía con Shift+Tab en la prueba; la ayuda sigue activable en ajustes.

Sin parches de motor ni de red. Motor IA 4 de serie (Monte Carlo
4.000–8.000 muestras por decisión de bot): en H700 puede notarse entre
acciones; en ajustes de partida local se puede bajar al motor clásico.

## 4. Recorte de datos (108 MB → ~8 MB)

Fuera: `data/gfx/gui` + `data/gfx/cards` (solo Widgets, 23 MB),
`data/translations` (Widgets; QML lleva i18n embebida), `data/sounds`
(embebidos en recursos QML, `qtaudioplayer` los prefiere),
`data/fonts/NotoColorEmoji.ttf` (11 MB, duplicada embebida; queda
DejaVuSans-Bold). Temas: 5 mesas (default, saloon, disco, greencasino,
teal), 4 mazos (default, default4c, bella_union_4c, nobus_4c_classic),
6 reversos. Fondos de mesa reducidos a 960 px de ancho y previews a
480 px (textura 1980×1200 ≈ 9,5 MB RAM → 960×582 ≈ 2,2 MB).
Quedan avatares, `data/misc` (AGPL, cacert, third-party) y
`data-copyright.txt`.

## 5. Empaquetado Qt + glibc

Qt no está en Knulli ni en WestonPack: va empaquetado como en el
AppImage oficial (~215 MB x86_64), recortado al cierre real:
`libs.aarch64/` (ldd dereferenciado del binario y de cada plugin/módulo
QML, sin symlinks), `qtplugins/` (xcb, xcb-glx/egl, png/jpeg/svg,
sqlite, tls/openssl, multimedia) y `qml/` (QtQuick, QtQml, QtCore con
Controls/Layouts/Effects/VectorImage — VectorImage sí se usa, SvgIcon
con Qt ≥ 6.8). **No** se empaquetan libGL/libEGL/libGLX/libgbm/libdrm:
las pone WestonPack/crusty o el sistema Mali; las de Mesa/Debian
romperían el render. Todo stripped.

glibc 2.41 de trixie tampoco está en Knulli: loader + libc/libm/libdl/
libpthread/librt/libresolv/NSS empaquetados (receta Hurry Curry). El
loader va en la **raíz** de `pokerth/` a propósito: Qt deduce la ruta
de datos de `/proc/self/exe`; con el loader en un subdirectorio,
PokerTH buscaría `data/` donde no está. Riesgo conocido: el nombre de
proceso que ve gptokeyb es el del loader, así que el kill-switch
Select+Start puede no reconocerlo; salir por menú (B/Esc) siempre
debería funcionar. Sin confirmar en hardware.

Lanzador `PokerTH.sh`: detección defensiva de GAMEDIR (PortMaster
aplana), log antes de cualquier salida, HOME/config dentro del port,
WestonPack `headless noop kiosk crusty_glx_gl4es` de serie (Qt de
Debian usa GLX de escritorio; gl4es lo traduce a GLES), con
`WRAPPED_LIBRARY_PATH` a nuestras libs. Overrides editables:
`POKERTH_GL=crusty_x11egl` si la mesa sale negra,
`POKERTH_RENDER=software` solo diagnóstico CPU (ojo: con render por
software y Weston headless puede no presentarse nada; es para aislar
fallos de GL, no una vía jugable garantizada).

## 6. Controles (cadena completa)

Físico RG40XX (rótulos Nintendo) → evdev H700 → gptokeyb por posición
(a=sur=rótulo B, b=este=rótulo A, x=oeste=rótulo Y, y=norte=rótulo X)
→ teclas → PokerTH. Por eso el `.gptk` va cruzado en los dos pares:
rótulo A (`b=enter`) confirma, rótulo B (`a=esc`) atrás, rótulo X
(`y=f2`) pasa/iguala, rótulo Y (`x=f1`) se retira, R2=F3 apuesta/sube,
L2=F4 all-in, R1=Tab / L1=Shift+Tab foco, cruceta y stick izquierdo
flechas, stick derecho cursor + R3 clic de respaldo, Select=Alt+S
ajustes, Start=Esc, Select+Start salir. Atajos según
`docs/qml_client_keyboard_shortcuts.md` de upstream.
Verificación en Xvfb con xdotool (solo teclado): Tab mueve el foco
visible del menú a «Iniciar partida local», Enter abre la configuración
(6 jugadores sembrados), Enter arranca la mesa contra 5 bots, F2 iguala
la ciega y los bots actúan (subida a $210 vista en captura), F1/Esc
responden sin colgar. Capturas en `tests/`.
Rótulos físicos en hardware: sin confirmar (la emulación no caza un
mapeo invertido; contrastado contra evdev H700 conocido y los ports
Valyria/OpenArena).

## 7. Pruebas por capa (qué prueba cada una y qué no)

- **Build**: 252 pasos Ninja en un servidor ARM aarch64 (Docker trixie aarch64),
  `BUILD_OK`; binario QML aarch64 32 MB, Widgets 7,4 MB. Prueba: compila
  nativo con Qt 6.8.2/Boost 1.83. No prueba: nada de Mali/Knulli.
- **Bundle**: cierre ldd dereferenciado, sin symlinks ni `.so` diminutos,
  sin libGL/libEGL/libGLX/libGLdispatch/libOpenCL empaquetadas, GLIBC
  máx 2.41 con loader propio. Fallos cazados aquí: faltaba el plugin
  SVG de Qt (`qt6-svg-plugins`, cartas `.svg` daban «Unsupported image
  format») y `QSG_RHI_BACKEND=software` no es un valor válido (el
  software es `QT_QUICK_BACKEND=software`).
- **GUI Xvfb 640×480** (contenedor con solo el bundle + Xvfb/llvmpipe):
  menú en español legible, config local, mesa 6 jugadores con cartas
  SVG, F2/F1/Esc, config sembrada verificada en `config.xml`
  (es_ES, DarkMode 1, QmlReduceEffects 1, NumberOfPlayers 6). RSS en
  §2. Prueba: lógica, datos recortados, foco de teclado y RAM en
  servidor. No prueba: WestonPack, gl4es/Mali, rótulos físicos, audio
  (sin dispositivo en Xvfb: «No audio devices», el cliente sigue),
  rendimiento en H700 (servidor ARM es Ampere, mucho más rápido).
- **Paquete**: `pokerth-portmaster-v1.zip`, 135.473.150 bytes, 1.232
  entradas, MD5 `cd7d8f7392f43d96bab13d3c2ddca6c7`, SHA-256
  `23b8c0b3541d7e96c7a7c71708437c66eb80df939340166887b2361428ffb4a1`.
  Determinista (reempaquetar con `assemble.py` da el mismo MD5),
  validador autoinstall OK, `port.json` version=4, portada 640×480 con
  título en raíz y en `pokerth/`, `bash -n` del lanzador OK.

No probado: RG40XX H real (WestonPack/Mali-G31, gl4es con QtQuick,
rótulos A/B, audio ALSA/PipeWire, legibilidad, rendimiento IA),
LAN/online, descarga de WestonPack al primer arranque, kill-switch de
gptokeyb con loader. Online no se promete: el servidor oficial solo
acepta la release QML actual y la anterior, y eso no se ha verificado
desde la consola.

## 8. Reproducir

```sh
# En el servidor ARM (o cualquier aarch64 con Docker):
#   fuente v2.1.12 + patches/portmaster.patch en ~/pokerth-build/
sudo docker run --rm -v "$HOME/pokerth-build:/work" -w /work \
  debian:trixie-slim bash /work/build-oracle.sh
sudo docker run --rm -v "$HOME/pokerth-build:/work" -w /work \
  pokerth-build:trixie bash /work/bundle-oracle.sh   # o imagen equivalente
```

Scripts en el taller: `build-oracle.sh`, `bundle-oracle.sh`,
`test-oracle.sh`, `assemble.py`. Paquete determinista (zip con fechas
fijas y orden estable): reempaquetar da el mismo MD5.
`port.json` version=4 fijo (esquema PortMaster, no versión del paquete)
y validador `autoinstall-check.py` antes de entregar.

## v1.1 (2026-12-16) — reqs de port.json

Mismo fallo que Hurry Curry! v1, cazado antes de que Smok lo
probara: `attr.reqs: ["weston_pkg_0.2"]` hace que PortMaster declare
el port incompatible, porque `reqs` son requisitos de hardware, no
runtimes. v1.1 solo cambia `port.json` a `reqs: []`:
`pokerth-portmaster-v1.1.zip`, MD5 `b48b63a90d7e114578f9df4f9837397e`,
validador autoinstall OK. El validador ahora rechaza reqs desconocidos.

## v1.2 (2026-12-17) — arranque en Knulli: LD_LIBRARY_PATH aislado

Probado en hardware: la v1.1 en la RG40XX H y no arrancaba; log de consola recibido (5408 bytes).
Síntoma: `pkill` aborta con stack smashing y prácticamente cada binario
del sistema que invoca westonwrap (pgrep, rm, ln, mkdir, sleep, chmod,
seatd, wp_weston) cae con segfault; PokerTH ni llega a ejecutarse y el
lanzador sale con código 0.

Causa: el lanzador exportaba `LD_LIBRARY_PATH=$LIBS:...` para todo el
proceso. En `libs.aarch64/` va la glibc 2.41 empaquetada; los binarios
del firmware se lanzan con el loader de Knulli pero cargan esa libc
ajena, incompatible con su loader (en un servidor ARM aarch64 se reproduce la clase:
`/bin/true` y `pgrep` con `LD_LIBRARY_PATH=libs.aarch64` mueren con
symbol lookup error `__tunable_is_initialized` GLIBC_PRIVATE; en Knulli
se manifiesta como stack smashing/segfault).

Arreglo v1.2 (solo `PokerTH.sh` + README): no exportar LD_LIBRARY_PATH
en el lanzador ni pasarlo a westonwrap. Las libs empaquetadas llegan
solo al cliente por dos vías que ya existían: `--library-path` del
loader propio y `WRAPPED_LIBRARY_PATH`, que westonwrap aplica únicamente
al comando envuelto. Así pkill/gptokeyb/westonwrap usan la glibc del
firmware y libGL/libEGL siguen viniendo de crusty/WestonPack sin que
nuestro LD pise su ruta.

Pruebas: `bash -n` OK; reproducción de la contaminación y sistema OK
sin LD en un servidor ARM aarch64; arranque GUI del cliente sin LD global en
contenedor limpio Xvfb (ver informe de entrega). Sin probar aún en la
RG40XX H real: Weston/Mali, rótulos, audio y legibilidad siguen
pendientes de su confirmación.

## v1.3 (2026-12-17) — libGL de crusty en --library-path

Probado en hardware: v1.2: Weston/XWayland ya levantaban (seatd, headless
640×480, kiosk, X :0) pero el cliente moría al cargar con
`libGL.so.1: cannot open shared object file` (log 14002 bytes,
MD5 a259393f08f3083328a1d7981d4c3c1b).
Causa: `--library-path` del loader propio sustituye a
`LD_LIBRARY_PATH`, borrando la ruta GL que westonwrap pone ahí
(`gllib_path=.../graphics/gl4es_glxpass/:.../graphics/crusty_glx/`).
Arreglo: incluir explícitamente en `--library-path` las carpetas GL
de WestonPack (gl4es_glxpass, crusty_glx, crusty_x11egl,
mesa_x11_stub, extra_wayland, lib_aarch64) y `/usr/lib64` del
firmware. Prueba servidor ARM: con libGL/libOpenGL solo en una carpeta
"crusty" simulada, el estilo v1.2 (solo LD_LIBRARY_PATH) falla al
cargar y el estilo v1.3 (en --library-path) resuelve libOpenGL.
Sin probar aún en RG40XX H: que crusty/gl4es presente QtQuick en la
Mali sigue pendiente de su confirmación. El stack smashing de pkill
en la limpieza de westonwrap (LD_PRELOAD crusty heredado) es ruido
posterior a la salida del cliente, no la causa.

## v1.4 (2026-12-17) — shim glvnd libOpenGL/libGLX -> libGL de crusty

Smok probo v1.3: Weston/XWayland OK pero el cliente moria al cargar
con `libOpenGL.so.0: cannot open shared object file` (log 14271 bytes,
MD5 c5ad1a3f751726b0a595d63e052ac915). Causa:
Qt 6.8 de Debian enlaza contra glvnd (libQt6Gui necesita
libOpenGL.so.0, libGLX.so.0 y libEGL.so.1; sin simbolos versionados
GL), pero crusty/WestonPack solo ofrece libGL.so.1, frontend GLX de
gl4es que exporta gl* y glX*. Arreglo (solo PokerTH.sh + README): el
lanzador crea `pokerth/glshim/` con symlinks libOpenGL.so.0,
libGLX.so.0 y libGL.so.1 -> libGL.so.1 de crusty (buscada en
gl4es_glxpass, crusty_glx, mesa_x11_stub) y libEGL.so.1 -> la del
firmware si existe; glshim va primera en --library-path. Tambien
vuelca al log el listado GL de WestonPack y /usr/lib64 para que el
siguiente log diga la verdad si aun falta algo. Prueba servidor ARM
aarch64: programa con DT_NEEDED libOpenGL.so.0 reproduce el error sin
shim y arranca con el symlink a una libGL.so.1 stub (SONAME distinto,
el loader lo acepta). Sin probar aun en RG40XX H: que crusty/gl4es
presente QtQuick en la Mali sigue pendiente de su confirmacion.

## v1.5 (2026-12-17) — Qt/xcb elegía EGL y segfaulteaba

Log v1.4 de Smok: Weston/XWayland OK, cliente
arranca, audio SoftwareMixer OK, y segfault tras `Cannot find
EGLConfig` / `Unable to find an X11 visual which matches EGL config
0`. Qt/xcb eligió la integración EGL (`libqxcb-egl-integration`) y
la libEGL del firmware (Mali sin plataforma X11) devuelve config
nula. crusty es GLX/gl4es: arreglo `QT_XCB_GL_INTEGRATION=xcb_glx`
(editable `POKERTH_XCB_GL`), pasado también por westonwrap, y
`qt.qpa.gl=true` en el log. Además red de seguridad: si el intento
opengl segfaultea (westonwrap enmascara el código; se busca
"Segmentation fault" en el tramo nuevo del log), reintento único en
software rendering (`QT_QUICK_BACKEND=software`,
`QSG_RHI_BACKEND=null`).

Pruebas servidor ARM (contenedor limpio Xvfb 640×480): `xcb_glx` vivo con
menú capturado; software vivo t+20 s, RSS ~138 MB, menú capturado.
No prueba crusty/gl4es en Mali real: pendiente RG40XX H.

## v1.6 (2026-12-17) — el ";" de QT_LOGGING_RULES partía el comando

Log v1.5 de Smok: Weston/XWayland OK pero el
cliente ni se ejecutaba; `westonwrap.sh: línea 48: qt.qpa.gl=true:
orden no encontrada`. Causa: v1.5 puso
`QT_LOGGING_RULES=pokerth.audio.info=true;qt.qpa.gl=true` y
westonwrap re-evalúa el comando uniendo argumentos sin comillas, así
que el `;` partía la línea y el resto se intentaba ejecutar como
orden. Tampoco saltó el reintento software (buscaba "Segmentation
fault" y no hubo ninguno).

Arreglo: una sola regla sin metacaracteres
(`QT_LOGGING_RULES=pokerth.audio.info=true`), auditoría del resto de
argumentos pasados a westonwrap (ninguno lleva `;`/espacios), y el
reintento en software ahora salta también si el segmento del log no
contiene el BOOT del cliente ("PokerTH QML client starting").

Pruebas servidor ARM: reproducción exacta simulando el eval de westonwrap
(v1.5: `qt.qpa.gl=true: command not found`, cliente no arranca;
v1.6: arranca) y cliente QML en contenedor limpio Xvfb 640×480 con
`xcb_glx` (BOOT + menú capturado). No prueba crusty/gl4es en Mali:
pendiente RG40XX H. Si xcb_glx segfaultea ahí, el reintento software
debería dejarlo jugable por CPU.

## v1.7 (2026-12-17) — EGL de crusty de serie; software no presenta

Log v1.6 de Smok: con crusty_glx_gl4es +
QT_XCB_GL_INTEGRATION=xcb_glx, Qt seguía eligiendo EGL
(`Cannot find EGLConfig`, segfault) contra la libEGL del firmware.
El reintento software arrancó y se quedó vivo (salió con
Select+Start, código 143) pero pantalla negra con solo el overlay
de batería: el raster X11 no pasa por crusty/SDL, Weston headless
noop no lo presenta. Software no es vía jugable aquí.

Arreglo v1.7 (solo PokerTH.sh + README): de serie
`crusty_x11egl` + `xcb_egl`, y glshim enlaza libEGL.so.1 a la de
crusty_x11egl (frontend EGL->SDL/Mali), no a la del firmware. Si
ese intento segfaultea o no imprime BOOT, reintento automático
crusty_glx_gl4es+xcb_glx ocultando temporalmente el plugin
libqxcb-egl-integration.so (se restaura al salir y al arrancar).

Pruebas servidor ARM (contenedor limpio Xvfb 640x480): xcb_egl vivo con
menú capturado; xcb_glx sin plugin EGL vivo t+20 s, RSS ~267 MB,
sin EGLConfig en el log. No prueba crusty/Mali real: pendiente
RG40XX H.

## v1.8 (2026-12-18) — controles: foco, scroll y cantidad de apuesta

Confirmado en hardware: que la v1.7 arranca en la RG40XX H y entró en partida
local, pero: en menús se movía con L/R (Tab) o stick derecho (ratón),
en la mesa no sabía cómo seleccionar apostar, y en la configuración de
partida la barra no bajaba aunque podía empezar.

Diagnóstico con el QML: las acciones de mesa ya existían como F1–F4
(Y retira, X pasa/iguala, R2 apuesta, L2 all-in) pero nada en pantalla
lo dice y la cantidad solo se ajustaba con ratón/slider o tecleando.
En configuración, cruceta abajo caía en el SpinBox enfocado y cambiaba
el valor (reproducido en servidor ARM: jugadores 6→2, capital 5000→4700)
en vez de bajar; el Flickable no seguía al foco de Tab.

Parche QML (recompilado en servidor ARM, binario nuevo en el paquete):
- StartPage: foco inicial en «Iniciar partida local» (antes Internet,
  Smok juega solo contra bots) y KeyNavigation up/down explícito
  entre los botones del menú (marco amarillo visible).
- LocalGamePage: KeyNavigation up/down explícito entre controles y el
  scroll sigue al elemento enfocado (`ensureFocusVisible`).
  CustomSpinBox y los radios de ciegas reenvían Up/Down al
  KeyNavigation cuando la página lo define (si no, el SpinBox se come
  Abajo y cambia el valor: reproducido 6→2 jugadores); izq/der sigue
  cambiando el valor. Primer intento con Shortcut Up/Down +
  nextItemInFocusChain no movía el foco visiblemente; KeyNavigation
  explícito sí (capturas tests-v18/).
- GamePage: Shortcut Left/Right ajusta la cantidad preparada en un
  paso (`raiseStepFor`), Up/Down en cinco pasos; R2/F3 apuesta esa
  cantidad. Solo con la mesa visible.

Pruebas servidor ARM Xvfb 640×480 (`interact-v18.sh`, capturas
`tests-v18/`): menú foco local, Down/Up, configuración Down×12 sin
cambiar valores y con scroll, mesa cantidad 30→180 con Right×3,
F3 apuesta y el bot se retira, F2, Esc. Sin errores QML nuevos.
La prueba en servidor no cubre rótulos físicos ni Mali; eso lo confirmó después la RG40XX H real con la v1.8 (2026-12-18).
