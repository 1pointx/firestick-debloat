#!/bin/bash
# Step 2: disable the packages in packages-to-disable.txt. Reversible with 03-restore.sh.
set -u
IP="${1:-${FIRESTICK_IP:-}}"
if [ -z "$IP" ] && [ -f "$(dirname "$0")/tv.conf" ]; then IP="$(tr -d ' \n\r' < "$(dirname "$0")/tv.conf")"; fi
if [ -z "$IP" ]; then echo "Usage: $0 <fire-stick-ip>   (or put the IP in tv.conf)"; exit 1; fi
TARGET="$IP:5555"
DIR="$(cd "$(dirname "$0")" && pwd)"
LIST="$DIR/packages-to-disable.txt"
LOG="$DIR/disabled-by-script.txt"

# Take the "before" snapshot first if it doesn't exist yet (never overwrite it).
if [ ! -s "$DIR/snapshot/all-packages.txt" ]; then
  bash "$DIR/01-connect-and-snapshot.sh" "$IP" || exit 1
else
  adb connect "$TARGET" >/dev/null
fi

if [ "$(adb -s "$TARGET" get-state 2>/dev/null)" != "device" ]; then
  echo "Not connected to $TARGET. Run 01-connect-and-snapshot.sh first and accept the prompt on the TV."
  exit 1
fi

A="adb -s $TARGET"
INSTALLED="$($A shell pm list packages </dev/null | tr -d '\r' | sed 's/^package://')"
ALREADY_OFF="$($A shell pm list packages -d </dev/null | tr -d '\r' | sed 's/^package://')"
touch "$LOG"
done_n=0; skip_n=0; prot_n=0

while IFS= read -r line; do
  pkg="$(echo "${line%%#*}" | tr -d '[:space:]')"
  [ -z "$pkg" ] && continue
  if ! echo "$INSTALLED" | grep -qx "$pkg"; then
    echo "not on this stick  $pkg"; skip_n=$((skip_n+1)); continue
  fi
  if echo "$ALREADY_OFF" | grep -qx "$pkg"; then
    echo "already disabled   $pkg"; skip_n=$((skip_n+1)); continue
  fi
  out="$($A shell pm disable-user --user 0 "$pkg" </dev/null 2>&1 | tr -d '\r')"
  if echo "$out" | grep -q "new state"; then
    echo "DISABLED           $pkg"
    grep -qx "$pkg" "$LOG" || echo "$pkg" >> "$LOG"
    done_n=$((done_n+1))
  else
    echo "protected/refused  $pkg"; prot_n=$((prot_n+1))
  fi
done < "$LIST"

$A shell cat /proc/meminfo | head -3 | tr -d '\r' > "$DIR/snapshot/memory-after.txt"
echo ""
echo "Disabled: $done_n   Skipped (not present or already off): $skip_n   Refused by Fire OS: $prot_n"
echo "Everything disabled is listed in disabled-by-script.txt (03-restore.sh turns it all back on)."
echo ""
read -r -p "Reboot the Fire Stick now so the changes take full effect? [y/N] " ans
if [ "${ans:-n}" = "y" ] || [ "${ans:-n}" = "Y" ]; then $A reboot; echo "Rebooting..."; fi
