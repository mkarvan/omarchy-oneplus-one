# Building and emulating

Built on an Apple silicon Mac with Apple's `container` tool. The builder needs about 12 GB of memory, all capabilities (it
mounts images and registers an ARM emulator), and roughly 20 GB of disk. No step here touches a phone.

On 2026-12-27 all the builds below ran from a fresh copy of these files, and the Omarchy image worked in the emulator. That exact image
has not been put on a phone. The phone runs an earlier build, with the later changes made by hand and the same kernel sources.

On a 10-core Mac, the whole build took under 10 minutes. The emulator runs took 6 to 10 minutes each.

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

The small test image comes first, because the kernels and `boot.img` read their settings and modules from it. The kernel with sound
comes before the Omarchy image, which needs a driver file from it.

```bash
builder bash /work/scripts/build-rootfs.sh
```
```bash
builder bash /work/scripts/build-kernel.sh
```
```bash
container run --rm -c 8 -m 12G --cap-add ALL -e SOUND=1 -e OUT=kernel -v "$PWD":/work omarchy-phone-builder bash /work/scripts/build-kernel-cpu.sh
```
```bash
container run --rm -c 8 -m 12G --cap-add ALL -e OMARCHY=1 -e PHONE_TZ=UTC -v "$PWD":/work omarchy-phone-builder bash /work/scripts/build-rootfs.sh
```

Set `PHONE_TZ` to your time zone, such as `Europe/Berlin`. You get:

| File | What it is |
| --- | --- |
| `out/omarchy/rootfs-op1.simg` | The system, for the phone's data partition |
| `out/omarchy/lk2nd.img` | Second bootloader |
| `out/kernel/boot.img` | The full kernel: sound, sleep and processor speed |
| `out/kernel/boot-oneshot.img` | The same, but restores a known good kernel at its first start |
| `out/kernel/boot-rescue.img` | A root command line over USB, for a [forgotten PIN](flashing.md#forgotten-pin) |
| `out/omarchy/boot.img` | The standard kernel, without sound and stuck near 960 MHz. A safe fallback |

Arch Linux ARM keeps only the newest packages, so a later build will not be identical and can break. `phone-packages.txt` records
the kernel and firmware versions used.

### The kernels

Both start from postmarketOS's 6.16.12 kernel and settings, plus the fixes in `patches/`. The full kernel adds two larger changes:

- **Processor speed**, from an unmerged [pull request](https://github.com/msm8974-mainline/linux/pull/33). It controls **voltage** too, and
  wrong voltages can crash a phone or corrupt data. We compared its voltages with OnePlus's own for our phone's chip and they matched, but
  chips differ. We tested for minutes, not days, and its author saw random restarts before a fix that is included here.
- **Sound**, from the Fairphone 2 port, with our additions for the OnePlus One.

`boot-oneshot.img` is the careful way to try a new kernel. At its first start it writes `/boot/good-boot.img` from the phone back to the
boot partition, so the next restart uses the old kernel. Copy a working `boot.img` to that path first.

## 3. Emulate

The phone's kernel can't run in an emulator, so this uses a generic ARM kernel with the same system. It shows whether the desktop
starts and reacts to touch. It says nothing about the phone's graphics chip, Wi-Fi or speed.

```bash
container run --rm -c 8 -m 12G --cap-add ALL -e ROOTFS=/work/build/omarchy/rootfs.ext4 -e DRIVE=emu-drive-omarchy.py -v "$PWD":/work omarchy-phone-builder bash /work/scripts/emulate.sh omarchy 600
```

`DRIVE=emu-drive-omarchy2.py` visits the app drawer, control center, themes and menu instead, and
`DRIVE=emu-drive-omarchy3.py` tries the screen-off time, the Rotate button and full-screen turning.
`DRIVE=emu-drive-omarchy4.py` sets a PIN and then taps the added buttons in the pull-down panel.
`DRIVE=emu-drive-omarchy5.py` checks that each app gets its own screen, and what the touch keys do. Screenshots and logs go to `build/emu/`, and a run takes about
10 minutes. Look at the screenshots to judge it: the command ends without an error even if something went wrong. On a busy computer the
emulated phone can fall behind, so repeat a run full of `[timeout]` lines.
For the test image, leave out both settings and use `hyprland` or `sway` in place of `omarchy`. `sway` offers only OpenGL ES 2.0, so
Hyprland fails and the automatic fallback runs.
