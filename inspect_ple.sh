#!/system/bin/sh
P=com.drdisagree.pixellauncherenhanced
echo "== package =="
dumpsys package $P 2>/dev/null | grep -E 'versionName|versionCode|firstInstallTime|lastUpdateTime|codePath|flags=|targetSdk|minSdk' | head -10
echo "== path =="
pm path $P
echo "== permisos =="
dumpsys package $P 2>/dev/null | grep -A20 'requested permissions' | head -25
echo "== shared_prefs =="
ls -la /data/data/$P/shared_prefs/ 2>/dev/null
for f in /data/data/$P/shared_prefs/*.xml; do echo "-- $f"; cat "$f" 2>/dev/null; done
echo "== xposed/lsposed =="
pm list packages 2>/dev/null | grep -i -E 'lsposed|xposed|riru|shizuku|zyster'
ls /data/adb/modules 2>/dev/null | grep -i -E 'lsposed|ple|pixel'
echo "== logcat PLE =="
logcat -d -t 400 2>/dev/null | grep -i -E 'pixellauncherenhanced|LSPosed|Xposed|PLE' | tail -20
echo "== procesos =="
ps -A -o PID,ARGS 2>/dev/null | grep -i -E 'pixellauncher|drdisagree' | grep -v grep