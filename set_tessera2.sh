#!/system/bin/sh
echo "== uptime =="
cat /proc/uptime
echo "== OC service =="
ls -l /data/adb/service.d/ 2>/dev/null
ps -A 2>/dev/null | grep -i -E 'sml-oc|99-sml' | head
echo "== freq p0/p6 =="
for p in 0 6; do d=/sys/devices/system/cpu/cpufreq/policy$p; echo "p$p min=$(cat $d/scaling_min_freq) max=$(cat $d/scaling_max_freq) hwmax=$(cat $d/cpuinfo_max_freq) cur=$(cat $d/scaling_cur_freq) gov=$(cat $d/scaling_governor)"; done
echo "== thermal =="
cat /sys/class/thermal/thermal_zone*/type 2>/dev/null | head -20
dumpsys thermalservice 2>/dev/null | grep -i -E 'status|mStatus|Temperature' | head -10
echo "== set Tessera home =="
cmd package set-home-activity com.tessera.launcher/com.tessera.launcher.MainActivity 2>&1
sleep 1
input keyevent KEYCODE_HOME
sleep 4
echo "focus=$(dumpsys window 2>/dev/null | grep -m1 mCurrentFocus)"
echo "pid=$(pidof com.tessera.launcher)"
echo "== crash? =="
logcat -d -t 150 2>/dev/null | grep -i -E 'tessera|FATAL EXCEPTION|AndroidRuntime' | tail -15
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