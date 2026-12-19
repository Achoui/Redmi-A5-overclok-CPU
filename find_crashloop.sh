#!/system/bin/sh
echo "== crash buffer =="
logcat -d -b crash 2>/dev/null | tail -40
echo "== logcat: died/restart/FATAL =="
logcat -d 2>/dev/null | grep -i -E 'FATAL EXCEPTION|service.*died|died|restarting|crash|Watchdog|ANR in|hal.*death|hwservicemanager' | tail -60
echo "== servicios init no running =="
for p in $(getprop | grep -o 'init\.svc\.[a-zA-Z0-9_.-]*' | sort -u); do
  v=$(getprop $p)
  case "$v" in running|stopped) ;; *) echo "$p=$v";; esac
done | head -40
echo "== procesos con PPID 1 y mucho CPU (top) =="
top -b -n 1 -o PID,PPID,%CPU,ARGS 2>/dev/null | head -20
echo "== dmesg tail =="
dmesg | tail -20