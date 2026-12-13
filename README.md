# Fire TV Stick 4K Debloat

Shell scripts that remove ads, telemetry and preinstalled bloat from an Amazon Fire TV Stick 4K over ADB, with no root. Each script records what it changes and can undo it, and there's a check that confirms the result on the device itself.

Every package is turned off with `pm disable-user`. Nothing is uninstalled, and `03-restore.sh` turns everything back on.

## Results

Tested on a **Fire TV Stick 4K (2nd gen, model AFTKM)** running **Fire OS 8.1.8.6**:

| | |
|---|---|
| Packages disabled | 52 of 53 (1 not present on this firmware, 0 refused by Fire OS) |
| Free RAM (`MemAvailable`) | 465 MB → 526 MB after reboot (+61 MB, about 13%) |
| System apps verified still enabled | Home screen, Appstore, Settings, Alexa voice search, Prime Video, screensaver, system updates |
| Sideloaded/third-party apps | All untouched and verified enabled |
| Wi-Fi | 5 GHz (ch. 40), −40 dBm, 1080 Mbps link, 0 lost packets |

## What it disables

The full list, with comments, is in [`packages-to-disable.txt`](packages-to-disable.txt). Put `#` in front of a line to keep that app.

- **Telemetry and tracking:** metrics, logging and performance collectors, ACR (automatic content recognition), Wi-Fi password sync, presence sensing
- **Ads and promos:** home-screen ad sync, advertising ID, sponsored previews, recommendations, Amazon Shopping, upgrade promos, notification popups
- **Preinstalled apps:** Amazon Music, Amazon Photos, Luna/Game Hub, Amazon Kids, miniTV, tutorials, Ambient Experience
- **Alexa extras:** alarms and timers, Alexa music playback, calling and Drop In, whole-home audio, smart-home dashboards

**Kept on purpose:** the home screen, Settings, Appstore, remote and HDMI-CEC, system updates, Alexa voice search, Prime Video, casting, the screensaver, the Silk browser and the Live tab.

## Usage

Requirements: a Mac or Linux machine with `adb` (`brew install android-platform-tools`), and a Fire TV with **Settings → My Fire TV → Developer Options → ADB Debugging** turned on. Find its IP under **My Fire TV → About → Network**.

```bash
echo "192.168.1.50" > tv.conf        # your Fire TV's IP (git-ignored)

bash 01-connect-and-snapshot.sh      # connect and save a "before" snapshot (read-only)
bash 02-debloat.sh                   # disable the packages, then offer to reboot
bash 04-verify.sh                    # confirm the changes held and nothing important broke
bash 03-restore.sh                   # undo: re-enable everything 02 disabled
bash 05-wifi-check.sh                # optional: Wi-Fi band, signal and link speed
```

Accept the "Allow USB debugging" prompt on the TV the first time you connect. Every script also takes the IP as its first argument.

## How it stays safe

- **Snapshot first.** The device's package list, memory and storage are saved before any change, and never overwritten.
- **Records only what it changes.** Packages that are missing, protected by Fire OS, or already disabled are skipped, so the restore never re-enables something that was off before.
- **Safe to run again.** Rerun `02-debloat.sh` after a Fire OS update re-enables packages; `04-verify.sh` will show when that happens.
- **Tested before running.** The scripts were tested against a simulated `adb` that behaves like the real one, including protected and pre-disabled packages.

## Things I learned

From building and testing this myself:

- **`adb shell` reads stdin.** Inside a `while read` loop it consumes the rest of the input file, so only the first package gets processed. Every `adb shell` call in a loop uses `</dev/null`.
- **Prime Video's package name is different on Fire OS 8.** On this stick it's `com.amazon.firebat`, not `com.amazon.amazonvideo.livingroom`.
- **Fire OS refuses to disable some packages.** The scripts treat a refusal as a skip, not a failure.

From other people's testing (see Credits):

- **Some packages are load-bearing.** CleanYourTV found that disabling `com.amazon.imp` together with a few others left the home screen black on this model, so it stays enabled here.
- **The Amazon launcher can't be disabled on Fire OS 8.** The Glass launcher project documents that `pm disable-user` is refused for it. That's why the home-screen banner and sponsored row need a replacement launcher or DNS-level blocking.

## Credits

- **[CleanYourTV](https://github.com/Gathin23/cleanyourtv)** by Gathin: `packages-to-disable.txt` is adapted from its Fire TV Stick 4K (2023) example list (MIT License, notice in [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md)). Changes here: the Silk browser and Live tab are kept, and the comments are rewritten.
- **[Fire TV Glass launcher](https://github.com/ivantrj/firetv-glass-launcher)** by ivantrj: reference for how Fire OS 8 handles the home screen and protected packages. No code from it is included.
- **Claude (Anthropic)** helped write and test the scripts and this README.

## Disclaimer

Use at your own risk. Changes are reversible with `03-restore.sh`, and a factory reset restores the stock state.
