#!/system/bin/sh
echo "== by-name system/product/super =="
ls /dev/block/by-name/ 2>/dev/null | grep -i -E 'system|product|super|vendor'
echo "== mapper =="
ls -l /dev/block/mapper/ 2>/dev/null | head -30
echo "== mounts =="
mount | grep -i -E ' /system| /product| /vendor| /system_ext' 
echo "== lpdump/dmctl =="
which lpdump dmctl 2>/dev/null
echo "== slots =="
getprop ro.boot.slot_suffix; getprop ro.boot.slot
echo "== APKs launcher en el sistema actual =="
find /system /product /system_ext /vendor -iname '*Launcher*.apk' -o -iname '*miui*home*.apk' 2>/dev/null | head -20
echo "== super info =="
ls -l /dev/block/by-name/super 2>/dev/null
lpdump /dev/block/by-name/super 2>/dev/null | head -40