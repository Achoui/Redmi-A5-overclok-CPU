#!/system/bin/sh
cp /data/local/tmp/99-sml.sh /data/adb/service.d/99-sml-oc-2210.sh
chmod 755 /data/adb/service.d/99-sml-oc-2210.sh
mv /data/adb/service.d/98-max-perf.sh /data/adb/service.d/98-max-perf.sh.disabled 2>/dev/null
pkill -f 98-max-perf 2>/dev/null
pkill -f 99-sml-oc-2210 2>/dev/null
sleep 1
nohup sh /data/adb/service.d/99-sml-oc-2210.sh >/dev/null 2>&1 &
sleep 12
echo "== estado smart =="
echo "refresh=$(dumpsys display 2>/dev/null | grep -m1 -o 'renderFrameRate [0-9.]*')"
for p in 0 6; do d=/sys/devices/system/cpu/cpufreq/policy$p; echo "p$p gov=$(cat $d/scaling_governor) min=$(cat $d/scaling_min_freq) max=$(cat $d/scaling_max_freq) cur=$(cat $d/scaling_cur_freq)"; done
G=/sys/devices/platform/soc/soc:mm/23100000.gpu/devfreq/23100000.gpu
echo "gpu cur=$(cat $G/cur_freq) min=$(cat $G/min_freq) max=$(cat $G/max_freq) gov=$(cat $G/governor)"
echo "uclamp=$(cat /proc/sys/kernel/sched_util_clamp_min)/$(cat /proc/sys/kernel/sched_util_clamp_max)"
grep -E 'MemAvailable|SwapFree' /proc/meminfo
echo "soc=$(cat /sys/class/thermal/thermal_zone0/temp)"
echo "99 pid=$(pgrep -f 99-sml-oc-2210)"
tail -3 /data/local/tmp/sml_oc_2210.log