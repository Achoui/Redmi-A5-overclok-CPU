#!/system/bin/sh
echo "== USB fix =="
grep -n setScreenUnlockedFunctions /data/adb/service.d/usb-mtp.sh
echo "== modulos =="
for m in /data/adb/modules/*; do
  [ -d "$m" ] || continue
  echo "$(basename $m): disabled=$([ -f $m/disable ] && echo SI || echo NO)"
done
echo "== estado =="
for p in 0 6; do d=/sys/devices/system/cpu/cpufreq/policy$p; echo "p$p gov=$(cat $d/scaling_governor) min=$(cat $d/scaling_min_freq) max=$(cat $d/scaling_max_freq) cur=$(cat $d/scaling_cur_freq)"; done
echo "uclamp=$(cat /proc/sys/kernel/sched_util_clamp_min)/$(cat /proc/sys/kernel/sched_util_clamp_max)"
echo "cpusets: fg=$(cat /dev/cpuset/foreground/cpus) top=$(cat /dev/cpuset/top-app/cpus)"
echo "hwui=$(getprop debug.hwui.renderer) blur=$(settings get global disable_window_blur)"
G=/sys/devices/platform/soc/soc:mm/23100000.gpu/devfreq/23100000.gpu
echo "gpu cur=$(cat $G/cur_freq) min=$(cat $G/min_freq) max=$(cat $G/max_freq) gov=$(cat $G/governor)"
echo "refresh=$(dumpsys display 2>/dev/null | grep -m1 -o 'renderFrameRate [0-9.]*')"
echo "== app primer plano =="
dumpsys window 2>/dev/null | grep -m1 mCurrentFocus
echo "== reset gfxinfo =="
dumpsys gfxinfo com.google.android.apps.nexuslauncher reset >/dev/null 2>&1
dumpsys gfxinfo com.android.systemui reset >/dev/null 2>&1
echo "== despertar/desbloquear =="
input keyevent KEYCODE_WAKEUP
wm dismiss-keyguard 2>/dev/null
sleep 1
input keyevent KEYCODE_HOME
sleep 1
echo "== 12 swipes en el launcher / cajon de apps =="
i=0
while [ $i -lt 6 ]; do
  input swipe 360 1400 360 500 160
  sleep 0.25
  input swipe 360 500 360 1400 160
  sleep 0.25
  i=$((i+1))
done
echo "== abrir cajon y desplazar =="
input swipe 360 1400 360 300 220
sleep 0.5
i=0
while [ $i -lt 8 ]; do
  input swipe 360 1300 360 600 160
  sleep 0.2
  i=$((i+1))
done
input keyevent KEYCODE_HOME
sleep 0.5
echo "== notificaciones: bajar y subir =="
input swipe 360 0 360 1000 200
sleep 0.5
i=0
while [ $i -lt 4 ]; do
  input swipe 360 900 360 300 150
  sleep 0.2
  i=$((i+1))
done
input keyevent KEYCODE_BACK
sleep 1
echo "== gfxinfo launcher =="
dumpsys gfxinfo com.google.android.apps.nexuslauncher 2>/dev/null | grep -A8 -i 'Janky frames' | head -10
echo "== gfxinfo systemui =="
dumpsys gfxinfo com.android.systemui 2>/dev/null | grep -A8 -i 'Janky frames' | head -10
echo "== top/load =="
top -b -n 1 2>/dev/null | head -10
cat /proc/loadavg
grep -E 'MemAvailable|SwapFree' /proc/meminfo