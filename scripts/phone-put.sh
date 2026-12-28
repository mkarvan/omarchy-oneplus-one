#!/bin/bash
# phone-put.sh LOCAL REMOTE : copy a small text file over the USB console
b=$(gzip -9c "$1" | base64 | tr -d '\n'); cd "$(dirname "$0")/.."; a=("cat /dev/null > /tmp/u")
while [ -n "$b" ]; do a+=("echo -n ${b:0:600} >> /tmp/u"); b=${b:600}; done
python3 scripts/phone-run.py "${a[@]}" "base64 -d /tmp/u | gunzip > $2; sha256sum $2" | tail -1; shasum -a 256 "$1"
