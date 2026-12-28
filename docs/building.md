# Building and emulating

Built on an Apple silicon Mac with Apple's `container` tool. The builder needs about 12 GB of memory, all capabilities (it
mounts images and registers an ARM emulator), and roughly 20 GB of disk. No step here touches a phone.

On 2026-12-27 all the builds below ran from a fresh copy of this repo, and the Omarchy image worked in the emulator. That exact image
has not been put on a phone. The phone runs an earlier build, with the later changes made by hand.

On a 10-core Mac, the builder took about 1 minute, each image 2 to 3, and each kernel 4 to 5.

## 1. Prepare

```bash
scripts/fetch-sources.sh
```
```bash
container build -t omarchy-phone-builder -f scripts/Containerfile scripts
```

All later steps run in that container, from the top folder of the repo:

```bash
alias builder='container run --rm -c 8 -m 12G --cap-add ALL -v "$PWD":/work omarchy-phone-builder'
```

## 2. Build, in this order

The small test image comes first, because the kernel build and `boot.img` read their settings and modules from it.

```bash
builder bash /work/scripts/build-rootfs.sh
```
```bash
builder bash /work/scripts/build-kernel.sh
```
```bash
container run --rm -c 8 -m 12G --cap-add ALL -e OMARCHY=1 -e PHONE_TZ=UTC -v "$PWD":/work omarchy-phone-builder bash /work/scripts/build-rootfs.sh
```

Set `PHONE_TZ` to your time zone, such as `Europe/Berlin`. The result is in `out/omarchy/`:

| File | What it is |
| --- | --- |
| `rootfs-op1.simg` | The system, for the phone's data partition |
| `boot.img` | Patched kernel and a small first program that opens a USB console |
| `lk2nd.img` | Second bootloader |

Arch Linux ARM keeps only the newest packages, so a later build will not be identical and can break. `phone-packages.txt` records
the kernel and firmware versions used.

## 3. Emulate

The phone's kernel can't run in an emulator, so this uses a generic ARM kernel with the same system. It shows whether the desktop
starts and reacts to touch. It says nothing about the phone's graphics chip, Wi-Fi or speed.

```bash
container run --rm -c 8 -m 12G --cap-add ALL -e ROOTFS=/work/build/omarchy/rootfs.ext4 -e DRIVE=emu-drive-omarchy.py -v "$PWD":/work omarchy-phone-builder bash /work/scripts/emulate.sh omarchy 600
```

`DRIVE=emu-drive-omarchy2.py` visits the app drawer, control center, themes and menu instead. Screenshots and logs go to `build/emu/`, and a run takes about
10 minutes. Look at the screenshots to judge it: the command ends without an error even if something went wrong. On a busy computer the
emulated phone can fall behind, so repeat a run full of `[timeout]` lines.
For the test image, leave out both settings and use `hyprland` or `sway` in place of `omarchy`. `sway` offers only OpenGL ES 2.0, so
Hyprland fails and the automatic fallback runs.

## Experimental faster kernel

The standard kernel can't change the processor's speed. `scripts/build-kernel-cpu.sh` adds an unmerged
[pull request](https://github.com/msm8974-mainline/linux/pull/33) that controls both speed and **voltage**, and writes
`out/cpu-test/boot.img`. Run it after step 2. Wrong voltages can crash a phone or corrupt data. We compared its
voltages with OnePlus's own for our phone's chip and they matched, but chips differ. We tested for minutes, not hours, and its author saw
random restarts before a fix that is included here.

Known problem: this build blocks some Bluetooth parts, among them keyboards and file transfer. A fix is being worked on.

`boot-oneshot.img` is the careful way to try it: at its first start it writes `/boot/good-boot.img` from the phone back to the boot
partition, so the next restart uses the old kernel. Copy your working `boot.img` to that path first.
