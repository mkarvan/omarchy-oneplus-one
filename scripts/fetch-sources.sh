#!/bin/bash
# Download what the build needs and does not fetch by itself. Run on the host, from anywhere.
# Needs curl, git and bsdtar (all part of macOS). Safe to run again.
set -euo pipefail
cd "$(dirname "$0")/.."; mkdir -p cache/src cache/emu build/cpu out/cpu-test out/omarchy
ALARM=http://mirror.archlinuxarm.org/armv7h
MOARCHY=b955c55c8434b7a568fcd7683a7b546f82a19fae

# alarm_pkg REPO NAME DEST : newest version, checked against the checksum in the repo database.
# (The mirror is plain http; the packages inside the image are checked with pacman signatures.)
alarm_pkg() {
  local db desc file sum; db=$(mktemp); curl -fsSL "$ALARM/$1/$1.db" -o "$db"
  desc=$(bsdtar -xOf "$db" '*/desc' | awk -v n="$2" 'BEGIN{RS="%FILENAME%\n"} !f && index($0,"%NAME%\n" n "\n"){print; f=1}'); rm "$db"
  file=$(head -1 <<<"$desc"); sum=$(grep -A1 '^%SHA256SUM%' <<<"$desc" | tail -1)
  [ -n "$file" ] && [ -n "$sum" ] || { echo "$2 not found in $1"; exit 1; }
  [ -s "$3/$file" ] || curl -fsSL "$ALARM/$1/$file" -o "$3/$file"
  echo "$sum  $3/$file" | shasum -a 256 -c - >&2; echo "$3/$file"
}

[ -d cache/src/moarchy ] || git clone https://github.com/SimonSchubert/moarchy cache/src/moarchy
git -C cache/src/moarchy checkout -q $MOARCHY
alarm_pkg extra busybox cache >/dev/null                 # first program in boot.img
if [ ! -s cache/emu/boot/zImage ]; then                  # generic kernel for the emulator
  k=$(alarm_pkg core linux-armv7 cache/emu); bsdtar -xf "$k" -C cache/emu; rm "$k"
fi
if [ "$(uname)" = Darwin ] && [ ! -x cache/platform-tools-old/platform-tools/fastboot ]; then
  mkdir -p cache/platform-tools-old; z=cache/platform-tools-old/pt.zip
  curl -fsSL https://dl.google.com/android/repository/platform-tools_r33.0.3-darwin.zip -o $z
  echo "84acbbd2b2ccef159ae3e6f83137e44ad18388ff3cc66bb057c87d761744e595  $z" | shasum -a 256 -c -
  unzip -q $z -d cache/platform-tools-old
fi
echo FETCH-OK
