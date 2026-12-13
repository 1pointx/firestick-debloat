#!/bin/bash
# Report which Wi-Fi band the Fire Stick is connected on, and which networks it can see. Changes nothing.
set -u
IP="${1:-${FIRESTICK_IP:-}}"
if [ -z "$IP" ] && [ -f "$(dirname "$0")/tv.conf" ]; then IP="$(tr -d ' \n\r' < "$(dirname "$0")/tv.conf")"; fi
if [ -z "$IP" ]; then echo "Usage: $0 <fire-stick-ip>   (or put the IP in tv.conf)"; exit 1; fi
TARGET="$IP:5555"
DIR="$(cd "$(dirname "$0")" && pwd)"
OUT="$DIR/wifi-report.txt"
adb connect "$TARGET" >/dev/null
if [ "$(adb -s "$TARGET" get-state 2>/dev/null)" != "device" ]; then
  echo "Not connected to $TARGET. Accept the prompt on the TV and run this again."; exit 1
fi
A="adb -s $TARGET"
{
echo "== Current connection (cmd wifi status) =="
$A shell cmd wifi status </dev/null 2>&1 | tr -d '\r'
echo ""
echo "== Connection details (dumpsys) =="
$A shell dumpsys wifi </dev/null 2>/dev/null | tr -d '\r' | grep -m3 -E "mWifiInfo|SSID:.*Frequency"
echo ""
echo "== Networks the stick can see =="
$A shell cmd wifi start-scan </dev/null >/dev/null 2>&1; sleep 5
$A shell cmd wifi list-scan-results </dev/null 2>&1 | tr -d '\r'
} > "$OUT"
freq="$(grep -oE 'Frequency: ?[0-9]+' "$OUT" | head -1 | grep -oE '[0-9]+')"
if [ -n "$freq" ]; then
  if [ "$freq" -ge 5900 ]; then band="6 GHz"; elif [ "$freq" -ge 4900 ]; then band="5 GHz"; else band="2.4 GHz"; fi
  echo "Fire Stick is on $band (${freq} MHz)."
else
  echo "Couldn't read the frequency automatically."
fi
echo "Full details saved to wifi-report.txt"
