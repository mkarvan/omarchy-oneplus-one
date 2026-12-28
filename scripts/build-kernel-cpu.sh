#!/bin/bash
# EXPERIMENTAL: kernel with processor speed and voltage control (msm8974-mainline/linux
# PR 33, not merged). Output: out/cpu-test/boot.img, or out/$OUT. Does not touch build/zImage or out/omarchy.
set -euo pipefail
# SOUND=1 adds the sound driver (patches/sound); OUT=folder under out/ for the boot images
OUT=${OUT:-cpu-test}; SOUND=${SOUND:-0}
W=/work; T=linux-v6.16.12-msm8974.tar.gz; cd /tmp
mkdir k; tar -xzf $W/cache/$T -C k --strip-components=1; cd k
for p in $W/patches/*.patch; do patch -p1 < $p; done
patch -p1 --fuzz=0 < $W/patches/cpu-speed/msm8974-linux-pr33.patch | tail -3
[ $SOUND = 1 ] && for p in $W/patches/sound/*.patch; do patch -p1 --fuzz=0 < $p | grep -v '^patching' || true; done
# heat control switches this scheduler hint on, which changes struct rq and with it the checksum of
# wake_up_process(): bnep, hidp, rfcomm and others from the phone's package would no longer load
sed -i '/^config SCHED_HW_PRESSURE/,/^config /{/default y if ARM && ARM_CPU_TOPOLOGY/d}' init/Kconfig
[ ${DEBUGREG:-0} = 1 ] && sed -i 's/^#undef REGMAP_ALLOW_WRITE_DEBUGFS/#define REGMAP_ALLOW_WRITE_DEBUGFS/' drivers/base/regmap/regmap-debugfs.c # test kernels only
mount -o loop,ro $W/build/rootfs.ext4 /mnt; cp /mnt/boot/config .config; cp -r /mnt/usr/lib/modules /tmp/mods; umount /mnt; cp .config /tmp/c0
./scripts/config -d STACKPROTECTOR_PER_TASK -e KRAITCC -e QCOM_HFPLL -e ARM_QCOM_CPUFREQ_NVMEM -e CPU_THERMAL -e CPUFREQ_DT -e NVMEM_QCOM_QFPROM \
 -d CPU_FREQ_DEFAULT_GOV_CONSERVATIVE -e CPU_FREQ_DEFAULT_GOV_SCHEDUTIL
[ $SOUND = 1 ] && ./scripts/config -e SLIMBUS -e SLIM_QCOM_NGD_CTRL -e QCOM_APR -e SND_SOC_QCOM -e SND_SOC_MSM8974 -e SND_SOC_WCD9320 \
 -e SND_SOC_SIMPLE_AMPLIFIER -e SPMI_PMIC_CLKDIV -e QCOM_BAM_DMA
make ARCH=arm LLVM=1 olddefconfig >/dev/null; diff /tmp/c0 .config | grep '^[<>] ' || true
make ARCH=arm LLVM=1 -j$(nproc) zImage qcom/qcom-msm8974pro-oneplus-bacon.dtb 2>&1 | tail -4
grep -E '^CONFIG_(SLIM|SND_SOC|QCOM_APR|SND=|SPMI_PMIC_CLKDIV|QCOM_PDR|QCOM_Q6V5)' .config
grep -E 'STACKPROTECTOR_PER_TASK|KRAITCC|QCOM_HFPLL|CPUFREQ_NVMEM|CPU_THERMAL|CPUFREQ_DT=|QCOM_QFPROM' .config
mkdir -p $W/out/$OUT /tmp/b/lib; mv /tmp/mods /tmp/b/lib/modules
depmod -n -e -F System.map -b /tmp/b $(ls /tmp/b/lib/modules) 2>&1 >/dev/null | tee /tmp/unres | head; echo "unresolved module symbols: $(wc -l < /tmp/unres)"; [ ! -s /tmp/unres ]
# every module on the phone must agree with this kernel on the checksums of the symbols it uses
ls -la vmlinux.symvers Module.symvers 2>/dev/null || true
cat > /tmp/crc.py <<'PY'
import subprocess,glob,os
v={}
for l in open('vmlinux.symvers'):
    f=l.split('\t'); v[f[1]]=int(f[0],16)
bad={}; n=0
for m in glob.glob('/tmp/b/lib/modules/**/*.ko*',recursive=True):
    o=subprocess.run(['modprobe','--dump-modversions',m],capture_output=True,text=True).stdout
    n+=1
    for l in o.splitlines():
        c,s=l.split('\t')[:2]
        if s in v and v[s]!=int(c,16): bad.setdefault(s,[]).append(os.path.basename(m))
print('modules checked:',n,'symbols with a different checksum:',len(bad))
for s,m in list(bad.items())[:40]: print('  ',s,len(m),m[:6])
print('affected modules:',' '.join(sorted({x for m in bad.values() for x in m})) or 'none')
PY
python3 /tmp/crc.py
! grep -q '^CONFIG_SCHED_HW_PRESSURE=y' .config
make -s ARCH=arm LLVM=1 kernelrelease
# the SLIMbus controller has to be a module, like the remoteproc code it hooks into
[ $SOUND = 1 ] && make ARCH=arm LLVM=1 KBUILD_MODPOST_WARN=1 drivers/slimbus/slim-qcom-ngd-ctrl.ko 2>&1 | grep -v 'undefined!' | tail -3 && cp drivers/slimbus/slim-qcom-ngd-ctrl.ko $W/out/$OUT/ && strings drivers/slimbus/slim-qcom-ngd-ctrl.ko | grep vermagic
cat arch/arm/boot/zImage arch/arm/boot/dts/qcom/qcom-msm8974pro-oneplus-bacon.dtb > /tmp/kd
# early-init with the current script
mkdir /tmp/ei; (cd /tmp/ei; gunzip -c $W/build/early-init.gz | cpio -idm --quiet; install -m755 $W/scripts/early-init init
 find . | sort | cpio -o -H newc --quiet | gzip -9 > /tmp/ei.gz)
C=$(grep -o 'console=tty0[^"]*' $W/scripts/build-boot.sh)
mkbootimg --kernel /tmp/kd --ramdisk /tmp/ei.gz --base 0 --kernel_offset 0x8000 --ramdisk_offset 0x02000000 \
 --second_offset 0x00f00000 --tags_offset 0x01e00000 --pagesize 2048 -o $W/out/$OUT/boot.img --cmdline "$C"
mkbootimg --kernel /tmp/kd --ramdisk /tmp/ei.gz --base 0 --kernel_offset 0x8000 --ramdisk_offset 0x02000000 \
 --second_offset 0x00f00000 --tags_offset 0x01e00000 --pagesize 2048 -o $W/out/$OUT/boot-oneshot.img --cmdline "$C oneshot-restore"
# the way back in after a forgotten PIN: puts the good kernel back, then stops at a root command line on USB
mkbootimg --kernel /tmp/kd --ramdisk /tmp/ei.gz --base 0 --kernel_offset 0x8000 --ramdisk_offset 0x02000000 \
 --second_offset 0x00f00000 --tags_offset 0x01e00000 --pagesize 2048 -o $W/out/$OUT/boot-rescue.img --cmdline "$C oneshot-restore stay-in-early-init"
dtc -I dtb -O dts arch/arm/boot/dts/qcom/qcom-msm8974pro-oneplus-bacon.dtb 2>/dev/null > $W/build/cpu/bacon-new.dts
ls -la $W/out/$OUT; echo CPU-KERNEL-OK
