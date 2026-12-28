#!/bin/bash
# EXPERIMENTAL: kernel with processor speed and voltage control (msm8974-mainline/linux
# PR 33, not merged). Output: out/cpu-test/boot.img. Does not touch build/zImage or out/omarchy.
set -euo pipefail
W=/work; T=linux-v6.16.12-msm8974.tar.gz; cd /tmp
mkdir k; tar -xzf $W/cache/$T -C k --strip-components=1; cd k
for p in $W/patches/*.patch; do patch -p1 < $p; done
patch -p1 --fuzz=0 < $W/patches/cpu-speed/msm8974-linux-pr33.patch | tail -3
mount -o loop,ro $W/build/rootfs.ext4 /mnt; cp /mnt/boot/config .config; cp -r /mnt/usr/lib/modules /tmp/mods; umount /mnt; cp .config /tmp/c0
./scripts/config -d STACKPROTECTOR_PER_TASK -e KRAITCC -e QCOM_HFPLL -e ARM_QCOM_CPUFREQ_NVMEM -e CPU_THERMAL -e CPUFREQ_DT -e NVMEM_QCOM_QFPROM \
 -d CPU_FREQ_DEFAULT_GOV_CONSERVATIVE -e CPU_FREQ_DEFAULT_GOV_SCHEDUTIL
make ARCH=arm LLVM=1 olddefconfig >/dev/null; diff /tmp/c0 .config | grep '^[<>] ' || true
make ARCH=arm LLVM=1 -j$(nproc) zImage qcom/qcom-msm8974pro-oneplus-bacon.dtb 2>&1 | tail -4
grep -E 'STACKPROTECTOR_PER_TASK|KRAITCC|QCOM_HFPLL|CPUFREQ_NVMEM|CPU_THERMAL|CPUFREQ_DT=|QCOM_QFPROM' .config
mkdir -p /tmp/b/lib; mv /tmp/mods /tmp/b/lib/modules
depmod -n -e -F System.map -b /tmp/b $(ls /tmp/b/lib/modules) 2>&1 >/dev/null | tee /tmp/unres | head; echo "unresolved module symbols: $(wc -l < /tmp/unres)"; [ ! -s /tmp/unres ]
make -s ARCH=arm LLVM=1 kernelrelease
cat arch/arm/boot/zImage arch/arm/boot/dts/qcom/qcom-msm8974pro-oneplus-bacon.dtb > /tmp/kd
# early-init with the current script
mkdir /tmp/ei; (cd /tmp/ei; gunzip -c $W/build/early-init.gz | cpio -idm --quiet; install -m755 $W/scripts/early-init init
 find . | sort | cpio -o -H newc --quiet | gzip -9 > /tmp/ei.gz)
C=$(grep -o 'console=tty0[^"]*' $W/scripts/build-boot.sh)
mkbootimg --kernel /tmp/kd --ramdisk /tmp/ei.gz --base 0 --kernel_offset 0x8000 --ramdisk_offset 0x02000000 \
 --second_offset 0x00f00000 --tags_offset 0x01e00000 --pagesize 2048 -o $W/out/cpu-test/boot.img --cmdline "$C"
mkbootimg --kernel /tmp/kd --ramdisk /tmp/ei.gz --base 0 --kernel_offset 0x8000 --ramdisk_offset 0x02000000 \
 --second_offset 0x00f00000 --tags_offset 0x01e00000 --pagesize 2048 -o $W/out/cpu-test/boot-oneshot.img --cmdline "$C oneshot-restore"
dtc -I dtb -O dts arch/arm/boot/dts/qcom/qcom-msm8974pro-oneplus-bacon.dtb 2>/dev/null > $W/build/cpu/bacon-new.dts
ls -la $W/out/cpu-test; echo CPU-KERNEL-OK
