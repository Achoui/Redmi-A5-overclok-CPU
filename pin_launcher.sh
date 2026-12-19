#!/system/bin/sh
P=$(pidof com.google.android.apps.nexuslauncher | awk '{print $1}')
echo "launcher pid=$P"
[ -z "$P" ] && exit 0
# hilo principal
taskset -p c0 $P >/dev/null 2>&1
renice -n -12 -p $P >/dev/null 2>&1
for t in /proc/$P/task/*; do
  tid=${t##*/}
  c=$(cat $t/comm 2>/dev/null)
  case "$c" in
    *RenderThread*|*mali-cmar*|*mali-utility*|*hwuiTask*)
      taskset -p c0 $tid >/dev/null 2>&1
      renice -n -12 -p $tid >/dev/null 2>&1
      echo "pin $tid $c"
      ;;
  esac
done
echo "== afinidad del main =="
taskset -p $P
echo "== test cajon =="
dumpsys gfxinfo com.google.android.apps.nexuslauncher reset >/dev/null 2>&1
input keyevent KEYCODE_HOME
sleep 0.5
input swipe 360 1400 360 300 200
sleep 0.5
i=0
while [ $i -lt 8 ]; do input swipe 360 1300 360 600 160; sleep 0.2; i=$((i+1)); done
input keyevent KEYCODE_HOME
sleep 1
dumpsys gfxinfo com.google.android.apps.nexuslauncher 2>/dev/null | grep -A8 -i 'Janky frames' | head -10
echo "== hilos y core tras pin =="
for t in /proc/$P/task/*; do
  tid=${t##*/}
  c=$(cat $t/comm 2>/dev/null)
  case "$c" in *RenderThread*|*s.nexuslauncher*|*mali-cmar*) echo "$tid $c core=$(awk '{print $39}' $t/stat 2>/dev/null)";; esac
done