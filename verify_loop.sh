#!/system/bin/sh
echo "== bucle huella (ultimos 300 logs) =="
logcat -d -t 300 2>/dev/null | grep -c 'Could not find.*fingerprint'
echo "== top =="
top -b -n 1 2>/dev/null | head -12
cat /proc/loadavg
echo "== estado =="
for p in 0 6; do d=/sys/devices/system/cpu/cpufreq/policy$p; echo "p$p gov=$(cat $d/scaling_governor) min=$(cat $d/scaling_min_freq) max=$(cat $d/scaling_max_freq)"; done
echo "uclamp=$(cat /proc/sys/kernel/sched_util_clamp_min)/$(cat /proc/sys/kernel/sched_util_clamp_max)"
echo "cpusets fg=$(cat /dev/cpuset/foreground/cpus) top=$(cat /dev/cpuset/top-app/cpus)"
echo "hwui=$(getprop debug.hwui.renderer) blur=$(settings get global disable_window_blur)"
G=/sys/devices/platform/soc/soc:mm/23100000.gpu/devfreq/23100000.gpu
echo "gpu cur=$(cat $G/cur_freq) min=$(cat $G/min_freq) max=$(cat $G/max_freq) gov=$(cat $G/governor)"
echo "refresh=$(dumpsys display 2>/dev/null | grep -m1 -o 'renderFrameRate [0-9.]*')"
echo "== modulos =="
for m in /data/adb/modules/*; do [ -d "$m" ] || continue; echo "$(basename $m): disabled=$([ -f $m/disable ] && echo SI || echo NO) removed=$([ -f $m/remove ] && echo SI || echo NO)"; done
echo "== foreground =="
dumpsys window 2>/dev/null | grep -m1 mCurrentFocus