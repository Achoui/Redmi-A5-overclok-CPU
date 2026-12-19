#!/system/bin/sh
for m in /data/adb/modules/*; do
  [ -d "$m" ] || continue
  echo "############ $m"
  for f in module.prop service.sh post-fs-data.sh system.prop customize.sh uninstall.sh; do
    [ -f "$m/$f" ] && { echo "----- $f"; cat "$m/$f"; }
  done
  echo "----- otros ficheros"
  find "$m" -maxdepth 2 -type f ! -name module.prop ! -name service.sh ! -name post-fs-data.sh ! -name system.prop ! -name customize.sh ! -name uninstall.sh -printf '%P\n' 2>/dev/null | head -20
done