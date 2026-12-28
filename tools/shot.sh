# shot.sh REMOTE.png LOCAL.png
python3 scripts/phone-run.py -t 90 "base64 -w 1000 $1" > build/a.b64; python3 tools/unb64.py build/a.b64 "$2"; ls -la "$2"
