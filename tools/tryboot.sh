# tryboot.sh IMG : write a kernel image next to lk2nd, verify, restart, wait for the console
set -e; I=$1; N=$(stat -f %z $I); H=$(shasum -a 256 $I | cut -d' ' -f1); python3 scripts/phone-send.py $I /home/phone/try.img
python3 scripts/phone-run.py -t 60 "B=/dev/disk/by-partlabel/boot; sha256sum ~/try.img | grep -q $H && sudo dd if=/home/phone/try.img of=\$B bs=524288 seek=1 conv=notrunc,fsync status=none; sudo dd if=\$B bs=524288 skip=1 iflag=direct status=none | head -c $N | sha256sum; sudo head -c 327696 \$B | sha256sum" | tail -2 | tee build/w.txt
grep -q $H build/w.txt && grep -q 07b9709cc59a build/w.txt || { echo "WRITE MISMATCH, not restarting"; exit 1; }
O=$(python3 scripts/phone-run.py -t 10 'cat /proc/sys/kernel/random/boot_id' | tail -1)
python3 scripts/phone-run.py -t 5 'sudo systemctl reboot' >/dev/null 2>&1 || true; s=$(date +%s); sleep 15
for i in $(seq 40); do ls /dev | grep -q cu.usbmodem && { b=$(python3 scripts/phone-run.py -t 8 'cat /proc/sys/kernel/random/boot_id' 2>/dev/null | tail -1); [ ${#b} = 36 ] && [ "$b" != "$O" ] && break; }; sleep 5; done; echo "back after $(( $(date +%s)-s ))s"
