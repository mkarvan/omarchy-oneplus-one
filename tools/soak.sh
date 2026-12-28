export XDG_RUNTIME_DIR=/run/user/1000; export WAYLAND_DISPLAY=$(ls $XDG_RUNTIME_DIR | grep -E '^wayland-[0-9]+$' | head -1)
p=$(pgrep -x Hyprland); s=$(date +%s); n=0
while [ $(( $(date +%s) - s )) -lt 420 ]; do
  glmark2-es2-wayland -s 900x900 -b build:duration=8 -b texture:duration=8 -b shading:duration=8 > /tmp/gm 2>&1 &
  for i in 1 2 3 4 5; do timeout 5 foot sh -c 'seq 300; sleep 3' >/dev/null 2>&1 & sleep 5; done; wait; n=$((n+1))
done
echo "soak rounds=$n before=$p after=$(pgrep -x Hyprland) $(grep -o 'Score.*' /tmp/gm) temp=$(cat /sys/class/thermal/thermal_zone*/temp | sort -n | tail -1)" > ~/logs/soak.txt
