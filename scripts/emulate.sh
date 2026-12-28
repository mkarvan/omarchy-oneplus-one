#!/bin/bash
# Boot a COPY of the image in QEMU with a generic ARM kernel (the phone's own
# kernel has no emulator support). Software graphics limited to OpenGL ES 3.0,
# the version the phone's GPU offers. Usage: emulate.sh [hyprland|sway] [seconds]
WMODE=${1:-hyprland}; T=${2:-300}; W=/work; S=$W/build/emu; mkdir -p $S; cd /tmp
cp --sparse=always ${ROOTFS:-$W/build/rootfs.ext4} r.ext4; mkdir -p m; mount -o loop r.ext4 m
cp -r $W/cache/emu/usr/lib/modules/* m/usr/lib/modules/
KV=$(ls $W/cache/emu/usr/lib/modules); depmod -b m/usr $KV 2>/dev/null; [ -s m/usr/lib/modules/$KV/modules.dep ] || depmod -b m $KV
printf 'virtio-gpu\nvirtio_mmio\nvirtio_input\nevdev\n' > m/etc/modules-load.d/emu.conf
printf 'export MESA_GLES_VERSION_OVERRIDE=3.0\n' > m/etc/profile.d/emu.sh
# sway mode: offer only ES 2.0, so Hyprland must fail and the automatic fallback runs
[ $WMODE = sway ] && printf 'export MESA_GLES_VERSION_OVERRIDE=2.0\n' > m/etc/profile.d/emu.sh
# serial login for collecting logs
mkdir -p m/etc/systemd/system/serial-getty@ttyAMA0.service.d
printf '[Service]\nExecStart=\nExecStart=-/usr/bin/agetty --autologin phone --keep-baud 115200 %%I vt220\n' > m/etc/systemd/system/serial-getty@ttyAMA0.service.d/a.conf
# the emulator has no charger to report, so tell the sleep service to stay awake
install -d -o 1000 -g 1000 m/home/phone/.local/state/omarchy/indicators; touch m/home/phone/.local/state/omarchy/indicators/stay-awake
umount m
SZ=$(stat -c %s r.ext4); truncate -s $((SZ+4194304)) disk.img
echo 'label: gpt
start=2048, size='$((SZ/512))', name="userdata"' | sfdisk -q disk.img
dd if=r.ext4 of=disk.img bs=1M seek=1 conv=notrunc,sparse status=none; rm r.ext4
qemu-system-arm -M virt,highmem=off -cpu cortex-a15 -smp 4 -m 3000 -accel tcg,thread=multi \
  -kernel $W/cache/emu/boot/zImage ${INITRD:+-initrd $INITRD} -append "console=ttyAMA0 console=tty0 root=PARTLABEL=userdata rootfstype=ext4 rootwait rw" \
  -drive if=none,id=d,file=disk.img,format=raw ${BLK:--device virtio-blk-pci,drive=d} \
  -device virtio-gpu-pci,xres=1080,yres=1920 -device virtio-multitouch-pci -display none \
  -serial unix:/tmp/ser,server,nowait -qmp unix:/tmp/qmp,server,nowait -monitor none -nic none &
Q=$!
python3 $W/scripts/${DRIVE:-emu-drive.py} $T $S/$WMODE; kill $Q
