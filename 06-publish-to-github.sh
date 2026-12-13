#!/bin/bash
# Publish this folder to a new GitHub repo using your Terminal's GitHub login (gh CLI).
set -u
cd "$(dirname "$0")" || exit 1
NAME="firestick-debloat"
DESC="Debloat an Amazon Fire TV Stick 4K over ADB: ads, telemetry and bloat off, fully reversible, no root."

command -v git >/dev/null 2>&1 || { echo "git isn't installed. Run: xcode-select --install"; exit 1; }
if ! command -v gh >/dev/null 2>&1; then
  echo "Installing the GitHub CLI..."; brew install gh || exit 1
fi
if ! gh auth status >/dev/null 2>&1; then
  echo "Sign in to GitHub (a browser window will open):"; gh auth login --web --git-protocol https || exit 1
fi
LOGIN="$(gh api user -q .login)" || exit 1
FULLNAME="$(gh api user -q '.name // empty')"
echo "Signed in to GitHub as: $LOGIN"

if gh repo view "$LOGIN/$NAME" >/dev/null 2>&1; then
  echo "A repo named $NAME already exists on your account: https://github.com/$LOGIN/$NAME"
  echo "Nothing was uploaded."; exit 1
fi

while read -r -t 1 _junk; do :; done  # ignore stray Enter presses left over from sign-in
read -r -p "Make the repo public (anyone can see it) or private? [public/private] " VIS
case "$VIS" in private|Private|p) VIS=private;; public|Public|"") VIS=public;; *) echo "Please answer public or private."; exit 1;; esac

if [ ! -f LICENSE ]; then
  HOLDER="${FULLNAME:-$LOGIN}"
  cat > LICENSE <<LIC
MIT License

Copyright (c) 2026 $HOLDER

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.
LIC
fi

[ -d .git ] || git init -q -b main
if [ -z "$(git config user.email)" ]; then
  ID="$(gh api user -q .id)"
  git config user.name "${FULLNAME:-$LOGIN}"
  git config user.email "$ID+$LOGIN@users.noreply.github.com"
fi
git add -A
echo ""
echo "These files will be uploaded ($VIS):"
git diff --cached --name-only | sed 's/^/  /'
while read -r -t 1 _junk; do :; done  # ignore stray Enter presses left over from sign-in
read -r -p "Upload them to github.com/$LOGIN/$NAME? [y/N] " OK
[ "$OK" = "y" ] || [ "$OK" = "Y" ] || { echo "Cancelled. Nothing was uploaded."; exit 0; }

git commit -q -m "Fire TV Stick 4K debloat scripts

Snapshot, debloat, verify, restore and Wi-Fi check scripts for Fire OS 8 over ADB.

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>
Claude-Session: https://claude.ai/code/session_01KPwcJevgwU8xEgSmx54cqn" || exit 1
gh repo create "$NAME" --"$VIS" --description "$DESC" --source . --remote origin --push || exit 1
gh repo edit "$LOGIN/$NAME" --add-topic fire-tv --add-topic adb --add-topic debloat --add-topic android-tv --add-topic bash >/dev/null 2>&1
echo ""
echo "Published: https://github.com/$LOGIN/$NAME"
