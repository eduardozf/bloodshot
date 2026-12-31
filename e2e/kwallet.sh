#!/bin/sh
# The upload key in the real KWallet, in a container of e2e/wallets.sh. It goes through the steps a
# person would: https://github.com/eduardozf/bloodshot/issues/20.
. "$(dirname "$0")/wallet.sh"
export XDG_CURRENT_DESKTOP=KDE KDE_FULL_SESSION=true
# From KDE Frameworks 6.13, a program of its own has the wallets.
daemon=$(command -v ksecretd || command -v kwalletd5); echo "with $("$daemon" --version)"
"$daemon" > "$HOME/daemon.log" 2>&1 & K=$!
cat > "$HOME/wallet.py" <<'P'
import dbus, hashlib, os, sys
bus = dbus.SessionBus(); now = 'org.kde.ksecretd' in bus.list_names()
wallet = dbus.Interface(bus.get_object(*(('org.kde.ksecretd', '/ksecretd') if now else ('org.kde.kwalletd5', '/modules/kwalletd5')), introspect=False), 'org.kde.KWallet')
if sys.argv[1] == 'lock': wallet.close('kdewallet', True)
elif sys.argv[1] == 'locked': sys.exit(0 if not wallet.isOpen('kdewallet') else 1)
elif sys.argv[1] == 'login':
    # What Plasma does as you log in: it makes the wallet, or opens it, with a key made of the password.
    at = os.environ['HOME'] + '/.local/share/kwalletd'; os.makedirs(at, exist_ok=True); salt = os.urandom(56)
    with open(at + '/kdewallet.salt', 'wb') as f: f.write(salt)
    wallet.pamOpen('kdewallet', dbus.ByteArray(hashlib.pbkdf2_hmac('sha512', sys.argv[2].encode(), salt, 50000, 56)), dbus.Int32(0))
else:
    # As a program would that knows nothing of the interface Bloodshot uses.
    me = 'another program'; at = wallet.open('kdewallet', dbus.Int64(0), me), 'Secret Service'
    if sys.argv[1] == 'add': wallet.writePassword(*at, 'Another', 'mine', me)
    elif sys.argv[1] == 'list': print('\n'.join(sorted(wallet.entryList(*at, me))))
    elif sys.argv[1] == 'read': print(wallet.readPassword(*at, sys.argv[2], me))
P
wallet() { timeout 10 python3 "$HOME/wallet.py" "$@"; }
lock() { wallet lock; wait_for wallet locked || bad "locking the wallet"; }
# A number follows the name of one that came in while there was another.
entries() { wallet list | grep '^Bloodshot upload key'; }
holds() { [ "$(entries | wc -l)" = 1 ] && [ "$(wallet read "$(entries)")" = "$1" ]; }
# Nothing but the entry of another program is left.
empty() { [ "$(wallet list)" = Another ]; }
there() { dbus-send --session --print-reply --dest=org.freedesktop.secrets /org/freedesktop/secrets org.freedesktop.DBus.Peer.Ping >/dev/null 2>&1; }
ASK="KDE Wallet Service"
wait_for there || bad "KWallet didn't start: $(cat "$HOME/daemon.log")"

fresh third; start; upload; check "without a wallet, an upload works" wait_for used third
check "and the key stays in the settings" says 's3-secret-key = third'; stop; rm "$conf"

wallet login "$PASS"; start
fill_in second
check "a key typed in the settings goes into the wallet" wait_for kept; snap kwallet-kept
check "and not into the settings file" absent second
check "where another program finds it" holds second; wallet add
upload; check "an upload gets it from there" wait_for used second; quiet && ok "without asking anything" || bad "asked: $(dialogs)"

stop; lock; start; upload; answer "$ASK" password 7
check "a locked wallet asks for its password, however long that takes to type" wait_for used second
quiet && ok "once" || bad "still asks: $(dialogs)"
upload; check "and not at the next upload" wait_for used second; quiet || bad "asks again: $(dialogs)"

lock; upload; answer "$ASK" xdotool key Escape; sleep 1; quiet && [ ! -e "$HOME/used" ] && kept && ok "turning it down uploads nothing and loses nothing" || bad "turned down: $(dialogs) $(cat "$HOME/used") $(grep secret "$conf")"
upload; answer "$ASK" password; check "and it's asked for at the next upload" wait_for used second

lock; retype first; answer "$ASK" password; wait_for quiet; upload; check "a new key opens the wallet" wait_for used first
check "and takes the place of the earlier one" holds first; says 's3-secrets-to-remove = ' || bad "still to be removed: $(grep secret "$conf")"

lock; clear_key; answer "$ASK" xdotool key Escape; sleep 1; quiet && kept && ok "a key that can't be cleared isn't forgotten about" || bad "clearing, turned down: $(dialogs) $(grep secret "$conf")"
clear_key; answer "$ASK" password; check "clearing it takes it out of the wallet" wait_for says 's3-secret-in-keyring = no'; check "for good, and nothing else with it" empty
stop

fresh 'first/key "é"'; start; upload; wait_for used 'first/key "é"'
check "a key from the settings file moves at the next upload" wait_for absent first; check "with every letter" holds 'first/key "é"'
stop; "$BIN" --diagnose | sed 's/^/     /'; kill $S3 $K
[ $FAILS = 0 ] || tail -n 20 "$HOME/daemon.log" "$HOME/bloodshot.log" "$HOME/s3.log"
exit $FAILS
