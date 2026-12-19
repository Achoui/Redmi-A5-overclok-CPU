#!/system/bin/sh
echo "== XML de evolution-speed =="
cat /data/adb/modules/evolution-speed/system/etc/permissions/android.hardware.fingerprint.xml 2>/dev/null
echo "== XML del sistema =="
cat /system/etc/permissions/android.hardware.fingerprint.xml 2>/dev/null | head -20
echo "== contar bucle en 2 s (antes) =="
logcat -d -t 200 2>/dev/null | grep -c 'Could not find.*fingerprint'
echo "== parar servicios de huella =="
setprop ctl.stop vendor.fingerprint-default 2>/dev/null
setprop ctl.stop vendor.silead.hardware.fingerprintext-service 2>/dev/null
setprop ctl.stop vendor.fingerprintmmi-default 2>/dev/null
sleep 3
echo "== contar bucle en 2 s (despues) =="
logcat -d -t 100 2>/dev/null | grep -c 'Could not find.*fingerprint'
echo "== procesos huella =="
ps -A -o PID,ARGS 2>/dev/null | grep -i -E 'fingerprint' | grep -v grep
echo "== top =="
top -b -n 1 2>/dev/null | head -10
cat /proc/loadavg