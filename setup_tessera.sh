#!/system/bin/sh
echo "== actividades HOME =="
cmd package query-activities -a android.intent.action.MAIN -c android.intent.category.HOME 2>/dev/null | grep -E 'name=|packageName=' | grep -B1 -A1 -i -E 'tessera|amirz' | head -20
echo "== set Tessera home =="
ACT=$(cmd package query-activities -a android.intent.action.MAIN -c android.intent.category.HOME 2>/dev/null | grep -A1 'packageName=com.tessera.launcher' | grep 'name=' | head -1 | sed 's/.*name=//')
echo "act=$ACT"
if [ -n "$ACT" ]; then
  cmd package set-home-activity "com.tessera.launcher/$ACT" 2>&1
  sleep 1
  input keyevent KEYCODE_HOME
  sleep 4
  echo "home=$(cmd package resolve-activity --brief -a android.intent.action.MAIN -c android.intent.category.HOME 2>/dev/null | tail -1)"
  echo "focus=$(dumpsys window 2>/dev/null | grep -m1 mCurrentFocus)"
  echo "pid=$(pidof com.tessera.launcher)"
  echo "== crash? =="
  logcat -d -t 150 2>/dev/null | grep -i -E 'tessera|FATAL EXCEPTION|AndroidRuntime' | tail -15
fi
echo "== test Tessera scroll =="
dumpsys gfxinfo com.tessera.launcher reset >/dev/null 2>&1
input swipe 360 1400 360 400 250
sleep 0.8
i=0; while [ $i -lt 6 ]; do input swipe 360 1300 360 600 180; sleep 0.25; i=$((i+1)); done
input keyevent KEYCODE_HOME; sleep 1
dumpsys gfxinfo com.tessera.launcher 2>/dev/null | grep -A8 -i 'Janky frames' | head -10
echo "== recents =="
input keyevent KEYCODE_APP_SWITCH; sleep 2
echo "focus=$(dumpsys window 2>/dev/null | grep -m1 mCurrentFocus)"
input keyevent KEYCODE_HOME; sleep 1
echo "== estado =="
echo "hwui=$(getprop debug.hwui.renderer) refresh=$(dumpsys display 2>/dev/null | grep -m1 -o 'renderFrameRate [0-9.]*')"
for p in 0 6; do d=/sys/devices/system/cpu/cpufreq/policy$p; echo "p$p max=$(cat $d/scaling_max_freq) cur=$(cat $d/scaling_cur_freq) gov=$(cat $d/scaling_governor)"; done
G=/sys/devices/platform/soc/soc:mm/23100000.gpu/devfreq/23100000.gpu
echo "gpu cur=$(cat $G/cur_freq) max=$(cat $G/max_freq) gov=$(cat $G/governor)"