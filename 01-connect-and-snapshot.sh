#!/bin/bash
# Step 1: connect to the Fire Stick over ADB and save a snapshot of its current state.
# Changes nothing on the stick.
set -u
IP="${1:-${FIRESTICK_IP:-}}"
if [ -z "$IP" ] && [ -f "$(dirname "$0")/tv.conf" ]; then IP="$(tr -d ' \n\r' < "$(dirname "$0")/tv.conf")"; fi
if [ -z "$IP" ]; then echo "Usage: $0 <fire-stick-ip>   (or put the IP in tv.conf)"; exit 1; fi
TARGET="$IP:5555"
DIR="$(cd "$(dirname "$0")" && pwd)"
SNAP="$DIR/snapshot"
mkdir -p "$SNAP"

if ! command -v adb >/dev/null 2>&1; then
  if command -v brew >/dev/null 2>&1; then
    echo "Installing ADB with Homebrew..."
    brew install android-platform-tools || exit 1
  else
    echo "Homebrew isn't installed. Install Homebrew (https://brew.sh) or download Android platform-tools from developer.android.com."
    exit 1
  fi
fi

adb connect "$TARGET"
echo ""
echo ">> Look at the TV: if it asks to allow USB debugging, tick 'Always allow from this computer' and press OK."
echo ""

state=""
for i in $(seq 1 30); do
  state="$(adb -s "$TARGET" get-state 2>/dev/null)"
  [ "$state" = "device" ] && break
  sleep 2
done

if [ "$state" != "device" ]; then
  echo "Couldn't connect. Check that ADB Debugging is on and the TV prompt was accepted, then run this again."
  adb devices
  exit 1
fi

A="adb -s $TARGET"
clean() { tr -d '\r' | sed 's/^package://' | sort; }

$A shell getprop ro.build.version.name | tr -d '\r' > "$SNAP/fireos-version.txt"
$A shell getprop ro.product.model     | tr -d '\r' > "$SNAP/model.txt"
$A shell pm list packages -3 | clean > "$SNAP/third-party-apps.txt"
$A shell pm list packages -s | clean > "$SNAP/system-packages.txt"
$A shell pm list packages    | clean > "$SNAP/all-packages.txt"
$A shell pm list packages -d | clean > "$SNAP/already-disabled.txt"
$A shell cat /proc/meminfo | head -3 | tr -d '\r' > "$SNAP/memory-before.txt"
$A shell df /data | tr -d '\r' > "$SNAP/storage-before.txt"
$A shell ps -A | tr -d '\r' | tail -n +2 | wc -l | tr -d ' ' > "$SNAP/processes-before.txt"

echo ""
echo "Snapshot saved to $SNAP"
echo "Fire OS: $(cat "$SNAP/fireos-version.txt")  |  Model: $(cat "$SNAP/model.txt")"
echo "Third-party apps: $(wc -l < "$SNAP/third-party-apps.txt")  |  Total packages: $(wc -l < "$SNAP/all-packages.txt")"
echo ""
echo "Snapshot done (nothing on the stick was changed)."
