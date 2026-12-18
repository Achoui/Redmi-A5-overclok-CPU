#!/system/bin/sh
echo "== script actual (lineas con schedutil) =="
grep -n schedutil /data/adb/service.d/99-sml-oc-2210.sh
echo "== reiniciar servicio =="
pkill -f 99-sml-oc-2210
sleep 1
: > /data/local/tmp/sml_oc_2210.log
nohup sh /data/adb/service.d/99-sml-oc-2210.sh >/dev/null 2>&1 &
sleep 12
echo "pid=$(pgrep -f 99-sml-oc-2210)"
cat /data/local/tmp/sml_oc_2210.log
echo "== call traces =="
dmesg | grep -n -A12 'Call trace' | tail -40