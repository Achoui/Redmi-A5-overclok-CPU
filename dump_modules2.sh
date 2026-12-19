#!/system/bin/sh
for m in ui-max hwui-gl evolution-speed mc-power yt-morphe; do
  d=/data/adb/modules/$m
  [ -d "$d" ] || continue
  echo "############ $m"
  for f in module.prop service.sh post-fs-data.sh system.prop; do
    [ -f "$d/$f" ] && { echo "----- $f"; cat "$d/$f"; echo; }
  done
done