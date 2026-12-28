#!/bin/bash
# Build out/boot.img (kernel + early-init) from build/. Runs in the builder container.
set -euo pipefail
W=/work; D=$(mktemp -d); mkdir -p $D/bin $D/mods /tmp/bb
f=$(ls $W/cache/busybox-*.pkg.tar.xz | head -1); bsdtar -xf "$f" -C /tmp/bb; cp $(find /tmp/bb -type f -name busybox | head -1) $D/bin/busybox
file $D/bin/busybox
mount -o loop,ro $W/build/rootfs.ext4 /mnt; M=$(echo /mnt/usr/lib/modules/*)
order() { grep "/$1\.ko[^:]*:" $M/modules.dep | head -1 | tr -d ':' | tr ' ' '\n' | grep . | tac; }
(order usb_f_acm) | awk '!s[$0]++' | while read m; do b=$(basename $m .zst); zstd -dqc $M/$m > $D/mods/$b; echo $b >> $D/mods/order; done
cat $D/mods/order; umount /mnt
install -m755 $W/scripts/early-init $D/init
mkdir $D/dev; mknod -m600 $D/dev/console c 5 1; mknod -m666 $D/dev/null c 1 3
(cd $D && find . | python3 -c 'import sys;print("\n".join(sorted(sys.stdin.read().split())))' | bsdtar --format newc --no-recursion -cf - -T - | gzip -9) > $W/build/early-init.gz
cat $W/build/zImage $W/build/*.dtb > /tmp/k
mkbootimg --kernel /tmp/k --ramdisk $W/build/early-init.gz --base 0 --kernel_offset 0x8000 --ramdisk_offset 0x02000000 \
 --second_offset 0x00f00000 --tags_offset 0x01e00000 --pagesize 2048 -o $W/out/boot.img \
 --cmdline "console=tty0 panic=20 root=PARTLABEL=userdata rootfstype=ext4 rootwait rw cma=704M msm.vram=640m msm.allow_vram_carveout=1 firmware_class.path=/usr/lib/firmware/postmarketos"
ls -la $W/out/boot.img; bsdtar -tf $W/build/early-init.gz
