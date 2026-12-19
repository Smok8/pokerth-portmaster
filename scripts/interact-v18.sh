#!/bin/bash
# v1.8 controls test: menu dpad focus, config scroll-follows-focus,
# table bet amount adjust + actions. Xvfb 640x480, screenshots in /work/tests-v18/
set -u
export DEBIAN_FRONTEND=noninteractive
apt-get update -qq && apt-get install -y -qq --no-install-recommends \
  xvfb xdotool imagemagick x11-utils libgl1-mesa-dri libegl-mesa0 libegl1 libgl1 libopengl0 \
  fonts-dejavu-core procps >/dev/null 2>&1
mkdir -p /work/tests-v18
export DISPLAY=:99
Xvfb :99 -screen 0 640x480x24 >/work/tests-v18/xvfb.log 2>&1 &
sleep 2
GAMEDIR=/work/testroot/pokerth
export HOME=/work/testroot/home-v18
rm -rf "$HOME"; mkdir -p "$HOME/.config" "$HOME/.cache"
export QT_QPA_PLATFORM=xcb QT_PLUGIN_PATH=$GAMEDIR/qtplugins
export QML2_IMPORT_PATH=$GAMEDIR/qml QML_IMPORT_PATH=$GAMEDIR/qml
export QT_QPA_FONTDIR=$GAMEDIR/data/fonts
export XDG_CACHE_HOME=$HOME/.cache QT_ACCESSIBILITY=0 NO_AT_BRIDGE=1
export QSG_RHI_BACKEND=opengl LIBGL_ALWAYS_SOFTWARE=1
cd "$GAMEDIR"
./ld-linux-aarch64.so.1 --library-path "$GAMEDIR/libs.aarch64:/lib/aarch64-linux-gnu:/usr/lib/aarch64-linux-gnu" \
  ./pokerth_qml-client.aarch64 > /work/tests-v18/run.log 2>&1 &
PID=$!
shot() { sleep ${2:-2}; import -window root "/work/tests-v18/$1.png" 2>/dev/null; \
  echo "$1 alive=$(kill -0 $PID 2>/dev/null && echo yes || echo NO)"; }
key() { xdotool key "$1"; sleep 1; }
sleep 12
xdotool search --name "PokerTH" windowactivate 2>/dev/null; sleep 1
shot 01-menu-foco-local 1
key Down; shot 02-menu-down 1
key Down; shot 03-menu-down2 1
key Up; key Up; shot 04-menu-up-vuelta-local 1
key Return; shot 05-config 3
for i in 1 2 3 4 5 6; do key Down; done; shot 06-config-down6 1
for i in 1 2 3 4 5 6; do key Down; done; shot 07-config-down12-scroll 1
for i in 1 2 3 4 5 6 7 8; do key Tab; done; shot 08-config-tab8 1
key Return; shot 09-mesa 8
shot 10-mesa-turno 6
key Right; key Right; key Right; shot 11-cantidad-mas3 1
key Up; shot 12-cantidad-mas5 1
key Left; shot 13-cantidad-menos1 1
key F3; shot 14-tras-apostar-f3 4
shot 15-mesa-despues 6
key F2; shot 16-tras-igualar-f2 4
key Escape; shot 17-tras-esc 2
echo "--- log errores QML ---"
grep -iE "error|warn|qml.*:[0-9]+" /work/tests-v18/run.log | grep -vE "Audio|PulseAudio|VDPAU" | head -20
kill $PID 2>/dev/null; sleep 2; kill -9 $PID 2>/dev/null
echo INTERACT_V18_DONE
