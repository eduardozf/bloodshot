#!/bin/sh
# The upload key in the keyring: with GNOME's own daemon, with a stand-in that's locked, and with none.
if [ "${1:-}" != --bus ]; then
  # A bus, a home and a runtime folder of its own keep this away from the real keyring.
  T=$(mktemp -d /tmp/bs-keyring.XXXXXX); mkdir -m 700 "$T/run"
  DISPLAY= WAYLAND_DISPLAY= XDG_RUNTIME_DIR="$T/run" XDG_DATA_HOME="$T/data" dbus-run-session -- sh "$0" --bus; code=$?
  rm -rf "$T"; exit $code
fi
N=30; OWN_BUS=$DBUS_SESSION_BUS_ADDRESS; . "$(dirname "$0")/desktop.sh"
conf="$HOME/.config/bloodshot/config"; mkdir -p "$(dirname "$conf")" "$HOME/bin"
# Stands in for curl, and notes the key it was given.
cat > "$HOME/bin/curl" <<'SH'
#!/bin/sh
sed -n 's/^user = "AK:\(.*\)"$/\1/p' > "$HOME/used.new"; mv "$HOME/used.new" "$HOME/used"
SH
chmod +x "$HOME/bin/curl"
convert -size 320x200 xc:orange "$HOME/a.png"
# Prints the secret the keyring has, asked the way any other program would.
cat > "$HOME/peek.py" <<'P'
import dbus
bus = dbus.SessionBus(); at = lambda p, i: dbus.Interface(bus.get_object('org.freedesktop.secrets', p), 'org.freedesktop.Secret.' + i)
service = at('/org/freedesktop/secrets', 'Service')
session = service.OpenSession('plain', '')[1]
open_, shut = service.SearchItems({'application': 'bloodshot'})
for item in shut: print('locked')
for item in open_:
    print(bytes(at(item, 'Item').GetSecret(session)[2]).decode() or 'an empty one')
P
start() { rm -f "$HOME/used"; PATH="$HOME/bin:$PATH" "$BIN" "$HOME/a.png" & app=$!; W=$(window Bloodshot) || bad "opening a picture"; }
stop() { "$BIN" quit; wait "$app"; }
used() { [ "$(cat "$HOME/used" 2>/dev/null)" = "$1" ]; }
upload() { rm -f "$HOME/used"; xdotool windowfocus "$W" key F2; }
says() { grep -qx "$1" "$conf"; }
holds() { found=$(python3 "$HOME/peek.py") && [ "$found" = "$1" ]; }
# The settings name the key that's in the keyring, and any that are still to be taken out.
kept() { says 's3-secret-in-keyring = [a-z0-9]\{12\}'; }
left() { says 's3-secrets-to-remove = [a-z0-9]\{12\}'; }
clean() { says 's3-secrets-to-remove = '; }
absent() { ! grep -q "$1" "$conf"; }
settings() { "$BIN" uploads; S=$(window "Bloodshot settings"); place "$S"; xdotool windowfocus "$S"; click $((X+400)) $((Y+274)); }
fresh() { printf 's3-bucket = pics\ns3-access-key = AK\ns3-secret-key = %s\n' "$1" > "$conf"; }

printf 'pass' | gnome-keyring-daemon --foreground --unlock --components=secrets >/dev/null 2>&1 & K=$!
wait_for holds "" 2>/dev/null || bad "the keyring didn't start"
fresh 'old/key "é"'
start; sleep 0.5
says 's3-secret-key = old/key "é"' && ok "starting up leaves the keyring alone" || bad "moved without being asked"
upload; check "an upload works" wait_for used 'old/key \"é\"'
check "and moves the key out of the settings" wait_for absent old/key
check "into the keyring" holds 'old/key "é"'
stop; start; upload; check "the next start finds it there" wait_for used 'old/key \"é\"'

settings; xdotool type newkey; sleep 0.3
absent new && holds 'old/key "é"' && ok "a half-typed key goes nowhere" || bad "half-typed key"
upload; check "and uploads go on with the old one" wait_for used 'old/key \"é\"'; xdotool windowfocus "$S"
snap keyring-typing; xdotool key Escape
check "a new key replaces it" wait_for holds newkey
snap keyring-kept; check "and stays out of the settings" absent newkey
check "which say where it is" kept
xdotool windowfocus "$S"; click $((X+400)) $((Y+274)); xdotool type last
"$BIN" quit; wait "$app"; check "quitting while typing keeps the key" holds last
start; settings; printf '' | xclip -selection clipboard; xdotool key ctrl+v Escape; sleep 0.5
check "pasting nothing leaves the key alone" holds last
click $((X+400)) $((Y+274)); xdotool type x; xdotool key BackSpace Escape; sleep 0.5
check "and so does taking back what was typed" holds last
click $((X+400)) $((Y+274)); xdotool key ctrl+a Escape
check "clearing it takes it out of the keyring" wait_for holds ""
says 's3-secret-in-keyring = no' && says 's3-secret-key = ' && ok "and out of the settings" || bad "settings after clearing: $(grep secret "$conf")"
rm -f "$HOME/used"; click $((X+530)) $((Y+393)); sleep 0.5
[ ! -e "$HOME/used" ] && holds "" && ok "without a key nothing is asked of the bucket" || bad "deleting an upload without a key"
stop; fresh first; start; sleep 0.5; chmod 500 "$(dirname "$conf")"; upload; check "a key that can't be moved for good is still used" wait_for used first
check "and isn't left in the keyring" holds ""; chmod 700 "$(dirname "$conf")"; fresh newer; upload; check "nor put before a newer one" wait_for used newer
stop; check "which the settings keep" says 's3-secret-key = newer'
fresh one; start; upload; wait_for used one; stop
one=$conf; export XDG_CONFIG_HOME="$HOME/other"; conf="$XDG_CONFIG_HOME/bloodshot/config"; mkdir -p "$(dirname "$conf")"
fresh two; start; upload; wait_for used two; stop; export XDG_CONFIG_HOME=; conf=$one
start; upload; check "each folder of settings has a key of its own" wait_for used one
stop; export XDG_CONFIG_HOME="$HOME/bin/..//.config/"; start; upload; check "however its path is written" wait_for used one; export XDG_CONFIG_HOME=
# The earlier key has to be there for as long as the settings on disk count on it.
chmod 500 "$(dirname "$conf")"; settings; xdotool type three; xdotool key Escape; sleep 0.5
kill -9 "$app"; wait "$app" 2>/dev/null; chmod 700 "$(dirname "$conf")"
start; upload; check "a crash before the settings are written loses no key" wait_for used one
# Another copy, on another display, that read the settings before this one replaces the key.
Xvfb :31 -screen 0 1280x800x24 -noreset >/dev/null 2>&1 & X31=$!
wait_for env DISPLAY=:31 xdpyinfo >/dev/null 2>&1; DISPLAY=:31 "$BIN" & second=$!; sleep 0.7
before=$(cat "$conf"); settings; xdotool type four; xdotool key Escape; wait_for test "$before" != "$(cat "$conf")"; sleep 0.3
(export DISPLAY=:31; settings; click $((X+400)) $((Y+314)); xdotool type pics.example; xdotool key Escape; sleep 0.5; "$BIN" quit); wait "$second"
says "s3-public-url = pics.example" || bad "the other copy's own change: $(grep s3 "$conf")"
stop; kill $X31; start; upload; check "another copy that saves its settings doesn't bring back the earlier key" wait_for used four
# A key stays where it is when new ones go to another collection, which may be locked.
service() { dbus-send --session --print-reply --dest=org.freedesktop.secrets /org/freedesktop/secrets "org.freedesktop.Secret.Service.$@" >/dev/null || bad "$1"; }
shelf=/org/freedesktop/secrets/collection; has() { python3 "$HOME/peek.py" | grep -qx "$1"; }
stop; service SetAlias string:default "objpath:$shelf/session"; fresh aside; start; upload; wait_for absent aside
service SetAlias string:default "objpath:$shelf/login"; service Lock "array:objpath:$shelf/login"
has locked && has aside || bad "just the default collection should be locked: $(python3 "$HOME/peek.py")"
upload; check "a key is found in its own collection while the default one is locked" wait_for used aside
settings; xdotool key ctrl+a Escape; check "and can be cleared there" wait_for says 's3-secret-in-keyring = no'
has aside && bad "it's still there"
stop; kill $K; wait $K 2>/dev/null

# From here on, a stand-in that's locked: it opens after a prompt, which can be turned down.
cat > "$HOME/locked.py" <<'P'
import json, os, sys, dbus, dbus.service, dbus.mainloop.glib
from gi.repository import GLib
dbus.mainloop.glib.DBusGMainLoop(set_as_default=True); bus = dbus.SessionBus(); other = dbus.SessionBus(private=True)
S = 'org.freedesktop.Secret.'; ROOT = '/org/freedesktop/secrets'; NONE = dbus.ObjectPath('/')
name = dbus.service.BusName('org.freedesktop.secrets', bus, replace_existing=True, do_not_queue=True)
stored = os.environ['HOME'] + '/stored'; kept, locked = json.load(open(stored)) if os.path.exists(stored) else {}, True
def store():
    if kept: json.dump(kept, open(stored, 'w'))
    else: os.remove(stored)
class Item(dbus.service.FallbackObject):
    @dbus.service.method(S + 'Item', in_signature='o', out_signature='(oayays)', rel_path_keyword='at')
    def GetSecret(self, session, at=None): return (session, b'', dbus.ByteArray(b'' if os.path.exists(os.environ['HOME'] + '/garble') else kept[at[1:]].encode()), 'text/plain')
    @dbus.service.method(S + 'Item', out_signature='o', rel_path_keyword='at')
    def Delete(self, at=None): del kept[at[1:]]; store(); return NONE
class Prompt(dbus.service.Object):
    @dbus.service.method(S + 'Prompt', in_signature='s')
    def Prompt(self, window): GLib.timeout_add(100, self.meddle); GLib.timeout_add(300, self.answer)
    def meddle(self):
        # Another program answers no, and with something that's neither yes nor no.
        for sign, what in ('bv', (True, dbus.String('', variant_level=1))), ('s', ('x' * 99,)):
            m = dbus.lowlevel.SignalMessage(ROOT + '/prompt', S + 'Prompt', 'Completed'); m.append(*what, signature=sign); other.send_message(m)
        other.flush()
    def answer(self):
        if os.path.exists(os.environ['HOME'] + '/vanish'): os._exit(0)
        global locked
        slow = os.environ['HOME'] + '/slow'
        if os.path.exists(slow): os.remove(slow); GLib.timeout_add(1500, self.answer); return
        no = os.path.exists(os.environ['HOME'] + '/refuse'); locked = no
        open(os.environ['HOME'] + '/asked', 'a').write('x'); self.Completed(no, dbus.Array([], signature='o', variant_level=1))
    @dbus.service.signal(S + 'Prompt', signature='bv')
    def Completed(self, dismissed, result): pass
class Shelf(dbus.service.Object):
    @dbus.service.method(S + 'Collection', in_signature='a{sv}(oayays)b', out_signature='oo')
    def CreateItem(self, props, secret, replace):
        if locked: raise dbus.DBusException('locked', name=S + 'Error.IsLocked')
        name = str(props[S + 'Item.Attributes']['name']); kept[name] = bytes(secret[2]).decode(); store(); return (dbus.ObjectPath(ROOT + '/item/' + name), NONE)
class Service(dbus.service.Object):
    @dbus.service.method(S + 'Service', in_signature='sv', out_signature='vo')
    def OpenSession(self, how, x): open(os.environ['HOME'] + '/called', 'a').write('x'); return ('', dbus.ObjectPath(ROOT + '/session'))
    @dbus.service.method(S + 'Service', in_signature='s', out_signature='o')
    def ReadAlias(self, name): return dbus.ObjectPath(ROOT + '/shelf')
    @dbus.service.method(S + 'Service', in_signature='ao', out_signature='aoo')
    def Unlock(self, what): return ([], dbus.ObjectPath(ROOT + '/prompt')) if locked else (what, NONE)
    @dbus.service.method(S + 'Service', in_signature='a{ss}', out_signature='aoao')
    def SearchItems(self, about):
        it = [dbus.ObjectPath(ROOT + '/item/' + name) for name in kept if name == about['name']]
        return ([], it) if locked else (it, [])
for c, p in (Service, ''), (Shelf, '/shelf'), (Item, '/item'), (Prompt, '/prompt'): c(bus, ROOT + p)
print('ready', flush=True); GLib.MainLoop().run()
P
locked() { : > "$HOME/ready"; python3 "$HOME/locked.py" > "$HOME/ready" 2> "$HOME/locked.log" & K=$!; wait_for grep -q ready "$HOME/ready" || bad "the stand-in: $(cat "$HOME/locked.log")"; }
locked; fresh first; start; sleep 0.5; [ ! -e "$HOME/called" ] && ok "starting up doesn't even ask the keyring" || bad "the keyring was called"
upload
check "a locked keyring asks, and then takes the key" wait_for absent first
used first && ok "and the upload goes on" || wait_for used first || bad "upload after unlocking"
[ "$(cat "$HOME/asked")" = x ] && ok "it asks once" || bad "asked $(cat "$HOME/asked")"
stop; kill $K; wait $K 2>/dev/null
# While the keyring asks, another copy gets a new key: that's the one to go on with.
rm "$HOME/stored"; touch "$HOME/slow"; locked; fresh first; start; upload; sleep 0.8; fresh newer
check "a key another copy got meanwhile isn't replaced by the earlier one" wait_for used newer
stop; start; upload; check "nor is it after a restart" wait_for used newer
stop; kill $K; wait $K 2>/dev/null
touch "$HOME/refuse"; locked; start; settings; xdotool key ctrl+a Escape; sleep 0.8
kept && [ -e "$HOME/stored" ] && ok "a key that can't be taken out isn't forgotten about" || bad "clearing a locked key: $(grep secret "$conf")"
rm "$HOME/refuse"; click $((X+400)) $((Y+274)); xdotool key ctrl+a Escape
check "and can be taken out later" wait_for says 's3-secret-in-keyring = no'; [ ! -e "$HOME/stored" ] || bad "it's still there"
stop; kill $K; wait $K 2>/dev/null
rm -f "$HOME/asked"; touch "$HOME/refuse"; locked; fresh second; start; upload
check "an upload works though the prompt is turned down" wait_for used second
check "and the key stays in the settings" says "s3-secret-key = second"
upload; wait_for used second; [ "$(cat "$HOME/asked")" = x ] && ok "without asking at every upload" || bad "asked $(cat "$HOME/asked")"
settings; xdotool key ctrl+a; xdotool type hurried; xdotool key Return; sleep 0.1; "$BIN" quit; wait "$app"
check "quitting while the keyring asks keeps the key" says "s3-secret-key = hurried"
# One the keyring has already is replaced while it's locked, and then cleared.
rm "$HOME/refuse"; fresh stays; start; upload; check "and it goes into the keyring next time" wait_for absent stays
stop; kill $K; wait $K 2>/dev/null; touch "$HOME/refuse"; locked
start; settings; xdotool type instead; xdotool key Escape; check "a locked keyring leaves a new key in the settings" wait_for says "s3-secret-key = instead"
click $((X+400)) $((Y+274)); xdotool key ctrl+a Escape; wait_for absent instead
left && [ -e "$HOME/stored" ] && ok "and the earlier one isn't forgotten about" || bad "the earlier one: $(grep secret "$conf")"
rm "$HOME/refuse"; click $((X+400)) $((Y+274)); xdotool key ctrl+a Escape
wait_for clean; [ ! -e "$HOME/stored" ] && ok "until it's gone" || bad "the earlier one is still there"
stop; kill $K; wait $K 2>/dev/null
touch "$HOME/garble"; locked; fresh odd; start; upload; wait_for used odd
wait_for left && says 's3-secret-key = odd' && [ -e "$HOME/stored" ] && ok "one the keyring doesn't give back isn't forgotten about" || bad "a key that can't be read back: $(grep secret "$conf")"
stop; kill $K; wait $K 2>/dev/null; rm "$HOME/garble" "$HOME/stored"
touch "$HOME/vanish"; locked; fresh ""; start; settings; xdotool type orphan; xdotool key Return; sleep 0.1; t=$(date +%s); "$BIN" quit; wait "$app"
says "s3-secret-key = orphan" && [ $(($(date +%s) - t)) -lt 5 ] && ok "a keyring that goes away while it asks isn't waited for" || bad "waited $(($(date +%s) - t)) s, $(grep secret "$conf")"
wait $K 2>/dev/null

# No keyring at all.
export DBUS_SESSION_BUS_ADDRESS=unix:path=/nonexistent
fresh ""; start; fresh other; upload; check "a key from another copy is used" wait_for used other
settings; xdotool key ctrl+a Escape; check "and one of its keys can be cleared" wait_for absent other
fresh other; upload; wait_for used other; click $((X+400)) $((Y+274)); xdotool key ctrl+a; sleep 0.3; fresh newer; xdotool key Escape; sleep 0.5
check "but not one that came after that" says "s3-secret-key = newer"; stop
fresh ""; start; settings; xdotool type plain; xdotool key Escape
check "without a keyring the key goes to the settings" wait_for says "s3-secret-key = plain"
snap keyring-none; [ "$(stat -c %a "$conf")" = 600 ] && ok "which only you can read" || bad "settings mode"
upload; check "and uploads work" wait_for used plain
chmod 500 "$(dirname "$conf")"; settings; xdotool key ctrl+a; xdotool type later; xdotool key Escape; sleep 0.5; says "s3-secret-key = plain" || bad "the settings could be written"
chmod 700 "$(dirname "$conf")"; stop; check "settings that couldn't be written are tried again when quitting" says "s3-secret-key = later"
exit $FAILS
