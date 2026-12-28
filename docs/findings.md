# What we learned

Notes from getting this to run, on 2026-12-27. One phone, so treat them as reports, not laws.

## Rounded corners lock up the graphics chip

With Hyprland's rounded corners on, the Adreno 330 froze ("hangcheck detected gpu lockup") and Hyprland quit within about 20 seconds.
With `rounding = 0`, and animations still on, it ran for as long as we tested. None of Mesa's debug options helped, and Sway was never affected.
Themes, a menu switch and window rules can all turn rounding back on, so
[`omarchy-layer.sh`](../scripts/omarchy-layer.sh) turns it off in each place and stops the build if any is left.

## Graphics memory runs out

On this kernel, graphics memory is a fixed block set at startup. The home screen alone used 168 of 192 MB, and the shell crashed after
about 90 seconds. `cma=704M msm.vram=640m` on the kernel command line fixed that. Busy use took 256 to 277 MB.

## The driver crashes when memory is low

When memory runs short, the kernel asks the graphics driver to give some back. With a fixed block, those buffers have no
ordinary memory behind them, and the driver follows an empty pointer. The screen freezes.
[Our patch](../patches/msm-no-shrinker-with-vram-carveout.patch) skips that request, since there is nothing to give back.

## A division by zero for most frames

The driver divides by a time that this older chip never reports, and cuts it to 32 bits first, which can leave zero.
[A one-line patch](../patches/msm-gpu-retire-div.patch) uses the full number. The warnings stopped.

## The bootloader rejects ordinary images

The original bootloader stops at "Unknown chunk type" on Android sparse images that contain fill blocks.
[`simg-nofill.py`](../scripts/simg-nofill.py) rewrites them as plain data.

## The wallpaper never appeared

Omarchy fades wallpapers in from a temporary file, then deletes it. On a slow phone the file was gone before it was
read. The image switches wallpapers instantly, and reads them at screen height instead of 4K to 6K.

## The browser

- WebKit's 32-bit build here lacks basics such as `fetch` and timers, so most modern sites stay blank. Firefox has its own engine and works.
- GNOME Web took about 40 seconds to show its first page, because it prepared its cookie-banner blocker again at each start. With only that off, it takes about 10.
- GTK apps drew with the processor. `GSK_RENDERER=gl` moves that to the graphics chip and cut GNOME Web's load to about a quarter.

## Sound

The phone's sound chip (WCD9320) had no driver in this kernel, but the Fairphone 2 has the same chip, and
[Marc Lainez's port](https://github.com/mlainez/linux-msm8x74) has one, built on work by Craig Tatlor. [Our patch](../patches/sound/0100-oneplus-bacon-sound.patch)
adds the OnePlus One's wiring and its separate speaker amplifier.

- 24-bit playback runs without an error and is silent. Only 16-bit is audible, so the image forces that.
- The sound bus driver has to load before the audio processor starts, or it never starts at all.
- One register reads zero even when everything is healthy. It cost hours.
- The speaker clicked when sound started, because the chip was reset with the amplifier already on. The driver now keeps it off until the reset is done.
- It also crackled at the start, because the sound buffer ran dry. A larger reserve (`api.alsa.headroom`) fixed that.
- The headphone jack's power was only on while the USB cable was in, until the driver asked for it itself.
- An Apple headset microphone gives only hiss until it gets a short kick of extra power. The driver does that at the start of each recording, so
  the first half second is silent.

## A kernel setting that broke Bluetooth

Heat control switched on a scheduler option that changes an internal structure. Seventeen ready-made modules then refused to load, among
them Bluetooth keyboards and file transfer, with nothing on screen to show it. The build turns that option off, and lists any module that
doesn't match the kernel. Eight are left, all display drivers for hardware this phone doesn't have or need.

## Waking up without a picture path

After sleep, the display driver still pointed at hardware it had already released.
[A patch from the Xperia Z1 Compact port](../patches/msm-mdp5-drop-stale-hwpipe-on-plane-enable.patch) clears that.

## Touch doesn't turn with the picture

Hyprland can turn the screen, but the touch panel stays as it was. `input.touchdevice.transform` has to be set as well, for full-screen
video and for moarchy's Rotate button.

Hyprland can also fail to answer `hyprctl` for a moment while a big app like Firefox opens. The script that turns videos crashed on that
in the emulator, so it now asks again.

## The touch keys looked like touches at the bottom edge

The three keys below the screen are part of the touch panel, and the kernel moves touches there up to the picture's last row. So a long
press on a key counted as a long press on the bottom edge, which opened moarchy's AI agent page.
[`omarchy-phone-keys`](../overlay-omarchy/usr/local/bin/omarchy-phone-keys) treats a touch that starts and ends in that last row as a key.

## Processor speed

The standard kernel leaves the processor near 960 MHz of about 2,266. With the
[full kernel](building.md#the-kernels), single tasks finish in about half to two
thirds of the time. With all four cores busy it gains little, because it slows down at around 75 °C. Four minutes of full load gave
no wrong results. Scrolling did not get smoother.

## Smaller things

- neovim can't be installed on armv7h (it needs a library that is gone), so the image has vim.
- `reboot bootloader` is ignored. Fastboot Mode needs the buttons.
- Omarchy's small moarchy apps run inside the shell itself, so killing the process behind such a window takes the whole interface down.
