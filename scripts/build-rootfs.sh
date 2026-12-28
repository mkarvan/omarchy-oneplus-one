#!/bin/bash
# Runs inside the builder container. Assembles an Arch Linux ARM (armv7h) root
# filesystem with the Nura/postmarketOS kernel and firmware for oneplus-bacon.
# Never touches a phone. Outputs go to /work/out.
set -euo pipefail
W=/work; R=/rootfs; C=$W/cache
# OMARCHY=1 builds the full Omarchy image; default is the hardware test image.
if [ "${OMARCHY:-0}" = 1 ]; then O=$W/out/omarchy; B=$W/build/omarchy; V=$W/overlay-omarchy; else O=$W/out; B=$W/build; V=$W/overlay; fi
ALARM=http://mirror.archlinuxarm.org
NURA=https://mirror.postmarketos.org/postmarketos/main/armv7
mkdir -p $R $C/pkg $C/apk $O $B

mountpoint -q /proc/sys/fs/binfmt_misc || mount -t binfmt_misc none /proc/sys/fs/binfmt_misc
[ -e /proc/sys/fs/binfmt_misc/qemu-arm ] || printf '%s' ':qemu-arm:M::\x7fELF\x01\x01\x01\x00\x00\x00\x00\x00\x00\x00\x00\x00\x02\x00\x28\x00:\xff\xff\xff\xff\xff\xff\xff\x00\xff\xff\xff\xff\xff\xff\xff\xff\xfe\xff\xff\xff:/usr/bin/qemu-arm-static:F' > /proc/sys/fs/binfmt_misc/register

echo "## keyring"
K=/tmp/keyring; mkdir -p $K /etc/pacman.d/gnupg
for f in archlinuxarm.gpg archlinuxarm-trusted archlinuxarm-revoked; do
  curl -fsSL "https://raw.githubusercontent.com/archlinuxarm/PKGBUILDs/master/core/archlinuxarm-keyring/$f" -o $K/$f
done
pacman-key --init
pacman-key --populate-from $K --populate archlinuxarm

cat > /tmp/pacman.conf <<P
[options]
Architecture = armv7h
SigLevel = Required DatabaseOptional
LocalFileSigLevel = Optional
ParallelDownloads = 6
DisableSandbox
[core]
Server = $ALARM/\$arch/\$repo
[extra]
Server = $ALARM/\$arch/\$repo
[alarm]
Server = $ALARM/\$arch/\$repo
P

echo "## packages"
mkdir -p $R/{dev,proc,sys,run,tmp,var/lib/pacman}; chmod 1777 $R/tmp
mount -t proc proc $R/proc; mount -t sysfs sys $R/sys; mount --rbind /dev $R/dev; mount -t tmpfs run $R/run
L=$W/scripts/packages.txt; [ "${OMARCHY:-0}" = 1 ] && L="$L $W/scripts/packages-omarchy.txt"
PK=$(cat $L | sed 's|#.*||' | tr '\n' ' ')
pacman -r $R --config /tmp/pacman.conf --gpgdir /etc/pacman.d/gnupg --cachedir $C/pkg --noconfirm -Sy $PK

echo "## phone kernel and firmware"
curl -fsSL $NURA/APKINDEX.tar.gz | tar -xz -C /tmp APKINDEX
for p in linux-postmarketos-qcom-msm8974 firmware-oneplus-bacon-adsp firmware-oneplus-bacon-modem \
         firmware-oneplus-bacon-wcnss firmware-qcom-adreno-a330 lk2nd-msm8974; do
  v=$(awk -v p="$p" 'BEGIN{RS="";FS="\n"}{n=0;v="";for(i=1;i<=NF;i++){if($i=="P:" p)n=1;if($i~/^V:/)v=substr($i,3)}if(n){print v;exit}}' /tmp/APKINDEX)
  f=$p-$v.apk; [ -s $C/apk/$f ] || curl -fsSL "$NURA/$f" -o $C/apk/$f
  mkdir -p /tmp/apk/$p; tar --warning=no-unknown-keyword -xzf $C/apk/$f -C /tmp/apk/$p
  echo "$f"
  [ $p = lk2nd-msm8974 ] && continue
  # Copy payload only (not the apk metadata dotfiles); lib/ goes to usr/lib/.
  (cd /tmp/apk/$p; for d in boot usr etc; do if [ -d $d ]; then cp -a $d $R/; fi; done
   if [ -d lib ]; then cp -a lib/. $R/usr/lib/; fi)
done | tee $O/phone-packages.txt
KV=$(ls $R/usr/lib/modules); echo "kernel $KV"
# the sound bus driver is not in the packaged kernel; built by scripts/build-kernel-cpu.sh with SOUND=1
[ ! -f $W/out/kernel/slim-qcom-ngd-ctrl.ko ] || install -Dm644 $W/out/kernel/slim-qcom-ngd-ctrl.ko $R/usr/lib/modules/$KV/updates/slim-qcom-ngd-ctrl.ko
chroot $R depmod $KV

if [ "${OMARCHY:-0}" = 1 ]; then echo "## omarchy layer"; . $W/scripts/omarchy-layer.sh; fi

echo "## configuration"
cp -r $V/. $R/
chown -R 0:0 $R/etc/systemd $R/etc/modules-load.d $R/etc/profile.d $R/usr/local
echo omarchy-one > $R/etc/hostname
echo 'LANG=en_US.UTF-8' > $R/etc/locale.conf
sed -i 's/^#en_US.UTF-8/en_US.UTF-8/' $R/etc/locale.gen
sed -i 's/^#\?DisableSandbox$/DisableSandbox/' $R/etc/pacman.conf
grep -q '^DisableSandbox' $R/etc/pacman.conf || sed -i 's/^\[options\]/[options]\nDisableSandbox/' $R/etc/pacman.conf
echo 'PARTLABEL=userdata / ext4 rw,noatime,x-systemd.growfs 0 1' > $R/etc/fstab
chroot $R locale-gen
# Both accounts stay password-locked: access is the phone's own screen, or the
# console over the USB cable. No SSH server is enabled.
chroot $R useradd -m -G wheel,video,audio,input,render -s /bin/bash phone
chroot $R passwd -l phone; chroot $R passwd -l root
echo 'phone ALL=(ALL) NOPASSWD: ALL' > $R/etc/sudoers.d/phone; chmod 440 $R/etc/sudoers.d/phone
[ "${OMARCHY:-0}" = 1 ] || cp -r $R/usr/local/share/phone-test/home/. $R/home/phone/; chroot $R chown -R phone:phone /home/phone
chmod 755 $R/usr/local/bin/*
[ "${OMARCHY:-0}" != 1 ] || { python3 $R/usr/local/bin/omarchy-phone-panel $R; chown root: $R/etc/sudoers.d/zz-omarchy-phone-buttons; chmod 440 $R/etc/sudoers.d/zz-omarchy-phone-buttons; }
chroot $R systemctl enable NetworkManager usb-console.service serial-getty@ttyGS0.service
chroot $R systemctl mask systemd-firstboot.service
if [ "${OMARCHY:-0}" = 1 ]; then chroot $R systemctl enable zram-swap.service bluetooth systemd-timesyncd systemd-resolved; chroot $R usermod -aG feedbackd phone || true; install -D /dev/null $R/var/lib/systemd/timesync/clock; fi
: > $R/etc/machine-id
umount -l $R/dev $R/run $R/sys $R/proc
# Static nodes: the kernel does not auto-mount devtmpfs and there is no initramfs.
mknod -m 600 $R/dev/console c 5 1; mknod -m 666 $R/dev/null c 1 3

echo "## images"
find $R/boot -maxdepth 1 | head; Z=$(find $R/boot -maxdepth 1 -name 'vmlinuz*' | head -1)
D=$(find $R/boot -name 'qcom-msm8974pro-oneplus-bacon.dtb' | head -1)
find /tmp/apk/lk2nd-msm8974 -name '*.img' -exec cp {} $O/ \;
U=$(du -sm $R | cut -f1); S=$((U + U/5 + 600)); echo "rootfs ${U}M, image ${S}M"
mke2fs -q -t ext4 -L omarchy-one -O ^metadata_csum_seed,^orphan_file -d $R /tmp/rootfs.ext4 ${S}M
e2fsck -fn /tmp/rootfs.ext4 | tail -2
img2simg /tmp/rootfs.ext4 /tmp/rootfs.simg
python3 $W/scripts/simg-nofill.py /tmp/rootfs.simg $O/rootfs-op1.simg
cp --sparse=always /tmp/rootfs.ext4 $B/rootfs.ext4
cp "$Z" $W/build/zImage.stock; [ -s $W/build/zImage ] || cp "$Z" $W/build/zImage; cp "$D" $W/build/
ls -la $O
bash $W/scripts/build-boot.sh; [ $O = $W/out ] || cp $W/out/boot.img $O/
(cd $O && sha256sum boot.img lk2nd.img rootfs-op1.simg > SHA256SUMS)
echo BUILD-OK
