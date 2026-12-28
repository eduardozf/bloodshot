# The GNOME of e2e/gnome-image with Flatpak and the runtime Bloodshot's needs, for e2e/flatpak.sh.
ARG BASE
FROM $BASE
RUN apt-get update -q; DEBIAN_FRONTEND=noninteractive apt-get install -qy --no-install-recommends flatpak ca-certificates xclip qrencode imagemagick x11-xserver-utils
ARG RUNTIME
# It can't refresh the desktop's caches in here, which it only warns about.
RUN flatpak remote-add --system flathub https://dl.flathub.org/repo/flathub.flatpakrepo \
  && flatpak install --system --noninteractive --no-related -y flathub "org.freedesktop.Platform//$RUNTIME"
