#!/bin/bash
# Check that the debloat worked and nothing important broke. Changes nothing on the stick.
# Best run a few minutes after the stick has rebooted.
set -u
IP="${1:-${FIRESTICK_IP:-}}"
if [ -z "$IP" ] && [ -f "$(dirname "$0")/tv.conf" ]; then IP="$(tr -d ' \n\r' < "$(dirname "$0")/tv.conf")"; fi
if [ -z "$IP" ]; then echo "Usage: $0 <fire-stick-ip>   (or put the IP in tv.conf)"; exit 1; fi
TARGET="$IP:5555"
DIR="$(cd "$(dirname "$0")" && pwd)"
SNAP="$DIR/snapshot"
LOG="$DIR/disabled-by-script.txt"
REPORT="$DIR/verify-report.txt"

adb connect "$TARGET" >/dev/null
if [ "$(adb -s "$TARGET" get-state 2>/dev/null)" != "device" ]; then
  echo "Not connected to $TARGET. Accept the prompt on the TV and run this again."; exit 1
fi
A="adb -s $TARGET"
DISABLED_NOW="$($A shell pm list packages -d </dev/null | tr -d '\r' | sed 's/^package://')"
ENABLED_NOW="$($A shell pm list packages -e </dev/null | tr -d '\r' | sed 's/^package://')"

{
echo "Fire Stick debloat check - $(date)"
echo ""
echo "== 1. Packages the script disabled =="
ok=0; bad=0
if [ -s "$LOG" ]; then
  while IFS= read -r p; do
    [ -z "$p" ] && continue
    if echo "$DISABLED_NOW" | grep -qx "$p"; then ok=$((ok+1)); else echo "  NOT disabled anymore: $p"; bad=$((bad+1)); fi
  done < "$LOG"
fi
echo "  Still disabled: $ok   Turned back on (e.g. by an update): $bad"
echo ""
echo "== 2. Important apps still enabled =="
for p in com.amazon.tv.launcher com.amazon.imp com.amazon.venezia com.amazon.tv.settings.v2 \
         com.amazon.vizzini com.amazon.firebat com.amazon.ftv.screensaver \
         com.amazon.device.software.ota; do
  if echo "$ENABLED_NOW" | grep -qx "$p"; then echo "  OK       $p"
  elif echo "$DISABLED_NOW" | grep -qx "$p"; then echo "  PROBLEM  $p is disabled"
  else echo "  n/a      $p (not on this stick)"; fi
done
echo ""
echo "== 3. Third-party apps =="
if [ -s "$SNAP/third-party-apps.txt" ]; then
  while IFS= read -r p; do
    [ -z "$p" ] && continue
    if echo "$ENABLED_NOW" | grep -qx "$p"; then echo "  OK       $p"; else echo "  PROBLEM  $p is missing or disabled"; fi
  done < "$SNAP/third-party-apps.txt"
else
  echo "  (no snapshot found)"
fi
echo ""
echo "== 4. Before vs after =="
before_avail="$(grep MemAvailable "$SNAP/memory-before.txt" 2>/dev/null | tr -s ' ' | cut -d' ' -f2)"
now_avail="$($A shell cat /proc/meminfo </dev/null | tr -d '\r' | grep MemAvailable | tr -s ' ' | cut -d' ' -f2)"
before_ps="$(cat "$SNAP/processes-before.txt" 2>/dev/null)"
now_ps="$($A shell ps -A </dev/null | tr -d '\r' | tail -n +2 | wc -l | tr -d ' ')"
[ -n "$before_avail" ] && echo "  Free RAM before: $((before_avail/1024)) MB"
[ -n "$now_avail" ] && echo "  Free RAM now:    $((now_avail/1024)) MB"
[ -n "$before_ps" ] && echo "  Processes before: $before_ps"
echo "  Processes now:    $now_ps"
echo ""
echo "Note: compare RAM after a reboot. Right after debloating, before a reboot, the numbers are not meaningful."
} | tee "$REPORT"
echo ""
echo "Saved to verify-report.txt"
