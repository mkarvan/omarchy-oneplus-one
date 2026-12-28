#!/bin/bash
# Sourced by build-rootfs.sh when OMARCHY=1, with $R still mounted for chroot.
# Builds moarchy's two packages (Omarchy 4.0.4's shell and themes, plus the
# touch interface) as an unprivileged user, and installs them into $R.
MOARCHY_REF=b955c55c8434b7a568fcd7683a7b546f82a19fae
[ "$(git -c safe.directory='*' -C $W/cache/src/moarchy rev-parse HEAD)" = $MOARCHY_REF ] || { echo "moarchy is not at the pinned commit"; exit 1; }
useradd -m builder; mkdir -p /b $C/makepkg-src; cp -r $W/cache/src/moarchy /b/moarchy; chown -R builder /b; chmod 777 $C/makepkg-src
for p in omarchy-config moarchy; do
  (cd /b/moarchy/pkgbuilds/$p && runuser -u builder -- env SRCDEST=$C/makepkg-src PKGDEST=/b CARCH=armv7h PKGEXT=.pkg.tar.zst makepkg --nodeps --noconfirm)
done
ls -la /b/*.pkg.tar.zst
pacman -r $R --config /tmp/pacman.conf --gpgdir /etc/pacman.d/gnupg --cachedir $C/pkg --noconfirm -U /b/omarchy-config-*.zst /b/moarchy-[0-9]*.zst
rm -f $R/usr/lib/systemd/system/multi-user.target.wants/moarchy-firstboot.service
# Last word on effects: themes (solitude) and toggles can switch rounding back
# on, and rounded corners lock up the Adreno 330.
cat >> $R/usr/share/moarchy/config/hypr/hyprland.lua <<'L'

-- OnePlus One: must stay last. Rounded corners lock up this GPU.
hl.config({ decoration = { rounding = 0, blur = { enabled = false }, shadow = { enabled = false } } })
L
# Window rules beat the global setting, so zero those as well (popped windows).
find $R/usr/share/omarchy/default/hypr $R/usr/share/omarchy/themes $R/usr/share/moarchy/config/hypr -name '*.lua' -exec sed -i -E 's/\brounding = [1-9][0-9]*/rounding = 0/' {} +
if grep -rnE '\brounding = [1-9]' $R/usr/share/omarchy/default/hypr $R/usr/share/omarchy/themes $R/usr/share/moarchy/config/hypr; then echo "rounding still on"; exit 1; fi
# Wallpaper: switch without the masked animation. It loads a temporary file that
# omarchy-theme-set deletes, so on a slow device the wallpaper never appears.
# Also decode at screen height instead of the full 4K-6K picture.
python3 - $R/usr/share/omarchy/shell/plugins/background/Background.qml <<'P'
import sys
p=sys.argv[1]; s=open(p).read()
def sub(a,b):
    global s
    assert s.count(a)==1,(s.count(a),a); s=s.replace(a,b)
sub('    if (instant || !displayedBackground) {','    if (true) { // OnePlus One: always switch instantly')
sub('      displayedBackground = path\n','      displayedBackground = finalPath\n')
sub('        source: root.imageUrl(root.displayedBackground)\n','        source: root.imageUrl(root.displayedBackground)\n        sourceSize.height: 1920\n')
open(p,'w').write(s)
P
# Square corners in the interface too, as Omarchy itself looks.
sed -i 's/^corners = "large"/corners = "square"/' $R/usr/share/moarchy/ui.toml
grep -q '^corners = "square"' $R/usr/share/moarchy/ui.toml
# The touch keys below the screen sit where a long press would open the AI agent page.
sed -i 's/^hold = "agent"/hold = "none"/' $R/usr/share/moarchy/ui.toml
grep -q '^hold = "none"' $R/usr/share/moarchy/ui.toml
install -D -m644 $R/usr/share/moarchy/ui.toml $R/etc/skel/.config/omarchy/ui.toml
# No calls, SMS or SIM on this phone's kernel: hide those apps.
for n in Phone Messages SIM; do
  f=$(grep -lx "Name=$n" $R/usr/share/applications/*.desktop); [ -n "$f" ]
  sed -i '/^\[Desktop Entry\]/a NoDisplay=true' $f
done
ln -sf /usr/share/zoneinfo/${PHONE_TZ:-UTC} $R/etc/localtime
# Updates: this image is a fresh install, so Omarchy's desktop migrations count as done,
# and the kernel is not a pacman package, so never offer a reboot for it.
mkdir -p $R/etc/skel/.local/state/omarchy/migrations
for f in $R/usr/share/omarchy/migrations/*.sh; do : > $R/etc/skel/.local/state/omarchy/migrations/$(basename $f); done
sed -i 's/^kernel_updated=true/kernel_updated=false/' $R/usr/bin/omarchy-update-restart; grep -q '^kernel_updated=false' $R/usr/bin/omarchy-update-restart
# Package signing keys are made on the phone at first start (each phone needs its own).
cat > $R/etc/systemd/system/pacman-keys.service <<'U'
[Unit]
Description=Create the pacman signing keyring
ConditionPathExists=!/etc/pacman.d/gnupg/trustdb.gpg
[Service]
Type=oneshot
ExecStart=/usr/bin/pacman-key --init
ExecStart=/usr/bin/pacman-key --populate archlinuxarm
[Install]
WantedBy=multi-user.target
U
chroot $R systemctl enable pacman-keys.service
# Browser: webkitgtk 2.54.6 for armv7h lacks fetch/location/timers, so Firefox is the default.
# Epiphany's cookie-banner blocker is rebuilt at every start (31 s); allow banners instead.
mkdir -p $R/etc/xdg $R/etc/dconf/db/local.d $R/etc/dconf/profile
printf '[Default Applications]\ntext/html=firefox.desktop\nx-scheme-handler/http=firefox.desktop\nx-scheme-handler/https=firefox.desktop\n' > $R/etc/xdg/mimeapps.list
printf '[org/gnome/epiphany/web]\nenable-cookie-banner=true\n' > $R/etc/dconf/db/local.d/10-oneplus-one
[ -s $R/etc/dconf/profile/user ] || printf 'user-db:user\nsystem-db:local\n' > $R/etc/dconf/profile/user
chroot $R dconf update
