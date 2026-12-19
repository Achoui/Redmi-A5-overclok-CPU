#!/system/bin/sh
pkill -f find_crashloop 2>/dev/null
pkill -f "grep -i -E FATAL" 2>/dev/null
pkill -f "logcat -d" 2>/dev/null
pkill -f "sh /data/local/tmp/fcl.sh" 2>/dev/null
sleep 8
echo "== top reposo =="
top -b -n 1 2>/dev/null | head -16
echo "== load =="
cat /proc/loadavg
grep -E 'MemAvailable|SwapFree' /proc/meminfo
echo "== foreground =="
dumpsys window 2>/dev/null | grep -m1 mCurrentFocus