# KWallet and KeePassXC on a hidden X display, for e2e/wallets.sh. BASE is an Ubuntu image.
ARG BASE=ubuntu:24.04
FROM $BASE
RUN set -e; apt-get update -q; \
  wallet=kwallet6; apt-cache show kwallet6 >/dev/null 2>&1 || wallet=libkf5wallet-bin; \
  DEBIAN_FRONTEND=noninteractive apt-get install -qy --no-install-recommends $wallet keepassxc xvfb openbox xdotool xclip \
    imagemagick x11-utils dbus dbus-x11 python3-dbus curl procps libxrandr2 libxtst6 fonts-dejavu-core
RUN useradd -m tester
