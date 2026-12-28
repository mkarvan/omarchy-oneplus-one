#!/bin/bash
# On the phone: restart the session with different graphics settings and count GPU lockups.
export XDG_RUNTIME_DIR=/run/user/1000 DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/1000/bus
O=~/logs/trials.txt; C=~/.config/hypr/hyprland.lua; cp -n $C $C.orig
locks() { sudo dmesg | grep -c 'detected gpu lockup'; }
trial() { # name | wm | FD_MESA_DEBUG | sed script for hyprland.lua
  sed "$4" $C.orig > $C; printf 'export FD_MESA_DEBUG=%s\n' "$3" > ~/.wm-env
  if [ $2 = sway ]; then touch ~/.use-sway; W=sway; else rm -f ~/.use-sway; W=Hyprland; fi
  a=$(locks); pkill -x sway; pkill -x Hyprland; sleep 9; t=$(date +%s); up=0
  for i in $(seq 25); do pgrep -x $W >/dev/null && { up=1; break; }; sleep 1; done
  p=$(pgrep -x $W | head -1); sleep 5
  export WAYLAND_DISPLAY=$(ls $XDG_RUNTIME_DIR | grep -E '^wayland-[0-9]+$' | head -1)
  timeout 40 glmark2-es2-wayland -s 320x320 -b build:duration=5 -b texture:duration=5 -b shading:duration=5 > /tmp/gm 2>&1 &
  for i in 1 2 3 4 5 6; do timeout 5 foot sh -c 'seq 200; sleep 3' >/dev/null 2>&1 & sleep 6; done; wait
  q=$(pgrep -x $W | head -1); [ "$p" = "$q" ] && [ -n "$p" ] && s=SURVIVED || s=DIED
  echo "$1: $s up=$up lockups=$(( $(locks) - a )) $(grep -o 'Score.*' /tmp/gm | tr -s ' ') $(grep -oE 'FPS: [0-9]+' /tmp/gm | tr '\n' ' ')" >> $O
}
echo "== $(date -Is)" >> $O
P='s/rounding = 8/rounding = 0/; s/animations = { enabled = true }/animations = { enabled = false }/'
trial sway-default sway '' ''
trial hypr-default hypr '' ''
trial hypr-plain hypr '' "$P"
trial hypr-nobin hypr nobin ''
trial hypr-inorder hypr inorder ''
trial hypr-notile hypr notile ''
trial hypr-noblit hypr noblit ''
trial hypr-flush hypr flush ''
trial hypr-dirty hypr dclear,ddraw ''
trial hypr-sysmem hypr sysmem ''
trial hypr-nofp16 hypr nofp16 ''
echo ALL-DONE >> $O
