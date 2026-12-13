#!/bin/bash
# Undo: re-enable every package 02-debloat.sh disabled.
set -u
IP="${1:-${FIRESTICK_IP:-}}"
if [ -z "$IP" ] && [ -f "$(dirname "$0")/tv.conf" ]; then IP="$(tr -d ' \n\r' < "$(dirname "$0")/tv.conf")"; fi
if [ -z "$IP" ]; then echo "Usage: $0 <fire-stick-ip>   (or put the IP in tv.conf)"; exit 1; fi
TARGET="$IP:5555"
DIR="$(cd "$(dirname "$0")" && pwd)"
LOG="$DIR/disabled-by-script.txt"
[ -s "$LOG" ] || { echo "Nothing to restore."; exit 0; }
adb connect "$TARGET" >/dev/null
while IFS= read -r pkg; do
  [ -z "$pkg" ] && continue
  adb -s "$TARGET" shell pm enable "$pkg" </dev/null | tr -d '\r'
done < "$LOG"
echo "Restored. Reboot the stick: adb -s $TARGET reboot"
