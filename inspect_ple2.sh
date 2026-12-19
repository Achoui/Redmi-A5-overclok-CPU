#!/system/bin/sh
P=com.drdisagree.pixellauncherenhanced
echo "== data dir =="
ls -la /data/data/$P/ 2>/dev/null
echo "== databases =="
ls -la /data/data/$P/databases/ 2>/dev/null
echo "== files =="
find /data/data/$P -maxdepth 3 -type f -printf '%P %s\n' 2>/dev/null | head -30
echo "== activities =="
dumpsys package $P 2>/dev/null | grep -A3 -E 'Activity|activity' | grep -E 'com.drdisagree' | head -20
echo "== foreground =="
dumpsys window 2>/dev/null | grep -m1 mCurrentFocus
echo "== logcat su/PLE =="
logcat -d -t 300 2>/dev/null | grep -i -E 'drdisagree|su: |magisk|denied' | tail -20
echo "== prefs launcher ahora =="
cat /data/data/com.google.android.apps.nexuslauncher/shared_prefs/com.android.launcher3.prefs.xml 2>/dev/null
echo "== overlays del launcher =="
cmd overlay list 2>/dev/null | grep -i -E 'nexuslauncher|launcher|pixel' | head -20