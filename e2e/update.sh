#!/bin/sh
# Newer versions: hearing of one, ignoring, downloading and installing it. GitHub is a folder here.
# Needs the package .github/package.sh makes.
N=33; . "$(dirname "$0")/desktop.sh"
here=$(cd "$(dirname "$0")/.." && pwd); package=${PACKAGE:-$here/build/bloodshot-linux-x86_64}
export GSETTINGS_BACKEND=keyfile
unset XDG_DATA_HOME
mine=$HOME/.local/bin/bloodshot; conf=$HOME/.config/bloodshot/config
"$package/install.sh" > "$HOME/installed" 2>&1 || { bad "installing: $(cat "$HOME/installed")"; exit 1; }

# The release to come is this one with another number, which notes when it starts.
new=$HOME/new/bloodshot-linux-x86_64; mkdir -p "$HOME/new" "$HOME/release" "$HOME/tools"; cp -r "$package" "$new"
mv "$new/bin/bloodshot" "$HOME/real"
cat > "$new/bin/bloodshot" <<'SH'
#!/bin/sh
[ "${1:-}" != --version ] || { echo "bloodshot 99.0.0"; exit; }
echo started >> "$HOME/started"; exec "$HOME/real" "$@"
SH
chmod +x "$new/bin/bloodshot"
tar -C "$HOME/new" -czf "$HOME/release/bloodshot-linux-x86_64.tar.gz" bloodshot-linux-x86_64
archive=bloodshot-linux-x86_64.tar.gz
approve() {
  (cd "$HOME/release" && { echo "bloodshot v${1:-99.0.0}"; wc -c < "$archive"; sha256sum "$archive"; } > "$archive.sig")
}
approve
# The real verifier must reject our fake signature. Intercept only the update
# script's verifier argument so the rest of the test can simulate valid releases.
if (cd "$HOME/release" && "$mine" --verify-update 99.0.0 "$archive"); then bad "accepted a fake signature"; exit 1; fi
cp "$here/e2e/update-verifier.sh" "$HOME/tools/verifier"
cat > "$HOME/tools/sh" <<'SH'
#!/bin/sh
if [ "${3:-}" = bloodshot-update ]; then
  [ "$9" = "$HOME/.local/bin/bloodshot" ] || exit 1
  exec /bin/sh "$1" "$2" "$3" "$4" "$5" "$6" "$7" "$8" "$HOME/tools/verifier"
fi
exec /bin/sh "$@"
SH
cat > "$HOME/tools/curl" <<'SH'
#!/bin/sh
[ "$1" = --disable ] || exit 9
for url; do :; done
echo "$url" >> "$HOME/asked"
case "$*" in *--write-out*) cat "$HOME/answer"; exit ;; esac
while [ "$1" != --output ]; do shift; done
[ ! -e "$HOME/slow" ] || sleep 1
cp "$HOME/release/${url##*/}" "$2" || { echo "curl: (22) The requested URL returned error: 404" >&2; exit 22; }
SH
printf '#!/bin/sh\necho "$@" > "$HOME/browsed"\n' > "$HOME/tools/xdg-open"; chmod +x "$HOME/tools/"*
echo "https://github.com/eduardozf/bloodshot/releases/tag/v99.0.0" > "$HOME/answer"
export PATH="$HOME/tools:$PATH"
latest=https://github.com/eduardozf/bloodshot/releases/latest
files=https://github.com/eduardozf/bloodshot/releases/download/v99.0.0/bloodshot-linux-x86_64.tar.gz

notice() { place "$(window 'Bloodshot update')"; }
install_it() { notice; click $((X+WIDTH-80)) $((Y+81)); }
download() { notice; click $((X+WIDTH-215)) $((Y+81)); }
ignore() { notice; click $((X+WIDTH-290)) $((Y+81)); }
look() { place "$(window 'Bloodshot settings')"; click $((X+480)) $((Y+535)); }

"$mine" & app=$!
for _ in 1 2 3; do window "Bloodshot update" >/dev/null && break; done
notice && [ "$(cat "$HOME/asked")" = "$latest" ] && ok "a newer version makes itself known, after one question" || bad "hearing of it: $(cat "$HOME/asked")"
sleep 0.3; snap update-out
xdotool mousemove $((X+WIDTH/2)) $((Y+20)) click 5; click $((X+190)) $((Y+43)); wait_for test -s "$HOME/browsed"; sleep 0.3
[ "$(cat "$HOME/browsed")" = "$latest" ] && window "Bloodshot update" >/dev/null && ok "looking at what's new leaves the question open" || bad "what's new"
"$mine" area; window "Bloodshot capture" >/dev/null; gone "Bloodshot update" && ok "it makes way for a capture" || bad "it's in the way of a capture"
xdotool key Escape; window "Bloodshot update" >/dev/null && ok "and comes back" || bad "it's lost after a capture"
ignore; gone "Bloodshot update" && wait_for grep -qx 'skip-version = 99.0.0' "$conf" && ok "ignoring it is remembered" || bad "ignoring"
"$mine" quit; wait "$app"

"$mine" & app=$!
asked_twice() { [ "$(grep -c latest "$HOME/asked")" = 2 ]; }
wait_for asked_twice; wait_for asked_twice; wait_for asked_twice; sleep 0.5
asked_twice && [ -z "$(xdotool search --onlyvisible --name '^Bloodshot update$')" ] && ok "an ignored version isn't mentioned again" || bad "it nags"
"$mine" settings; window "Bloodshot settings" >/dev/null; sleep 0.4; snap update-settings; look
window "Bloodshot update" >/dev/null && ok "unless you ask" || bad "asking"
download; wait_for test -s "$HOME/Downloads/bloodshot-99.0.0.tar.gz"
cmp -s "$HOME/Downloads/bloodshot-99.0.0.tar.gz" "$HOME/release/bloodshot-linux-x86_64.tar.gz" && ! cmp -s "$mine" "$new/bin/bloodshot" && ok "downloading only downloads" || bad "downloading"
echo original > "$HOME/Downloads/bloodshot-99.0.0.tar.gz"
look; download; wait_for test -s "$HOME/Downloads/bloodshot-99.0.0-1.tar.gz"
grep -qx original "$HOME/Downloads/bloodshot-99.0.0.tar.gz" && cmp -s "$HOME/Downloads/bloodshot-99.0.0-1.tar.gz" "$HOME/release/bloodshot-linux-x86_64.tar.gz" && ok "keeps an existing download" || bad "replaced an existing download"

# Nothing is installed that isn't whole, or isn't what it says.
old=$(sha256sum "$mine")
failed() {
  sleep 1
  # The mock curl's log shares the transfer's file-size limit.
  : > "$HOME/asked"
  window "Bloodshot message" >/dev/null && [ -z "$(xdotool search --onlyvisible --name '^Bloodshot update$')" ] &&
    [ "$(sha256sum "$mine")" = "$old" ] && [ -z "$(ls -d "$HOME/.cache/bloodshot/update-"* 2>/dev/null)" ]
}
: > "$HOME/asked"
echo "0000" > "$HOME/release/$archive.sig"
look; install_it; failed && ok "a damaged download isn't installed" || bad "installed a damaged download"
snap update-damaged
mv "$HOME/release" "$HOME/away"; look; install_it; failed && ok "nor is one that isn't there" || bad "a missing download"
mv "$HOME/away" "$HOME/release"; approve
rm "$HOME/release/$archive.sig"
look; install_it; failed && ok "requires a signature" || bad "missing signature"
approve 98.0.0
look; install_it; failed && ok "requires this version's signature" || bad "accepted another tag"
approve; cp "$HOME/release/bloodshot-linux-x86_64.tar.gz" "$HOME/good"
echo changed > "$new/extra"; tar -C "$HOME/new" -czf "$HOME/release/bloodshot-linux-x86_64.tar.gz" bloodshot-linux-x86_64; rm "$new/extra"
(cd "$HOME/release" && sha256sum bloodshot-linux-x86_64.tar.gz > bloodshot-linux-x86_64.tar.gz.sha256)
look; install_it; failed && ok "matching replacement checksums cannot replace the signed digest" || bad "accepted a substituted download"
cp "$HOME/good" "$HOME/release/bloodshot-linux-x86_64.tar.gz"; approve
sed -i 's/; exit; }/; exit 1; }/' "$new/bin/bloodshot"
tar -C "$HOME/new" -czf "$HOME/release/bloodshot-linux-x86_64.tar.gz" bloodshot-linux-x86_64; approve
look; install_it; failed && ok "requires a successful version command" || bad "accepted a failed version command"
sed -i 's/; exit 1; }/; exit; }/' "$new/bin/bloodshot"
sed -i 's/99.0.0"/98.0.0"/' "$new/bin/bloodshot"
tar -C "$HOME/new" -czf "$HOME/release/bloodshot-linux-x86_64.tar.gz" bloodshot-linux-x86_64; approve
look; install_it; failed && ok "nor one of another version" || bad "installed another version"
mv "$HOME/good" "$HOME/release/bloodshot-linux-x86_64.tar.gz"; approve; : > "$HOME/asked"

look; install_it; gone "Bloodshot update"; window "Bloodshot update" >/dev/null; sleep 0.3; snap update-installed
[ "$("$mine" --version)" = "bloodshot 99.0.0" ] && ok "installing puts the newer version in place" || bad "installing"
[ "$(cat "$HOME/asked")" = "$(printf '%s\n' "$latest" "$files" "$files.sig")" ] && ok "with nothing else asked for" || bad "asked for: $(cat "$HOME/asked")"
[ ! -e "$HOME/started" ] && kill -0 "$app" && ok "and waits to be started" || bad "started by itself"
notice; click $((X+WIDTH-60)) $((Y+81)); wait "$app"; wait_for test -s "$HOME/started"; sleep 1
"$mine" settings; window "Bloodshot settings" >/dev/null && [ "$(wc -l < "$HOME/started")" = 2 ] && ok "restarting runs it" || bad "restarting: $(cat "$HOME/started")"
"$mine" quit; gone "Bloodshot settings"

# Quitting halfway through leaves nothing half done.
rm "$mine"; "$package/install.sh" > "$HOME/installed" 2>&1; "$mine" & app=$!
sleep 0.5; "$mine" settings; window "Bloodshot settings" >/dev/null; sleep 0.4; touch "$HOME/slow"; look; install_it; sleep 0.3
"$mine" quit; wait "$app"; [ "$("$mine" --version)" != "bloodshot 99.0.0" ] || bad "it was too quick to tell"
finished() { [ "$("$mine" --version 2>/dev/null)" = "bloodshot 99.0.0" ] && [ -z "$(ls -d "$HOME/.cache/bloodshot/update-"* 2>/dev/null)" ]; }
wait_for finished && ok "an installation finishes after quitting" || bad "quitting while it installs"
exit $FAILS
