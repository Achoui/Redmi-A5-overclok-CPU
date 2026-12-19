#!/system/bin/sh
echo "== load/mem =="
cat /proc/loadavg
grep -E 'MemAvailable|SwapFree|SwapTotal' /proc/meminfo
echo "== top =="
top -b -n 1 2>/dev/null | head -16
echo "== foreground =="
dumpsys window 2>/dev/null | grep -m1 mCurrentFocus
echo "== servicios =="
ps -A -o PID,ARGS 2>/dev/null | grep -E '99-sml|beast|gpu-1100|ui-max|ui-turbo|98-max' | grep -v grep
echo "== gpu =="
G=/sys/devices/platform/soc/soc:mm/23100000.gpu/devfreq/23100000.gpu
echo "cur=$(cat $G/cur_freq) min=$(cat $G/min_freq) max=$(cat $G/max_freq) gov=$(cat $G/governor) volt=$(cat /sys/kernel/debug/sprd_regulator/DCDC_GPU/voltage)"
echo "== cpu =="
for p in 0 6; do d=/sys/devices/system/cpu/cpufreq/policy$p; echo "p$p gov=$(cat $d/scaling_governor) min=$(cat $d/scaling_min_freq) max=$(cat $d/scaling_max_freq) cur=$(cat $d/scaling_cur_freq)"; done
echo "== refresh =="
dumpsys display 2>/dev/null | grep -m1 -o 'renderFrameRate [0-9.]*'
echo "== temps =="
for z in /sys/class/thermal/thermal_zone*; do t=$(cat $z/type 2>/dev/null); case "$t" in soc*|gpu*|cputop*) echo "$t=$(cat $z/temp)";; esac; done