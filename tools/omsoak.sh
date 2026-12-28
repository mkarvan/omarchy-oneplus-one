export XDG_RUNTIME_DIR=/run/user/$(id -u) OMARCHY_PATH=/usr/share/omarchy PATH=/usr/lib/moarchy/bin:$PATH
export HYPRLAND_INSTANCE_SIGNATURE=$(ls $XDG_RUNTIME_DIR/hypr | head -1) WAYLAND_DISPLAY=$(ls $XDG_RUNTIME_DIR | grep -m1 -x 'wayland-[0-9]')
S=~/soak; mkdir -p $S; P0=$(pgrep -x Hyprland); Q0=$(pgrep -x quickshell)
echo "start hypr=$P0 qs=$Q0 $(hyprctl getoption decoration:rounding | head -1)" > $S/log
grim $S/home.png; e=$((SECONDS+240)); n=0
while [ $SECONDS -lt $e ]; do
 for p in moarchy.app-drawer moarchy.control-center moarchy.themes moarchy.settings; do
  omarchy-shell shell summon $p >/dev/null 2>&1; sleep 4; [ $n = 0 ] && grim $S/$p.png; omarchy-shell shell hide $p >/dev/null 2>&1; sleep 1; done
 (setsid foot -e btop >/dev/null 2>&1 &); sleep 5; [ $n = 0 ] && grim $S/btop.png; pkill -x foot
 case $((n%3)) in 0) t=gruvbox;; 1) t=solitude;; 2) t=tokyo-night;; esac; omarchy-theme-set $t >/dev/null 2>&1; sleep 4; [ $n = 0 ] && grim $S/gruvbox.png
 n=$((n+1)); echo "round $n hypr=$(pgrep -x Hyprland) qs=$(pgrep -x quickshell) mem=$(free -m | awk '/Mem/{print $3}') temp=$(cat /sys/class/thermal/thermal_zone*/temp 2>/dev/null | sort -n | tail -1)" >> $S/log
done; omarchy-theme-set tokyo-night >/dev/null 2>&1; echo done >> $S/log
