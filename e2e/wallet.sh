#!/bin/sh
# What e2e/kwallet.sh and e2e/keepassxc.sh share. They type into real wallets, so they only run in
# the containers e2e/wallets.sh starts, on a bus and in a home folder of their own.
[ -e /.dockerenv ] || { echo "run e2e/wallets.sh instead" >&2; exit 1; }
N=40
if [ "${1:-}" != --bus ]; then
  # What the bus starts by itself gets these from it.
  export HOME=/tmp/bs-home-$N DISPLAY=:$N QT_QPA_PLATFORM=xcb LANG=C.UTF-8 XDG_RUNTIME_DIR="$(mktemp -d)"
  exec dbus-run-session -- sh "$0" --bus
fi
OWN_BUS=$DBUS_SESSION_BUS_ADDRESS; . "$(dirname "$0")/desktop.sh"; unset WAYLAND_DISPLAY XDG_CONFIG_HOME XDG_CACHE_HOME
conf="$HOME/.config/bloodshot/config"; mkdir -p "$(dirname "$conf")"
PASS=masterpass
convert -size 320x200 xc:orange "$HOME/a.png"
# A bucket that works out which of these keys a request was signed with, as S3 does, and notes it.
cat > "$HOME/s3.py" <<'P'
import hashlib, hmac, http.server, os
home = os.environ['HOME']; sha = lambda b: hashlib.sha256(b).hexdigest()
class Bucket(http.server.BaseHTTPRequestHandler):
    def do_PUT(self):
        body = self.rfile.read(int(self.headers.get('Content-Length', 0)))
        said = dict(p.strip().split('=', 1) for p in self.headers['Authorization'].split(' ', 1)[1].split(','))
        user, scope = said['Credential'].split('/', 1); names = said['SignedHeaders']
        lines = [self.command, self.path, '', *(n + ':' + self.headers[n].strip() for n in names.split(';')), '', names, self.headers.get('x-amz-content-sha256') or sha(body)]
        text = '\n'.join(['AWS4-HMAC-SHA256', self.headers['x-amz-date'], scope, sha('\n'.join(lines).encode())])
        def signed(key):
            k = b'AWS4' + key.encode()
            for part in scope.split('/') + [text]: k = hmac.new(k, part.encode(), 'sha256').digest()
            return k.hex() == said['Signature']
        key = next((k for k in open(home + '/keys').read().split('\n') if k and signed(k)), 'an unknown key')
        open(home + '/used', 'a').write(f'{user} {key}\n')
        self.send_response(200 if user == 'AK' else 403); self.send_header('Content-Length', '0'); self.end_headers()
    do_DELETE = do_PUT
    def log_message(self, *a): pass
http.server.HTTPServer(('127.0.0.1', 9040), Bucket).serve_forever()
P
printf '%s\n' 'first/key "é"' first second third > "$HOME/keys"
python3 "$HOME/s3.py" 2> "$HOME/s3.log" & S3=$!
start() { "$BIN" "$HOME/a.png" 2>> "$HOME/bloodshot.log" & app=$!; W=$(window Bloodshot) || bad "opening a picture"; }
stop() { "$BIN" quit; wait "$app"; }
# The editor's Upload button.
upload() { rm -f "$HOME/used"; xdotool windowactivate --sync "$W"; place "$W"; click $((X+183)) $((Y+23)); }
used() { [ "$(cat "$HOME/used" 2>/dev/null)" = "AK $1" ]; }
says() { grep -qx "$1" "$conf"; }
kept() { says 's3-secret-in-keyring = [a-z0-9]\{12\}'; }
left() { says 's3-secrets-to-remove = [a-z0-9]\{12\}'; }
absent() { ! grep -q "$1" "$conf"; }
# The settings, with the field of the secret key clicked.
settings() { "$BIN" uploads; S=$(window "Bloodshot settings"); xdotool windowactivate --sync "$S"; place "$S"; click $((X+400)) $((Y+274)); }
# All it takes to upload, typed from the first field on.
fill_in() {
  settings; click $((X+400)) $((Y+98)); xdotool key ctrl+a; xdotool type http://127.0.0.1:9040; xdotool key Tab Tab
  xdotool type pics; xdotool key Tab; xdotool type AK; xdotool key Tab; xdotool type "$1"; xdotool key Return
}
# Types a new secret key, and leaves the field.
retype() { settings; xdotool type "$1"; xdotool key Return; }
clear_key() { settings; xdotool key ctrl+a Return; }
fresh() { printf 's3-endpoint = http://127.0.0.1:9040\ns3-bucket = pics\ns3-access-key = AK\ns3-secret-key = %s\n' "$1" > "$conf"; }
# What a wallet has open, by name, apart from the window of its own that's always there.
dialogs() { xdotool search --onlyvisible --name . 2>/dev/null | while read -r w; do echo "$w $(xdotool getwindowname "$w" 2>/dev/null)"; done | grep -vE "^[0-9]+ (Bloodshot|${ALWAYS:-Bloodshot})"; }
asks() { dialogs | grep -q "$1"; }
quiet() { [ -z "$(dialogs)" ]; }
# Waits for a dialog and presses keys in it. The time a person takes to type a password is part of it.
answer() {
  title=$1; shift
  wait_for asks "$title" || { bad "no dialog called \"$title\", but: $(dialogs)"; return 1; }
  d=$(dialogs | grep "$title" | head -1 | cut -d' ' -f1); sleep 0.3; xdotool windowfocus --sync "$d"; snap "asks-$((asked += 1))"; "$@"; sleep 0.3
}
password() { [ -z "${1:-}" ] || sleep "$1"; xdotool type "$PASS"; xdotool key Return; }
