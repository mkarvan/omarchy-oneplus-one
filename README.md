# Omarchy on a OnePlus One

[Omarchy](https://github.com/basecamp/omarchy) 4.0.4 running on a 2014 phone: Snapdragon 801, 32-bit, 3 GB of memory.
Hyprland draws on the phone's own graphics chip, and the phone starts it by itself, without a computer.

<p align="center">
  <img src="docs/phone-tour.gif" width="270" alt="Home screen, apps, control center and the Gruvbox theme on the phone">
  <img src="docs/screenshots/phone-youtube-2.png" width="270" alt="Big Buck Bunny playing on YouTube in Firefox, on the phone">
</p>
<p align="center"><sub>Screenshots taken on the phone. The tour is a slideshow of stills, not a recording. Video: Big Buck Bunny, Blender Foundation (CC BY).</sub></p>

There was no installer or image for this phone, and Omarchy's own packages exist only for 64-bit computers. This repo
has the scripts, settings and patches that put one together, plus an emulator setup to try it without a phone.

> **Unofficial, experimental, and it erases the phone.** Not affiliated with Omarchy, 37signals, OnePlus or any project
> below. There are no ready-made images here, [on purpose](#why-there-are-no-ready-made-images).

## What it is made of

| Part | From |
| --- | --- |
| Kernel | Linux 6.16.12 from [msm8974-mainline](https://github.com/msm8974-mainline/linux), as packaged by postmarketOS (now Nura), with [patches](patches/) |
| Second bootloader | [lk2nd](https://github.com/msm8916-mainline/lk2nd) |
| System | [Arch Linux ARM](https://archlinuxarm.org), armv7h |
| Desktop | [Hyprland](https://github.com/hyprwm/Hyprland) and [Quickshell](https://quickshell.org) |
| Look, themes, shell | Omarchy 4.0.4 |
| Touch interface | [moarchy](https://github.com/SimonSchubert/moarchy) by Simon Schubert, made for the Pixel 3a |

## What works

Tested on one OnePlus One (64 GB), on 2026-12-27, mostly for minutes at a time rather than days.

| | |
| --- | --- |
| Screen, touch, on-screen keyboard | Works |
| Touch keys below the screen | Left shows open apps, middle goes home, right goes back. Back goes back a page in a browser, which is untested, and otherwise hides the keyboard, then closes the app |
| Apps | Each opens on its own full screen |
| 3D graphics | Works (OpenGL ES 3.0). Rounded corners must stay off, [see below](docs/findings.md#rounded-corners-lock-up-the-graphics-chip) |
| Wi-Fi | Works |
| Starting by itself | Works after a restart, in about 50 seconds. A start from fully off and unplugged is not confirmed yet |
| Speaker | Works in apps, without crackling |
| Headphones | Work, clean on both sides. Plugging them in isn't noticed, so you switch with the Earphones button |
| Microphone | The phone's own works, and so does the one on Apple earbuds. The earbud mic was a bit quiet and has been turned up since |
| YouTube | Plays in Firefox, with sound. Full screen turns the picture and touch sideways, and back afterwards |
| Rotate button | Turns picture and touch in the emulator. Untested on the phone |
| Pull-down panel | Has extra buttons for USB access, SSH, earphones and screen-off time |
| SSH | Works over Wi-Fi with a key, while the phone is awake. [Off until you turn it on](docs/flashing.md#ssh-over-wi-fi) |
| Updates | Update System only brings Arch Linux ARM packages. The kernel, Omarchy and moarchy stay as built, and there is no automatic way back |
| Other apps | Nearly all open. GNOME Web, and the Discord and X apps that use it, mostly fail: its 32-bit engine is broken |
| Processor speed | About 2.3 GHz, with an [unmerged kernel change](docs/building.md#the-kernels) that also controls voltage |
| Sleep | About 15 seconds after the screen goes dark, on battery. The Power button wakes it. One 23-minute test suggests roughly 20 hours on a full battery. Asleep, it's off Wi-Fi and reminders don't ring |
| Screen-off time | You choose, from 15 seconds to never |
| PIN lock | Works. Read [what it does and doesn't protect](#security) |
| Bluetooth | Finds devices. Pairing is untested |
| Scrolling | About 55 frames per second in simulated swipes |
| Calls, SMS, camera, GPS | Not set up. The phone apps are hidden |

<p align="center">
  <img src="docs/screenshots/phone-lock.png" width="200" alt="Lock screen with a number pad">
  <img src="docs/screenshots/phone-set-pin.png" width="200" alt="Choosing a PIN">
  <img src="docs/screenshots/phone-screen-off.png" width="200" alt="Choosing when the screen goes dark">
</p>
<p align="center"><sub>The lock screen, and the Set PIN and Screen Off Time apps, on the phone.</sub></p>

## Try it in the emulator

No phone needed, and nothing here touches one. This was built on a Mac with Apple's
[`container`](https://github.com/apple/container) tool; Docker or Podman should be close but are untested.

```bash
scripts/fetch-sources.sh
```
```bash
container build -t omarchy-phone-builder -f scripts/Containerfile scripts
```

Then build the images and start the emulator, as described in [docs/building.md](docs/building.md). The emulator boots a copy
of the real image with a generic ARM kernel, and limits graphics to OpenGL ES 3.0, which is what the phone's chip offers.
A script taps, swipes, switches themes and saves screenshots:

<p align="center">
  <img src="docs/screenshots/emulator-home.png" width="19%" alt="Home screen">
  <img src="docs/screenshots/emulator-control-center.png" width="19%" alt="Control center">
  <img src="docs/screenshots/emulator-themes.png" width="19%" alt="Theme picker">
  <img src="docs/screenshots/emulator-menu.png" width="19%" alt="Omarchy menu">
  <img src="docs/screenshots/emulator-open-apps.png" width="19%" alt="Open apps, as the left touch key shows them">
</p>
<p align="center"><sub>Emulator screenshots.</sub></p>

## Put it on a phone

Read [docs/flashing.md](docs/flashing.md) first. It needs an unlocked bootloader, an older `fastboot`, and a phone with nothing
on it that you want to keep.

## What we learned

[docs/findings.md](docs/findings.md) has the problems and their fixes, among them three graphics driver bugs, a bootloader
that rejects ordinary images, and a wallpaper that never appeared because the phone was too slow for its animation.

## In this repo

| | |
| --- | --- |
| [`scripts/`](scripts/) | Build the images and kernel, run the emulator, talk to the phone over USB |
| [`tools/`](tools/) | Load, heat, speed and touch tests for the phone |
| [`patches/`](patches/) | Kernel changes |
| [`overlay-omarchy/`](overlay-omarchy/) | Files added to the Omarchy image |
| [`overlay/`](overlay/) | Files for the small hardware test image |

## Why there are no ready-made images

The images contain OnePlus and Qualcomm firmware marked as proprietary, and several gigabytes of packages under many
licenses. The scripts download each part from its own project instead. See [THIRD_PARTY.md](THIRD_PARTY.md).

## Security

**Until you set a PIN**, the phone logs in by itself, its user can run anything as root without a password, and the USB cable gives a
logged-in command line. Anyone holding the phone or its cable has full control.

**Setting a PIN** in the Set PIN app turns on the lock screen, makes admin commands ask for the PIN, and closes the command line over
USB. That stops someone who picks up the phone. It does not stop someone with a computer and some skill: the storage isn't encrypted and
the bootloader is open. The same open door is [how you get back in](docs/flashing.md#forgotten-pin) after forgetting the PIN.

**The USB and SSH buttons** in the pull-down panel don't ask for the PIN, so anyone holding the unlocked phone, and any program running
on it, can use them. While USB access is open, the cable gives a command line without the PIN, even with the screen locked. It stays
open after a restart, until you close it or set a new PIN.

SSH is off in a new image. [When you turn it on](docs/flashing.md#ssh-over-wi-fi), it only accepts a key, never a password or the PIN.

Don't keep anything on the phone that you couldn't bear to lose or have read.

## License

The scripts and settings are [MIT](LICENSE). The kernel patches are GPL-2.0-only.
