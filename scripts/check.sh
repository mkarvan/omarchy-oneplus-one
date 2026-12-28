#!/bin/bash
# Offline checks on the built image, inside the builder container.
W=/work; mkdir -p /m; mount -o loop,ro $W/build/rootfs.ext4 /m || exit 1
fdtget -t s $W/build/*.dtb / compatible; fdtget -t x $W/build/*.dtb / qcom,msm-id qcom,board-id
echo "-- firmware named by the phone's device tree"
dtc -q -I dtb -O dts $W/build/*.dtb > /tmp/d.dts; grep -E 'firmware-name|stdout-path' /tmp/d.dts
for f in $(grep firmware-name /tmp/d.dts | grep -oE '"[^"]+"' | tr -d '"'); do ls -L /m/usr/lib/firmware/$f* /m/usr/lib/firmware/postmarketos/$f* 2>/dev/null || echo "MISSING $f"; done
ls -la /m/usr/lib/firmware /m/usr/lib/firmware/postmarketos /m/usr/lib/firmware/qcom | head -40
echo "-- built into kernel?"
for c in MMC_SDHCI_MSM MSM_GCC_8974 PINCTRL_MSM8X74 REGULATOR_QCOM_RPM REGULATOR_QCOM_SMD_RPM QCOM_SMD_RPM RPMSG_QCOM_SMD MFD_SPMI_PMIC SPMI_MSM_PMIC_ARB PHY_QCOM_USB_HS DRM_MSM DRM_MSM_DSI EXT4_FS INTERCONNECT_QCOM_MSM8974 BACKLIGHT_LM3630A; do grep -E "CONFIG_$c[= ]" /m/boot/config || echo "absent $c"; done
echo "-- modules"; for m in rmi_i2c pm8941_pwrkey evdev usb_f_acm wcn36xx; do find /m/usr/lib/modules -name "$m.ko*" -o -name "$(echo $m | tr _ -).ko*"; done
echo "-- mesa"; ls /m/usr/lib/libgallium* /m/usr/lib/dri 2>/dev/null; strings -n 6 /m/usr/lib/libgallium*.so | grep -cE '^freedreno|FD3|a3xx'
echo "-- libs"; mount -t binfmt_misc none /proc/sys/fs/binfmt_misc 2>/dev/null; echo ':qemu-arm:M::\x7fELF\x01\x01\x01\x00\x00\x00\x00\x00\x00\x00\x00\x00\x02\x00\x28\x00:\xff\xff\xff\xff\xff\xff\xff\x00\xff\xff\xff\xff\xff\xff\xff\xff\xfe\xff\xff\xff:/usr/bin/qemu-arm-static:F' > /proc/sys/fs/binfmt_misc/register
for b in Hyprland sway qs foot squeekboard glmark2-es2-wayland; do n=$(chroot /m ldd /usr/bin/$b 2>&1 | grep -c 'not found'); echo "$b missing libs: $n"; done
chroot /m Hyprland --version | head -2; chroot /m sway --version
