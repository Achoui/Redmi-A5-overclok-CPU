#!/system/bin/sh
echo "refresh: $(dumpsys display 2>/dev/null | grep -m1 -o 'renderFrameRate [0-9.]*')"
echo "settings: peak=$(settings get system peak_refresh_rate) min=$(settings get system min_refresh_rate) user=$(settings get system user_refresh_rate)"
G=/sys/devices/platform/soc/soc:mm/23100000.gpu/devfreq/23100000.gpu
echo "gpu: cur=$(cat $G/cur_freq 2>/dev/null)/$(cat $G/max_freq 2>/dev/null) min=$(cat $G/min_freq 2>/dev/null) gov=$(cat $G/governor 2>/dev/null)"
for p in 0 6; do d=/sys/devices/system/cpu/cpufreq/policy$p; echo "p$p: cur=$(cat $d/scaling_cur_freq) min=$(cat $d/scaling_min_freq) max=$(cat $d/scaling_max_freq) gov=$(cat $d/scaling_governor)"; done
echo "uclamp: min=$(cat /proc/sys/kernel/sched_util_clamp_min 2>/dev/null) max=$(cat /proc/sys/kernel/sched_util_clamp_max 2>/dev/null)"
echo "vm: min_free=$(cat /proc/sys/vm/min_free_kbytes) watermark=$(cat /proc/sys/vm/watermark_scale_factor) swappiness=$(cat /proc/sys/vm/swappiness)"
grep -E 'MemAvailable|SwapFree' /proc/meminfo
echo "temps: soc=$(cat /sys/class/thermal/thermal_zone0/temp) gpu=$(cat /sys/class/thermal/thermal_zone*'' 2>/dev/null | head -0)"
echo "servicio 98: $(pgrep -f 98-max-perf || echo 'no corriendo')"
echo "servicio 99: $(pgrep -f 99-sml-oc-2210 || echo 'no corriendo')"