# A GNOME that needs no screen, for e2e/gnome_container.sh. BASE is a Debian, Ubuntu or Fedora image.
ARG BASE
FROM $BASE
RUN set -e; if command -v dnf >/dev/null; then \
    dnf -yq --setopt=install_weak_deps=False install gnome-shell gnome-settings-daemon xdg-desktop-portal-gnome xdg-desktop-portal-gtk \
      gtk4 python3-gobject python3-dbusmock at-spi2-core xorg-x11-server-Xwayland pipewire wireplumber bubblewrap dbus-daemon dbus-tools \
      xwininfo xprop procps-ng util-linux libXrandr libXtst mesa-dri-drivers dejavu-sans-fonts adwaita-icon-theme fuse3; \
  else \
    apt-get update -q; DEBIAN_FRONTEND=noninteractive apt-get install -qy --no-install-recommends gnome-shell gnome-settings-daemon xdg-desktop-portal-gnome xdg-desktop-portal-gtk \
      gir1.2-gtk-4.0 gir1.2-gdkpixbuf-2.0 python3-gi python3-dbusmock at-spi2-core xwayland pipewire wireplumber bubblewrap dbus dbus-x11 \
      x11-utils procps libxrandr2 libxtst6 'libpipewire-0.3-0*' libgl1-mesa-dri fonts-dejavu-core adwaita-icon-theme fuse3; \
  fi; gnome-shell --version
# rtkit allows itself three processes, which is all it needs, but they're counted for all containers
# together. A second one hangs with its name taken, and the desktop portal waits for it.
RUN rm -f /usr/share/dbus-1/system-services/org.freedesktop.RealtimeKit1.service
RUN useradd -m tester
