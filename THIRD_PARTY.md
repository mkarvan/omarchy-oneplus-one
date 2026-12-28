# Other people's work

This repo holds scripts, settings and patches. Everything else is downloaded from its own project when you build.

## In this repo

| What | Author | License |
| --- | --- | --- |
| `patches/cpu-speed/msm8974-linux-pr33.patch` | Akash P and Marc Lainez, as downloaded on 2026-12-27 from [msm8974-mainline/linux pull request 33](https://github.com/msm8974-mainline/linux/pull/33) | GPL-2.0-only |
| `patches/sound/00*.patch` | Marc Lainez and Craig Tatlor, from the Fairphone 2 port in [mlainez/linux-msm8x74](https://github.com/mlainez/linux-msm8x74). The driver includes code by The Linux Foundation | GPL-2.0-only. The binding file in 0005 is also offered under BSD-2-Clause |
| `patches/sound/0100-oneplus-bacon-sound.patch` | This project, on top of the series above. Register values, the headphone power sequence and the microphone wiring follow OnePlus's own kernel source, © The Linux Foundation, and some lines are identical to it | GPL-2.0-only |
| `patches/msm-mdp5-drop-stale-hwpipe-on-plane-enable.patch` | MahanHD, from [postmarketos-amami](https://github.com/MahanHD/postmarketos-amami) (patch 0011) | A change to Linux, so GPL-2.0-only. That repo has no license file of its own |
| `patches/msm-gpu-*.patch`, `patches/msm-no-shrinker-*.patch` | This project, changes to Linux | GPL-2.0-only |
| Text matched and replaced by `scripts/omarchy-layer.sh` and `omarchy-phone-rotate-fix` | Omarchy (David Heinemeier Hansson) and moarchy (Simon Schubert) | MIT |
| Interface, icons and wallpapers visible in the screenshots | Omarchy, moarchy and their sources; app and site logos belong to their owners | |
| Video stills in `docs/screenshots/phone-youtube-*.png` | Big Buck Bunny, (c) Blender Foundation, [peach.blender.org](https://peach.blender.org) | CC BY 3.0 |

## Downloaded when you build

| What | License |
| --- | --- |
| Linux (msm8974-mainline, and Arch Linux ARM's generic kernel for the emulator) | GPL-2.0-only |
| lk2nd | MIT, BSD-3-Clause and GPL-2.0-only |
| OnePlus One modem, Wi-Fi and audio firmware (`firmware-oneplus-bacon-*`) | **Proprietary** |
| Adreno 330 firmware | Qualcomm's terms, in linux-firmware |
| Omarchy, moarchy, omarchy-widgets | MIT |
| Arch Linux ARM packages | Each package's own |

If you share an image you built, you are the one distributing all of this. The GPL parts then need their source code
offered along with them, and the proprietary firmware may not be yours to share.

"Omarchy" is a trademark of its owner, used here only to say what runs on the phone.
