#!/system/bin/sh
# detener bucles antiguos y conflictivos
pkill -f "service.d/ui-max.sh" 2>/dev/null
pkill -f "gpu-1100-guard.sh" 2>/dev/null
pkill -f "gpu-1100.sh" 2>/dev/null
pkill -f "service.d/99-sml-oc-2210.sh" 2>/dev/null
pkill -f "98-max-perf" 2>/dev/null
mv /data/adb/service.d/gpu-1100.sh /data/adb/service.d/gpu-1100.sh.disabled 2>/dev/null
cp /data/local/tmp/99sml.sh /data/adb/service.d/99-sml-oc-2210.sh
chmod 755 /data/adb/service.d/99-sml-oc-2210.sh
rm -f /data/adb/.oc_ui_pids
sleep 1
nohup sh /data/adb/service.d/99-sml-oc-2210.sh >/dev/null 2>&1 &
sleep 12
echo "== estado =="
G=/sys/devices/platform/soc/soc:mm/23100000.gpu/devfreq/23100000.gpu
echo "gpu cur=$(cat $G/cur_freq) min=$(cat $G/min_freq) max=$(cat $G/max_freq) gov=$(cat $G/governor)"
echo "vgpu=$(cat /sys/kernel/debug/sprd_regulator/DCDC_GPU/voltage 2>/dev/null)"
for p in 0 6; do d=/sys/devices/system/cpu/cpufreq/policy$p; echo "p$p gov=$(cat $d/scaling_governor) min=$(cat $d/scaling_min_freq) max=$(cat $d/scaling_max_freq) cur=$(cat $d/scaling_cur_freq)"; done
echo "uclamp=$(cat /proc/sys/kernel/sched_util_clamp_min)/$(cat /proc/sys/kernel/sched_util_clamp_max)"
echo "refresh=$(dumpsys display 2>/dev/null | grep -m1 -o 'renderFrameRate [0-9.]*')"
echo "== procesos =="
ps -A -o PID,ARGS 2>/dev/null | grep -E '99-sml|98-max|gpu-1100|ui-max|ui-turbo|beast-mode' | grep -v grep
echo "== log =="
tail -2 /data/local/tmp/sml_oc_2210.log