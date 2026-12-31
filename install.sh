#!/bin/sh
# Installs Bloodshot for this user, and builds it first unless this is a release with bin/ in it.
#   ./install.sh               install into ~/.local, or bring what's there up to date
#   ./install.sh --autostart   also start it when you log in
#   ./install.sh --extension   also add the optional GNOME extension, see the README
#   ./install.sh --remove-extension   take out only that extension
#   ./install.sh --remove      take it all out again (settings and pictures stay)
#   ./install.sh --remove --force   even if GNOME's shortcuts can't be given back
set -eu
cd "$(dirname "$0")"
# Bloodshot itself updates with --update and the version.
case $* in
  "" | --autostart | --extension | "--autostart --extension" | "--extension --autostart") ;;
  --remove | "--remove --force" | --remove-extension | --update | "--update "*) ;;
  *) sed -n '3,8s/^# //p' install.sh >&2; exit 2 ;;
esac
autostart="" wanted=""
for option; do case $option in --autostart) autostart=1 ;; --extension) wanted=1 ;; esac; done
data=${XDG_DATA_HOME:-$HOME/.local/share}
config=${XDG_CONFIG_HOME:-$HOME/.config}
auto=$config/autostart/bloodshot.desktop
mime=$config/mimeapps.list
bin=$HOME/.local/bin/bloodshot
frame=$HOME/.local/bin/bloodshot-frame
entry=$data/applications/bloodshot.desktop
icon=$data/icons/hicolor/scalable/apps/bloodshot.svg
fonts=$data/bloodshot
ext=bloodshot@bloodshot
at=$data/gnome-shell/extensions/$ext
shell=org.gnome.shell

# A rename cannot replace a nonempty directory. Put the owner PID inside before
# competing for the lock, so a killed installer leaves a recognizable stale lock.
mkdir -p "$HOME/.local/bin"
lock=$HOME/.local/bin/.bloodshot-install
pending=$(mktemp -d "$HOME/.local/bin/.bloodshot-XXXXXX")
trap 'rm -rf -- "$pending"' EXIT
mkdir "$pending/$$"
tries=0
until mv -T -- "$pending" "$lock" 2>/dev/null; do
  if [ "$tries" -ge 600 ]; then echo "Could not acquire the installation lock." >&2; exit 1; fi
  for owner in "$lock"/[0-9]*; do
    if [ -d "$owner" ] && [ ! -d "/proc/${owner##*/}" ]; then rmdir "$owner" 2>/dev/null || true; fi
  done
  tries=$((tries+1)); sleep 0.1
done
unlock() { rmdir "$lock/$$" "$lock" 2>/dev/null || true; }
trap unlock EXIT
trap 'exit 1' INT TERM HUP

# A list of icons made before this one was there hides it, and programs then show a blank one.
icons() { [ ! -f "$data/icons/hicolor/icon-theme.cache" ] || gtk-update-icon-cache -f -t -q "$data/icons/hicolor" 2>/dev/null || true; }
# One of GNOME's lists of extensions, without ours. Anyone else's stay, in order.
others() { printf '%s\n' "$1" | tr -d "[]' " | sed 's/^@as//' | tr ',' '\n' | grep -vx "$ext" | grep . || true; }
list() { grep . | sed "s/.*/'&'/" | paste -sd, - | sed 's/.*/[&]/'; }
# Stores one of them. gsettings can report success although nothing was kept, so it's read back.
store() {
  gsettings set $shell "$1" "$2" && now=$(gsettings get $shell "$1") &&
    [ "$(printf '%s' "${now#@as }" | tr -d ' ')" = "$2" ] && return
  echo "GNOME didn't take the change to its extensions." >&2
  return 1
}
# Takes ours out of the list named, if it's on it.
unlist() {
  was=$(gsettings get $shell "$1")
  case $was in *"'$ext'"*) left=$(others "$was" | list); store "$1" "${left:-[]}" ;; esac
}
take_out_extension() {
  [ -d "$at" ] || return 0
  rm -f "$at/extension.js" "$at/metadata.json"
  rmdir "$at" 2>/dev/null || true
}

if [ "${1:-}" = --remove-extension ]; then
  # Any trouble with GNOME's settings stops here, with the files still there.
  if schemas=$(gsettings list-schemas 2>/dev/null); then
    if printf '%s\n' "$schemas" | grep -qx $shell; then unlist enabled-extensions; fi
  elif command -v gnome-shell >/dev/null; then
    echo "Without a working gsettings, the extension can't be switched off. Nothing was removed." >&2
    echo "It's in libglib2.0-bin on Debian and Ubuntu." >&2
    exit 1
  fi
  take_out_extension
  echo "The GNOME extension is gone. Bloodshot itself stays, and works without it."
  exit 0
fi

if [ "${1:-}" = --remove ]; then
  # The shortcuts go first, and any trouble with them stops here: with the program gone, the Print
  # key would do nothing. Only someone who has left GNOME, settings and all, can do without.
  saved=$config/bloodshot/gnome-shortcuts; media=org.gnome.settings-daemon.plugins.media-keys
  if schemas=$(gsettings list-schemas 2>/dev/null); then
    has() { printf '%s\n' "$schemas" | grep -qx "$1"; }
    if has $media && has $shell.keybindings; then
      keys=$(gsettings get $media custom-keybindings)
      if [ -d "$saved" ] || printf '%s' "$keys" | grep -q /bloodshot-; then ./shortcuts.sh --remove; fi
    elif [ -d "$saved" ]; then echo "GNOME isn't here any more. The backup of its screenshot shortcuts stays in $saved."; fi
    if has $shell; then unlist enabled-extensions; fi
  elif [ "${2:-}" != --force ] && { [ -d "$saved" ] || [ -d "$at" ] || command -v gnome-shell >/dev/null; }; then
    echo "Without a working gsettings, the Print key can't be given back to GNOME. Nothing was removed." >&2
    echo "It's in libglib2.0-bin on Debian and Ubuntu. To remove Bloodshot all the same: $0 --remove --force" >&2
    exit 1
  fi
  rm -f "$bin" "$frame" "$entry" "$icon" "$auto" "$fonts/Inter-Medium.ttf" "$fonts/Inter-LICENSE.txt"
  # Older installers also set an explicit default. Leave any replacement alone.
  if [ -f "$mime" ] && grep -Eq '^x-scheme-handler/bloodshot=bloodshot\.desktop;?$' "$mime"; then
    sed -i --follow-symlinks '/^\[Default Applications\]/,/^\[/ { /^x-scheme-handler\/bloodshot=bloodshot\.desktop;\?$/d; }' "$mime"
  fi
  update-desktop-database "$(dirname "$entry")" 2>/dev/null || true
  rmdir "$fonts" 2>/dev/null || true
  icons
  take_out_extension
  echo "Removed. Your settings are still in ~/.config/bloodshot."
  exit 0
fi

if [ -x bin/bloodshot ]; then
  built=bin
  lost=$(ldd bin/bloodshot | sed -n 's/^[[:space:]]*\(.*\) => not found.*/\1/p')
  if [ -n "$lost" ]; then
    echo "These libraries are missing: $lost" >&2
    echo "On Debian or Ubuntu: sudo apt install libx11-6 libxrandr2 libxtst6 libdbus-1-3" >&2
    exit 1
  fi
else
  built=build
  command -v blood >/dev/null || { echo "Blood isn't installed. Get 0.0.26 from https://github.com/anomalyco/blood/releases" >&2; exit 1; }
  for lib in X11 Xrandr Xtst dbus-1; do
    if command -v ldconfig >/dev/null && ! ldconfig -p | grep -q "lib$lib\.so "; then
      echo "The development files for lib$lib are missing. On Debian or Ubuntu:" >&2
      echo "  sudo apt install libx11-dev libxrandr-dev libxtst-dev libdbus-1-dev" >&2
      exit 1
    fi
  done
  mkdir -p build
  blood pkg fetch
  # Use the same loader requirements as the downloadable package.
  export BLOOD_NO_RELR=1
  blood build bloodshot.main --release -o build/bloodshot
  # Only makes areas quicker on GNOME; without it they come from the portal.
  sh frames/build.sh || { rm -f build/bloodshot-frame; echo "Going on without bloodshot-frame. Areas are captured a little slower on GNOME."; }
fi

# Prepare each replacement on its destination filesystem. An empty source removes an
# obsolete helper. Keep the old files until every rename, ending with the program, succeeds.
work=$(mktemp -d)
count=0 changed=0
finish() {
  status=$?
  trap - EXIT INT TERM HUP
  set +e
  while [ "$count" -gt 0 ]; do
    i=$count; count=$((count-1))
    dir=$(cat "$work/$i.stage") || continue
    dest=$(cat "$work/$i.dest") || continue
    if [ "$i" -le "$changed" ]; then
      if [ -e "$dir/old" ] || [ -L "$dir/old" ]; then
        mv -fT -- "$dir/old" "$dest" || { echo "Could not restore $dest. The backup is in $dir." >&2; continue; }
      else
        rm -f -- "$dest"
      fi
    fi
    rm -rf -- "$dir"
  done
  rm -rf -- "$work"
  unlock
  exit "$status"
}
trap finish EXIT
stage() {
  dest=$1 src=$2 mode=$3 parent=${1%/*}
  mkdir -p "$parent"
  i=$((count+1))
  printf '%s' "$dest" > "$work/$i.dest"
  dir=$(mktemp -d "$parent/.bloodshot-XXXXXX")
  printf '%s' "$dir" > "$work/$i.stage" || { rmdir "$dir"; exit 1; }
  count=$i
  if [ -e "$dest" ] || [ -L "$dest" ]; then
    [ -f "$dest" ] || [ -L "$dest" ] || { echo "Cannot replace $dest" >&2; exit 1; }
    cp -aT -- "$dest" "$dir/old"
  fi
  if [ -n "$src" ]; then install -m "$mode" "$src" "$dir/new"; fi
}

if [ -x "$built/bloodshot-frame" ]; then stage "$frame" "$built/bloodshot-frame" 755
else stage "$frame" "" 755; fi
stage "$icon" assets/bloodshot.svg 644
stage "$fonts/Inter-Medium.ttf" assets/fonts/Inter-Medium.ttf 644
stage "$fonts/Inter-LICENSE.txt" assets/fonts/Inter-LICENSE.txt 644
stage "$entry" assets/bloodshot.desktop 644
desktop=$dir/new
# The full path works even where ~/.local/bin isn't on the desktop's PATH.
sed -i "s|^Exec=bloodshot|Exec=\"$bin\"|" "$desktop"
if [ -n "$autostart" ]; then
  stage "$auto" "$desktop" 644
  sed -i 's/ %u$//' "$dir/new"
fi

# The extension lets a shortcut capture the desktop's open menus. Only who asks for it gets it. Who
# has it gets the new one, and whether it's switched on stays up to them.
new="" unfit="" failed=""
if [ -n "$wanted" ]; then
  version=$(gnome-shell --version 2>/dev/null | sed 's/[^0-9]*\([0-9]*\).*/\1/')
  if [ -n "$version" ] && grep -q "\"shell-version\".*\"$version\"" gnome/metadata.json; then
    enabled=$(gsettings get $shell enabled-extensions)
  else wanted="" unfit=1; fi
fi
if [ -n "$wanted" ] || [ -f "$at/extension.js" ]; then
  cmp -s gnome/extension.js "$at/extension.js" || new=1
  stage "$at/extension.js" gnome/extension.js 644
  stage "$at/metadata.json" gnome/metadata.json 644
fi
stage "$bin" "$built/bloodshot" 755

read_version() {
  reported=$("$1" --version) || { echo "Could not run $1" >&2; return 1; }
  case $reported in
    "bloodshot "*) v=${reported#bloodshot } ;;
    *) return 1 ;;
  esac
  case $v in *[!0-9.]*) return 1 ;; esac
  printf '%s\n' "$v" | grep -Eq '^(0|[1-9][0-9]{0,5})(\.(0|[1-9][0-9]{0,5})){2}$' ||
    { echo "Unknown Bloodshot version in $1" >&2; return 1; }
  printf '%s\n' "$v"
}
target=$(read_version "$dir/new")
if [ "${1:-}" = --update ]; then
  if [ "$target" != "${2:-}" ] || [ ! -x "$bin" ]; then echo "The installation changed. Check again." >&2; exit 1; fi
fi
if [ -x "$bin" ]; then
  current=$(read_version "$bin")
  newest=$(printf '%s\n' "$current" "$target" | LC_ALL=C sort -V | tail -1)
  [ -n "$newest" ] || exit 1
  if [ "$current" = "$newest" ]; then
    if [ "${1:-}" = --update ]; then echo "current $current"; exit 0; fi
    [ "$current" = "$target" ] || { echo "A newer Bloodshot ($current) is already installed." >&2; exit 1; }
  fi
fi

while [ "$changed" -lt "$count" ]; do
  i=$((changed+1))
  dir=$(cat "$work/$i.stage")
  dest=$(cat "$work/$i.dest")
  changed=$i
  if [ -e "$dir/new" ]; then mv -fT -- "$dir/new" "$dest"
  else rm -f -- "$dest"; fi
done
changed=0
# Desktop integration is best effort after commit. GNOME's settings only change if asked to.
icons
if [ -n "$wanted" ]; then
  { store enabled-extensions "$({ others "$enabled"; echo "$ext"; } | list)" && unlist disabled-extensions; } || failed=1
fi
if ! update-desktop-database "$(dirname "$entry")" 2>/dev/null && ! grep -q '^x-scheme-handler/bloodshot=' "$mime" 2>/dev/null; then
  if command -v xdg-mime >/dev/null; then xdg-mime default bloodshot.desktop x-scheme-handler/bloodshot || true; fi
fi

echo "Installed. Start it from your app menu, or run: $bin"
case ${XDG_CURRENT_DESKTOP:-} in *GNOME*) echo "To put it on the Print key: ./shortcuts.sh" ;; esac
missing=""
for t in tesseract:tesseract-ocr zbarimg:zbar-tools curl:curl zenity:zenity paplay:pulseaudio-utils; do command -v "${t%%:*}" >/dev/null || missing="$missing ${t##*:}"; done
[ -z "$missing" ] || echo "Optional extras you don't have (reading text and codes, uploading, verified updates, file dialogs, the capture sound):$missing"
[ -z "$unfit" ] || echo "Bloodshot's GNOME extension can't run on this desktop, so it isn't switched on. Everything else works without it."
listed() { gsettings get $shell "$1" 2>/dev/null | grep -Fq "'$ext'"; }
if [ "$(gsettings get $shell disable-user-extensions 2>/dev/null)" = true ]; then
  [ -z "$wanted" ] || echo "GNOME has all extensions switched off, and so this one won't run. The switch is in the Extensions app."
# Nobody has to log out for one that's switched off. Bloodshot looks for these first words.
elif [ -n "$new" ] && listed enabled-extensions && ! listed disabled-extensions; then
  echo "Log out and in once: GNOME only then picks up Bloodshot's extension."
fi
[ -z "$failed" ] || { echo "Bloodshot is installed, but its GNOME extension couldn't be switched on." >&2; exit 1; }
