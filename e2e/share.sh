#!/bin/sh
# Uploading to, and deleting from, a stand-in S3 server.
N=23; . "$(dirname "$0")/desktop.sh"
cat > "$HOME/s3.py" <<'P'
import http.server, os, sys
d = sys.argv[1]
class H(http.server.BaseHTTPRequestHandler):
    def log(self, kind, n=0):
        a = self.headers.get('Authorization', '')
        open(d + '/s3.log', 'a').write(f"{kind} {self.path} {n} {self.headers.get('Content-Type')} {a[:60]}\n")
    def do_PUT(self):
        b = self.rfile.read(int(self.headers['Content-Length'])); open(d + '/got.png', 'wb').write(b); self.log('PUT', len(b)); self.end(200)
    def do_DELETE(self): self.log('DELETE'); self.end(204)
    def end(self, c): self.send_response(c); self.send_header('Content-Length', '0'); self.end_headers()
    def log_message(self, *a): pass
http.server.HTTPServer(('127.0.0.1', 9023), H).serve_forever()
P
python3 "$HOME/s3.py" "$HOME" & P=$!
mkdir -p "$HOME/.config/bloodshot"
printf 's3-endpoint = http://127.0.0.1:9023\ns3-bucket = pics\ns3-access-key = AKTEST\ns3-secret-key = secret/with"quote\n' > "$HOME/.config/bloodshot/config"
# From the start, curl only gets through to that server. Anything else is noted, and gets a made-up answer.
cat > "$HOME/curl" <<SH
#!/bin/sh
if [ "\$*" = "--config -" ]; then exec $(command -v curl) "\$@"; fi
echo "\$@" >> "$HOME/asked"; cat "$HOME/answer"
SH
printf '#!/bin/sh\necho "$@" > "$HOME/browsed"; exit 1\n' > "$HOME/xdg-open"; chmod +x "$HOME/curl" "$HOME/xdg-open"
PATH="$HOME:$PATH" "$BIN" & app=$!
sleep 1
"$BIN" grab/area; window "Bloodshot capture" >/dev/null; drag 100 100 400 300; window Bloodshot >/dev/null; sleep 0.3
xdotool key F2; sleep 1.5
L=$(timeout 5 xclip -selection clipboard -o); case "$L" in http://127.0.0.1:9023/pics/????????????.png) ok "the link is copied, $L";; *) bad "link: $L";; esac
[ "$(size_of "$HOME/got.png")" = 300x200 ] && ok "the picture arrived" || bad "upload"
grep -q 'PUT .* image/png AWS4-HMAC-SHA256 Credential=AKTEST/' "$HOME/s3.log" && ok "the request is signed" || bad "signature: $(cat "$HOME/s3.log")"
[ "$(stat -c %a "$HOME/.config/bloodshot/uploads")" = 600 ] && ok "the upload list is private" || bad "upload list mode"
"$BIN" uploads; window "Bloodshot settings" >/dev/null; sleep 0.4; snap uploads; echo > /dev/null
place "$(window 'Bloodshot settings')"
click $((X+530)) $((Y+393)); sleep 1.2; grep -q DELETE "$HOME/s3.log" && ok "deleting removes it from the bucket" || bad "delete"
[ -s "$HOME/.config/bloodshot/uploads" ] && bad "list still has it" || ok "and from the list"
kill "$P"
xdotool windowfocus "$(window 'Bloodshot settings')" key Escape

# Checking for updates.
"$BIN" settings; S=$(window "Bloodshot settings"); place "$S"; click $((X+110)) $((Y+32)); sleep 1
[ ! -e "$HOME/asked" ] && ok "nobody asked for updates so far" || bad "asked on its own: $(cat "$HOME/asked")"
message() { [ -n "$(xdotool search --onlyvisible --name '^Bloodshot message$' 2>/dev/null)" ]; }
newer() { echo "https://github.com/eduardozf/bloodshot/releases/tag/v$1" > "$HOME/answer"; place "$S"; click $((X+500)) $((Y+535)); sleep 0.7; }
newer 99.0.0; snap updates
[ "$(grep -c '^--disable .* https://github.com/eduardozf/bloodshot/releases/latest$' "$HOME/asked")" = 1 ] && [ "$(wc -l < "$HOME/asked")" = 1 ] && ok "a click asks GitHub, once" || bad "the question: $(cat "$HOME/asked")"
place "$(window 'Bloodshot message')"; click $((X+WIDTH/2)) $((Y+HEIGHT/2)) 5; gone "Bloodshot message"; sleep 0.3
[ ! -e "$HOME/browsed" ] && ok "scrolling over the message opens nothing" || bad "the wheel opened the browser"
newer 99.0.0; place "$(window 'Bloodshot message')"; click $((X+WIDTH/2)) $((Y+HEIGHT/2)); wait_for test -s "$HOME/browsed" && ok "a newer version can be looked at" || bad "opening the release"
wait_for message && ok "without a browser it says where" || bad "a browser that fails"
xdotool windowfocus "$S" key Escape; gone "Bloodshot settings"

# Delay reading A until B has failed and its temporary file has been removed.
cat > "$HOME/curl" <<'SH'
#!/bin/sh
path=$(sed -n 's/^upload-file = "\(.*\)"$/\1/p')
name=$(cat "$HOME/job")
echo "$path" > "$HOME/$name.path"
case "$name" in
  first)
    for i in $(seq 1 150); do [ -f "$HOME/resume" ] && break; sleep 0.1; done
    [ -f "$HOME/resume" ] || exit 1 ;;
  pending) exec sleep 20 ;;
esac
cp "$path" "$HOME/$name.png" || exit 1
[ "$name" != second ]
SH
chmod +x "$HOME/curl"
upload() {
  echo "$1" > "$HOME/job"
  xdotool windowfocus "$(window Bloodshot)" key F2
  wait_for test -s "$HOME/$1.path" || { bad "starting $1 upload"; "$BIN" quit; exit 1; }
}
removed() { [ ! -e "$(cat "$HOME/$1.path")" ]; }
upload first
[ "$(stat -c %a "$(cat "$HOME/first.path")")" = 600 ] && ok "upload file is private" || bad "upload file mode"
xdotool key ctrl+w; gone Bloodshot
convert -size 320x200 xc:orange "$HOME/other.png"
"$BIN" "$HOME/other.png"
upload second
wait_for removed second && same_picture "$HOME/other.png" "$HOME/second.png" \
  && ok "the failed upload cleaned up its own picture" || bad "failed upload"
touch "$HOME/resume"
wait_for removed first && same_picture "$HOME/got.png" "$HOME/first.png" \
  && ok "the pending upload kept its original picture and cleaned up" || bad "overlapping uploads"
upload pending
[ -s "$(cat "$HOME/pending.path")" ] || bad "pending upload missing before quit"
"$BIN" quit; wait "$app"
removed pending && ok "quitting cleans up pending uploads" || bad "pending upload left behind"
exit $FAILS
