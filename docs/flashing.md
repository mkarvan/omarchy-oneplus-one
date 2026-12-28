# Putting it on a OnePlus One

**This erases the phone.** You need the 2014 OnePlus One (codename `bacon`) with an unlocked bootloader. These steps were done on
one phone, a 64 GB model. Nobody can promise that yours will behave the same.

Use `fastboot` 33.0.3. Version 37.0.3 hangs at "Fetching super" with this phone. `scripts/fetch-sources.sh` downloads the right one on a Mac:

```bash
alias fb="$PWD/cache/platform-tools-old/platform-tools/fastboot"
```

## 1. Load the system

Turn the phone off, then hold Volume Up and Power until "Fastboot Mode" shows.

```bash
fb -S 256M flash userdata out/omarchy/rootfs-op1.simg
```

## 2. Start it from memory

This changes nothing else on the phone. Starting the kernel straight from the original bootloader froze, so lk2nd goes first.

```bash
fb boot out/omarchy/lk2nd.img
```

Wait about 12 seconds.

```bash
fb boot out/omarchy/boot.img
```

Scrolling text comes first, and the home screen can take up to two minutes. Use it like this for a while before step 3. After a
restart, the phone is back to its original startup software, and you repeat step 2.

## 3. Make it start by itself

This replaces Android's startup software. **Save that first**, from a terminal on the phone, and copy the file to your computer:

```bash
sudo dd if=/dev/disk/by-partlabel/boot of=/home/phone/android-boot.img bs=1M
```

Then go to Fastboot Mode again:

```bash
fb boot out/omarchy/lk2nd.img
```

Wait about 12 seconds. lk2nd now answers `fastboot`, and puts itself and our kernel side by side in the boot partition:

```bash
fb flash lk2nd out/omarchy/lk2nd.img
```
```bash
fb flash boot out/omarchy/boot.img
```
```bash
fb reboot
```

## Going back

From the original Fastboot Mode (Volume Up and Power), `fb flash boot android-boot.img` restores the startup software. Android itself
is a separate matter: step 1 erased its data, so expect to set it up from new.

## Talking to the phone

With the cable in, the phone shows up as a serial port, and `scripts/phone-run.py 'command'` runs a command on it.
`scripts/phone-put.sh` and `scripts/phone-send.py` copy small and large files. These look for a port with a Mac's naming.

If the phone freezes, hold Power for 10 to 15 seconds.
