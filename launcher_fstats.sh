#!/system/bin/sh
P=$(pidof com.google.android.apps.nexuslauncher | awk '{print $1}')
if [ -n "$P" ]; then
  for t in /proc/$P/task/*; do taskset -p ff "${t##*/}" >/dev/null 2>&1; done
  renice -n 0 -p $P >/dev/null 2>&1
fi
echo "afinidad main: $(taskset -p $P 2>/dev/null)"
echo "== prefs del launcher =="
ls -la /data/data/com.google.android.apps.nexuslauncher/shared_prefs/ 2>/dev/null | head -20
echo "== settings launcher =="
settings list secure 2>/dev/null | grep -i -E 'launcher|icon|themed' | head
settings list global 2>/dev/null | grep -i -E 'launcher|themed|icon' | head
echo "== scroll y captura framestats =="
dumpsys gfxinfo com.google.android.apps.nexuslauncher reset >/dev/null 2>&1
input keyevent KEYCODE_HOME; sleep 0.5
input swipe 360 1400 360 300 200; sleep 0.5
i=0; while [ $i -lt 6 ]; do input swipe 360 1300 360 600 160; sleep 0.2; i=$((i+1)); done
sleep 0.5
dumpsys gfxinfo com.google.android.apps.nexuslauncher framestats > /data/local/tmp/fs.txt 2>/dev/null
dumpsys gfxinfo com.google.android.apps.nexuslauncher 2>/dev/null | grep -A8 -i 'Janky frames' | head -10
grep -c '^[0-9]' /data/local/tmp/fs.txt
head -5 /data/local/tmp/fs.txt