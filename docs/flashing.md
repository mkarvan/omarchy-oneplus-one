# Putting it on a OnePlus One

**This erases the phone.** You need the 2014 OnePlus One (codename `bacon`) with an unlocked bootloader. These steps were done on
one phone, a 64 GB model, with an earlier build. The current files have been built and emulated, but not yet installed from
scratch. Nobody can promise that yours will behave the same.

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
fb boot out/kernel/boot.img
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
fb flash boot out/kernel/boot.img
```
```bash
fb reboot
```

## Going back

From the original Fastboot Mode (Volume Up and Power), `fb flash boot android-boot.img` restores the startup software. Android itself
is a separate matter: step 1 erased its data, so expect to set it up from new.

## Forgotten PIN

Go to Fastboot Mode, start lk2nd as in step 3, and put the rescue kernel in place:

```bash
fb flash boot out/kernel/boot-rescue.img
```
```bash
fb reboot
```

It gives a root command line over USB, with the phone's system under `/root`. If `/boot/good-boot.img` exists on the phone, it also puts that
kernel back for the next start. Otherwise, flash `out/kernel/boot.img` again afterwards. On that command line:

```bash
chroot /root /usr/bin/usermod -p '!' phone
rm -f /root/etc/omarchy-phone/pin-set /root/etc/omarchy-phone/usb-closed
echo 'phone ALL=(ALL) NOPASSWD: ALL' > /root/etc/sudoers.d/phone
chroot /root /usr/bin/systemctl enable serial-getty@ttyGS0
sync; reboot -f
```

## Talking to the phone

With the cable in and no PIN set, the phone shows up as a serial port, and `scripts/phone-run.py 'command'` runs a command on it.
`scripts/phone-put.sh` and `scripts/phone-send.py` copy small and large files. These look for a port with a Mac's naming.

Setting a PIN closes this. The USB button in the pull-down panel, or `sudo omarchy-phone-usb on`, opens it again. While it is open, the
cable gives a command line without asking for the PIN.

If the phone freezes, hold Power for 10 to 15 seconds.

## SSH over Wi-Fi

The server is installed but off, and accepts only a key. No password or PIN works, and root can't sign in.

On your computer, make a key and show its public half:

```bash
ssh-keygen -t ed25519 -f ~/.ssh/omarchy_phone
```
```bash
cat ~/.ssh/omarchy_phone.pub
```

On the phone, do this over USB before you set a PIN, or in its own terminal. Put the line from above in place of `PUBLIC_KEY`:

```bash
mkdir -p ~/.ssh && chmod 700 ~/.ssh && echo 'PUBLIC_KEY' >> ~/.ssh/authorized_keys && chmod 600 ~/.ssh/authorized_keys
```
Then tap **SSH** in the pull-down panel, or run:

```bash
sudo omarchy-phone-ssh on
```

`ip -4 addr show wlan0` on the phone shows its address. Then, while the phone is awake and on the same Wi-Fi:

```bash
ssh -i ~/.ssh/omarchy_phone phone@ADDRESS
```

SSH keeps working after you set a PIN. The same button, or `sudo omarchy-phone-ssh off`, turns it off
and ends open connections.
