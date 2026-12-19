#!/system/bin/sh
echo "== build =="
getprop ro.build.type; getprop dalvik.vm.dex2oat-filter; getprop dalvik.vm.image-dex2oat-filter
echo "== estado de compilacion del launcher =="
dumpsys package com.google.android.apps.nexuslauncher 2>/dev/null | grep -i -E 'codePath|compiler|compile|status|flags' | head -20
echo "== estado systemui =="
dumpsys package com.android.systemui 2>/dev/null | grep -i -E 'codePath|compiler|compile|status|flags' | head -10
echo "== dexopt en curso =="
ps -A -o PID,ARGS 2>/dev/null | grep -i -E 'dex2oat|dexopt' | grep -v grep
echo "== memoria launcher =="
dumpsys meminfo com.google.android.apps.nexuslauncher 2>/dev/null | head -12
echo "== hilos launcher en CPU =="
P=$(pidof com.google.android.apps.nexuslauncher | awk '{print $1}')
echo "pid=$P"
for t in /proc/$P/task/*; do tid=${t##*/}; c=$(cat $t/comm 2>/dev/null); echo "$tid $c"; done | head -20