#!/system/bin/sh
echo "== capas SurfaceFlinger (levimc) =="
dumpsys SurfaceFlinger --list 2>/dev/null | grep -i -E 'levimc|minecraft|SurfaceView' | head -10
echo "== shared_prefs del launcher =="
ls -la /data/data/org.levimc.launcher/shared_prefs/ 2>/dev/null
for f in /data/data/org.levimc.launcher/shared_prefs/*.xml; do
  echo "--- $f"
  cat "$f" 2>/dev/null | tr '>' '>\n' | grep -i -E 'render|gl|zink|virgl|angle|renderer|ram|heap|distance|fps|vsync|optifine|java|jvm' | head -40
done
echo "== logcat renderer =="
logcat -d -t 600 2>/dev/null | grep -i -E 'levimc|minecraft|GL4ES|virgl|zink|llvmpipe|mesa|OpenGL|EGL|shader|ANGLE' | tail -40
echo "== gpu util =="
cat /sys/kernel/debug/mali0/dvfs_utilization 2>/dev/null
G=/sys/devices/platform/soc/soc:mm/23100000.gpu/devfreq/23100000.gpu
for f in cur_freq min_freq max_freq governor; do echo "$f=$(cat $G/$f 2>/dev/null)"; done
echo "== mem del juego =="
dumpsys meminfo org.levimc.launcher 2>/dev/null | head -20
echo "== hilos del juego y su CPU =="
P=$(pidof org.levimc.launcher)
echo "pid=$P"
for t in /proc/$P/task/*; do
  tid=${t##*/}
  n=$(cat $t/comm 2>/dev/null)
  st=$(cat $t/stat 2>/dev/null | sed 's/^[0-9]* (.*) //')
  set -- $st
  echo "$tid $(( $12 + $13 )) $n"
done | sort -k2 -rn | head -12