export XDG_RUNTIME_DIR=/run/user/1000 HYPRLAND_INSTANCE_SIGNATURE=$(ls -t /run/user/1000/hypr | head -1) WAYLAND_DISPLAY=wayland-1 OMARCHY_PATH=/usr/share/omarchy
Q=$(pgrep -x quickshell); mkdir -p ~/apps
for f in /usr/share/applications/org.moarchy.*.plugin.desktop; do grep -qE "^(NoDisplay|Hidden)=true" $f && continue
 id=$(grep -h ^Exec $f | awk '{print $NF}'); r=$(omarchy-shell shell summon $id 2>&1 | head -1); sleep 5; grim -s 0.4 ~/apps/$id.png
 echo "$id: $(hyprctl clients -j | jq -r '[.[].title]|join(",")') | $(stat -c %s ~/apps/$id.png) $r"; omarchy-shell shell hide $id >/dev/null 2>&1; sleep 1; done
echo "shell same: $Q $(pgrep -x quickshell)"
ls /usr/share/applications/*.desktop | while read f; do grep -qE "^(NoDisplay|Hidden)=true" $f || basename $f .desktop; done | grep -v moarchy | tr '\n' ' '
cd ~/apps; montage -version >/dev/null 2>&1 && montage moarchy.*.png -tile 8x -geometry +6+6 ~/apps/all.jpg && ls -la ~/apps/all.jpg
