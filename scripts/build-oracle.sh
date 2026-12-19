#!/bin/bash
# PokerTH 2.1.12 aarch64 build inside Debian trixie container on Oracle ARM.
# Runs as root INSIDE the container only; host volume is ~/pokerth-build.
set -eux
export DEBIAN_FRONTEND=noninteractive
apt-get update
apt-get install -y --no-install-recommends \
  build-essential cmake ninja-build pkg-config file \
  qt6-base-dev qt6-declarative-dev qt6-multimedia-dev qt6-svg-dev \
  qt6-websockets-dev qt6-tools-dev qt6-tools-dev-tools qt6-svg-plugins \
  libqt6opengl6-dev libgl1-mesa-dev libegl1-mesa-dev libxkbcommon-dev \
  libboost-thread-dev libboost-filesystem-dev libboost-date-time-dev \
  libboost-program-options-dev libboost-iostreams-dev libboost-regex-dev \
  libboost-random-dev libboost-uuid-dev libboost-system-dev \
  libprotobuf-dev protobuf-compiler libssl-dev zlib1g-dev \
  xvfb xdotool imagemagick x11-utils fonts-dejavu-core libasound2t64 \
  qt6-wayland libqt6multimedia6-plugins 2>/dev/null || \
apt-get install -y --no-install-recommends \
  build-essential cmake ninja-build pkg-config file \
  qt6-base-dev qt6-declarative-dev qt6-multimedia-dev qt6-svg-dev \
  qt6-websockets-dev qt6-tools-dev qt6-tools-dev-tools qt6-svg-plugins \
  libqt6opengl6-dev libgl1-mesa-dev libegl1-mesa-dev libxkbcommon-dev \
  libboost-all-dev libprotobuf-dev protobuf-compiler libssl-dev zlib1g-dev \
  xvfb xdotool imagemagick x11-utils fonts-dejavu-core qt6-wayland
gcc --version | head -1
/usr/lib/qt6/bin/qtpaths --qt-version || qmake6 -v || true
dpkg -l | grep -E 'libboost1|qt6-base-dev|libprotobuf' | head
cd /work/pokerth-2.1.12
cmake -S . -B /work/build -G Ninja \
  -DCMAKE_BUILD_TYPE=Release \
  -DCMAKE_CXX_FLAGS_RELEASE="-O2 -DNDEBUG" \
  -DCMAKE_C_FLAGS_RELEASE="-O2 -DNDEBUG"
cmake --build /work/build --target pokerth_qml-client pokerth_client -j2
ls -lh /work/build/bin/
file /work/build/bin/pokerth_qml-client /work/build/bin/pokerth_client
echo BUILD_OK
