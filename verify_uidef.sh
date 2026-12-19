#!/system/bin/sh
echo "== modulo ui-def =="
ls -l /data/adb/modules/ui-def/
echo "== modulos =="
for m in /data/adb/modules/*; do
  [ -d "$m" ] || continue
  echo "$(basename $m): disabled=$([ -f $m/disable ] && echo SI || echo NO)"
done
echo "== service.d =="
ls /data/adb/service.d/
echo "== props/UI =="
echo "hwui=$(getprop debug.hwui.renderer) re=$(getprop debug.renderengine.backend) blur=$(settings get global disable_window_blur) lowram=$(getprop ro.config.low_ram)"
echo "== CPU/GPU =="
for p in 0 6; do d=/sys/devices/system/cpu/cpufreq/policy$p; echo "p$p gov=$(cat $d/scaling_governor) min=$(cat $d/scaling_min_freq) max=$(cat $d/scaling_max_freq) cur=$(cat $d/scaling_cur_freq)"; done
echo "uclamp=$(cat /proc/sys/kernel/sched_util_clamp_min)/$(cat /proc/sys/kernel/sched_util_clamp_max)"
G=/sys/devices/platform/soc/soc:mm/23100000.gpu/devfreq/23100000.gpu
echo "gpu cur=$(cat $G/cur_freq) min=$(cat $G/min_freq) max=$(cat $G/max_freq) gov=$(cat $G/governor)"
echo "== cpusets =="
for c in background restricted system-background foreground top-app; do echo "$c=$(cat /dev/cpuset/$c/cpus 2>/dev/null)"; done
echo "== refresh =="
dumpsys display 2>/dev/null | grep -m1 -o 'renderFrameRate [0-9.]*'
echo "== apps fondo =="
for p in com.google.android.gm com.android.chrome com.google.android.youtube; do echo "$p bucket=$(am get-standby-bucket $p 2>/dev/null) bgop=$(cmd appops get $p RUN_IN_BACKGROUND 2>/dev/null | head -1) pid=$(pidof $p | awk '{print $1}')"; done
echo "== top =="
top -b -n 1 2>/dev/null | head -12
grep -E 'MemAvailable|SwapFree' /proc/meminfo; cat /proc/loadavg
echo "== gfxinfo SystemUI/Launcher (tras reset) =="
dumpsys gfxinfo com.android.systemui 2>/dev/null | grep -A6 -i 'Janky frames' | head -8
dumpsys gfxinfo com.google.android.apps.nexuslauncher 2>/dev/null | grep -A6 -i 'Janky frames' | head -8
echo "== procesos viejos =="
ps -A -o PID,ARGS 2>/dev/null | grep -E 'ui-max|mc-power|beast|gpu-1100|ui-turbo|tune-evolution|99-sml' | grep -v grep