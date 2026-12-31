#!/bin/sh
# The upload key in the real KeePassXC, in a container of e2e/wallets.sh. It goes through the steps a
# person would: https://github.com/eduardozf/bloodshot/issues/20.
ALWAYS='[a-z]*\.kdbx'; . "$(dirname "$0")/wallet.sh"
echo "with $(keepassxc --version)"
db="$HOME/db.kdbx"; cli() { how=$1; shift; echo "$PASS" | keepassxc-cli "$how" -q "$@" 2>/dev/null; }
# A database whose entries other programs may ask for, as Database Settings > Secret Service Integration has it.
printf '%s\n%s\n' "$PASS" "$PASS" | keepassxc-cli db-create -q -p "$HOME/new.kdbx" >/dev/null 2>&1; cli export -f xml "$HOME/new.kdbx" > "$HOME/new.xml"
python3 - "$HOME/new.xml" <<'P'
import base64, re, sys, uuid
text = open(sys.argv[1]).read(); root = uuid.UUID(bytes=base64.b64decode(re.search(r'<Group>\s*<UUID>(.*?)</UUID>', text)[1]))
shared = '<CustomData><Item><Key>FDO_SECRETS_EXPOSED_GROUP</Key><Value>{%s}</Value></Item></CustomData>' % root
open(sys.argv[1], 'w').write(text.replace('</Meta>', shared + '</Meta>', 1))
P
printf '%s\n%s\n' "$PASS" "$PASS" | keepassxc-cli import -q -p "$HOME/new.xml" "$db" >/dev/null 2>&1 || bad "making a database"
cp "$db" "$HOME/other.kdbx"
# Only the integration itself is turned on. What it asks, and when, is left as it comes.
mkdir -p "$HOME/.config/keepassxc"; printf '[General]\nConfigVersion=2\nUpdateCheckMessageShown=true\n[FdoSecrets]\nEnabled=true\n' > "$HOME/.config/keepassxc/keepassxc.ini"
echo "$PASS" | keepassxc --pw-stdin "$db" > "$HOME/daemon.log" 2>&1 & K=$!
titled() { xdotool search --onlyvisible --name "$1" >/dev/null 2>&1; }
shared() { dbus-send --session --print-reply --dest=org.freedesktop.secrets /org/freedesktop/secrets org.freedesktop.Secret.Service.ReadAlias string:default 2>/dev/null | grep -q /collection/; }
wait_for titled '^db.kdbx - KeePassXC' && wait_for shared || bad "KeePassXC didn't start: $(cat "$HOME/daemon.log")"
lock() { keepassxc --lock >/dev/null 2>&1; wait_for titled "^${1:-db}.kdbx \[Locked\]" || bad "locking the database"; }
# What its own command finds in the file.
entries() { cli ls -R -f "$db" | grep -c "^${1:-}Bloodshot upload key"; }
holds() { [ "$(entries)" = 1 ] && [ "$(cli show -s -a Password "$db" 'Bloodshot upload key')" = "$1" ]; }
empty() { [ "$(entries)" = 0 ]; }
UNLOCK="Unlock Database" ASK="Access Request"

start; fill_in second
check "a key typed in the settings goes into the database" wait_for kept; snap keepassxc-kept
check "and not into the settings file" absent second
check "where KeePassXC's own command finds it" wait_for holds second
upload; check "an upload gets it from there" wait_for used second; quiet && ok "without asking anything" || bad "asked: $(dialogs)"

stop; start; upload; answer "$ASK" xdotool key Return; check "after a restart it asks whether Bloodshot may have it" wait_for used second
upload; check "and remembers that for as long as Bloodshot runs" wait_for used second; quiet || bad "asks again: $(dialogs)"

stop; lock; start; upload; answer "$UNLOCK" password 7; answer "$ASK" xdotool key Return
check "a locked database asks for its password, however long that takes to type" wait_for used second
quiet && ok "once" || bad "still asks: $(dialogs)"
upload; check "and not at the next upload" wait_for used second; quiet || bad "asks again: $(dialogs)"

lock; upload; answer "$UNLOCK" xdotool key Escape; sleep 1; quiet && [ ! -e "$HOME/used" ] && kept && ok "turning it down uploads nothing and loses nothing" || bad "turned down: $(dialogs) $(cat "$HOME/used") $(grep secret "$conf")"
upload; answer "$UNLOCK" password; check "and it's asked for at the next upload" wait_for used second

stop; start; upload; answer "$ASK" xdotool key Escape; sleep 1; quiet && [ ! -e "$HOME/used" ] && kept && ok "so does not letting Bloodshot have it" || bad "denied: $(dialogs) $(cat "$HOME/used") $(grep secret "$conf")"

stop; lock; start; retype first; answer "$UNLOCK" password; answer "$ASK" xdotool key Return; wait_for quiet; upload; check "a new key opens the database" wait_for used first
check "and takes the place of the earlier one" wait_for holds first; says 's3-secrets-to-remove = ' || bad "still to be removed: $(grep secret "$conf")"

stop; start; retype third; answer "$ASK" xdotool key Escape; check "an earlier one that Bloodshot may not have is left for later" wait_for left; kept && quiet || bad "replacing, denied: $(dialogs) $(grep secret "$conf")"
lock; clear_key; answer "$UNLOCK" xdotool key Escape; sleep 1; quiet && ok "clearing both asks for the password once" || bad "asks again: $(dialogs)"
kept && left && ok "and forgets about neither if that's turned down" || bad "clearing, turned down: $(grep secret "$conf")"
clear_key; answer "$UNLOCK" password; answer "$ASK" xdotool key Return; check "clearing it takes it out of the database" wait_for says 's3-secret-in-keyring = no'; check "for good" wait_for empty
[ "$(entries 'Recycle Bin/')" = 3 ] && ok "or rather, to KeePassXC's recycle bin" || bad "the recycle bin: $(cli ls -R -f "$db")"
stop

fresh 'first/key "é"'; start; upload; wait_for used 'first/key "é"'
check "a key from the settings file moves at the next upload" wait_for absent first; check "with every letter" wait_for holds 'first/key "é"'

# New keys go to the database in front, but this one stays where it is.
other() { keepassxc "$HOME/other.kdbx" >/dev/null 2>&1; wait_for titled '^other.kdbx' || bad "putting another database in front"; }
other
upload; check "with another database in front, an upload still finds the key" wait_for used 'first/key "é"'; quiet && ok "without asking for the other one's password" || bad "asked: $(dialogs)"
lock other; upload; answer "$UNLOCK" password; answer "$UNLOCK" password; check "with both locked, it goes on to the one that has the key" wait_for used 'first/key "é"'; quiet || bad "still asks: $(dialogs)"
other; lock other; clear_key; answer "$UNLOCK" password; answer "$UNLOCK" xdotool key Escape; sleep 1; quiet && kept && ok "and doesn't take the key for gone before it has looked there" || bad "clearing, turned down: $(dialogs) $(grep secret "$conf")"
stop; "$BIN" --diagnose | sed 's/^/     /'; kill $S3 $K
[ $FAILS = 0 ] || tail -n 20 "$HOME/daemon.log" "$HOME/bloodshot.log" "$HOME/s3.log"
exit $FAILS
