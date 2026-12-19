#!/bin/bash
# Prueba GUI en contenedor limpio (solo Xvfb/xdotool/imagemagick + mesa
# llvmpipe para GLX): el bundle debe arrancar con SUS librerias.
# Uso: test-oracle.sh qml|widgets  (deja capturas y log en /work/tests/)
set -u
MODE=${1:-qml}
export DEBIAN_FRONTEND=noninteractive
apt-get update -qq && apt-get install -y -qq --no-install-recommends \
  xvfb xdotool imagemagick x11-utils libgl1-mesa-dri libegl-mesa0 libegl1 libgl1 libopengl0 \
  fonts-dejavu-core procps >/dev/null 2>&1
mkdir -p /work/tests
export DISPLAY=:99
Xvfb :99 -screen 0 640x480x24 >/work/tests/xvfb-$MODE.log 2>&1 &
sleep 2
GAMEDIR=/work/testroot/pokerth
export HOME=/work/testroot/home-$MODE
mkdir -p "$HOME"
export QT_QPA_PLATFORM=xcb
export QT_PLUGIN_PATH=$GAMEDIR/qtplugins
export QML2_IMPORT_PATH=$GAMEDIR/qml
export QML_IMPORT_PATH=$GAMEDIR/qml
export QT_QPA_FONTDIR=$GAMEDIR/data/fonts
export XDG_CACHE_HOME=$HOME/.cache
mkdir -p "$HOME/.config" "$XDG_CACHE_HOME"
export QT_ACCESSIBILITY=0 NO_AT_BRIDGE=1
export QSG_RHI_BACKEND=${RENDER:-opengl}
export QT_XCB_GL_INTEGRATION=${XCBGL:-xcb_glx}
[ "$QSG_RHI_BACKEND" = software ] && export QT_QUICK_BACKEND=software QSG_RHI_BACKEND=null
export LIBGL_ALWAYS_SOFTWARE=1
cd "$GAMEDIR"
if [ "$MODE" = qml ]; then BIN=./pokerth_qml-client.aarch64; else BIN=./pokerth_client.widgets.aarch64; fi
./ld-linux-aarch64.so.1 --library-path "$GAMEDIR/libs.aarch64:/lib/aarch64-linux-gnu:/usr/lib/aarch64-linux-gnu" \
  "$BIN" > /work/tests/run-$MODE.log 2>&1 &
PID=$!
echo "pid $PID mode $MODE render $QSG_RHI_BACKEND"
for i in 5 10 20; do
  sleep 5
  if kill -0 $PID 2>/dev/null; then
    RSS=$(awk '/VmRSS/{print $2}' /proc/$PID/status 2>/dev/null)
    echo "t+$((i))s alive RSS=${RSS}kB"
  else
    echo "t+$((i))s DEAD"; break
  fi
done
import -window root /work/tests/shot-$MODE-menu.png 2>/dev/null || echo "screenshot failed"
xdotool search --name "PokerTH" windowactivate 2>/dev/null; sleep 1
import -window root /work/tests/shot-$MODE-menu2.png 2>/dev/null
echo "--- log tail ---"; tail -30 /work/tests/run-$MODE.log
echo "--- config ---"; cat "$HOME/.pokerth/config.xml" 2>/dev/null | head -40
# Dejar el proceso vivo para pasos interactivos via STEP env (ver COMO-SE-HIZO)
if [ -n "${STEP:-}" ]; then
  eval "$STEP"
  sleep 3
  import -window root /work/tests/shot-$MODE-step.png 2>/dev/null
  kill -0 $PID 2>/dev/null && echo "after step alive RSS=$(awk '/VmRSS/{print $2}' /proc/$PID/status)kB" || echo "after step DEAD"
  tail -20 /work/tests/run-$MODE.log
fi
kill $PID 2>/dev/null; sleep 2; kill -9 $PID 2>/dev/null
echo TEST_DONE_$MODE
