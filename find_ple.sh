#!/system/bin/sh
echo "== paquetes con ple/enhanc/pixel =="
pm list packages 2>/dev/null | grep -i -E 'ple|enhanc|pixel|launcher' 
echo "== apps de terceros =="
pm list packages -3 2>/dev/null
echo "== instaladas recientemente (/data/app) =="
ls -lt /data/app 2>/dev/null | head -10
echo "== modulos magisk =="
for m in /data/adb/modules/*; do [ -d "$m" ] && echo "$(basename $m)"; done
echo "== servicios/instaladores recientes =="
logcat -d -b events 2>/dev/null | grep -i -E 'install|package_added' | tail -20
echo "== apps con permisos de root/recientes =="
ls -lt /data/data 2>/dev/null | head -10