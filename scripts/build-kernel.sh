#!/bin/bash
# Rebuild the Nura kernel with patches/, same version and config. Output: build/zImage
set -euo pipefail
W=/work; T=linux-v6.16.12-msm8974.tar.gz; cd /tmp
S=6e67e6c86e36e235bad086ea2984c0885eb2e47264e667aa177df8ed7c29edbb23a866407dc59bdd39cfb95f6677e755a426eff485a93898c01997a6a6fcdd9c
[ -s $W/cache/$T ] || curl -fsSL https://github.com/msm8974-mainline/linux/archive/v6.16.12-msm8974/$T -o $W/cache/$T
echo "$S  $W/cache/$T" | sha512sum -c
mkdir k; tar -xzf $W/cache/$T -C k --strip-components=1; cd k
for p in $W/patches/*.patch; do patch -p1 < $p; done
mount -o loop,ro $W/build/rootfs.ext4 /mnt; cp /mnt/boot/config .config; cp -r /mnt/usr/lib/modules /tmp/mods; umount /mnt; cp .config /tmp/c0
# The packaged modules use the global stack canary, so keep that ABI.
./scripts/config -d STACKPROTECTOR_PER_TASK; make ARCH=arm LLVM=1 olddefconfig >/dev/null; diff /tmp/c0 .config | grep '^[<>] ' | head -20 || true
make ARCH=arm LLVM=1 -j$(nproc) zImage 2>&1 | tail -5
make -s ARCH=arm LLVM=1 kernelrelease; cp arch/arm/boot/zImage $W/build/zImage; ls -la $W/build/zImage; grep -E ' (__bss_start|_end)$' System.map; ! grep STACKPROTECTOR_PER_TASK=y .config
mkdir -p /tmp/b/lib; mv /tmp/mods /tmp/b/lib/modules; depmod -n -e -F System.map -b /tmp/b $(ls /tmp/b/lib/modules) 2>&1 >/dev/null | tee /tmp/unres | head; echo "unresolved module symbols: $(wc -l < /tmp/unres)"; [ ! -s /tmp/unres ]
echo KERNEL-OK
