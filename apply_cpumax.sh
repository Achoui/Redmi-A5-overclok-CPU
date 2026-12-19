#!/system/bin/sh
cp /data/local/tmp/99sml.sh /data/adb/service.d/99-sml-oc-2210.sh
chmod 755 /data/adb/service.d/99-sml-oc-2210.sh
pkill -f "service.d/99-sml-oc-2210.sh" 2>/dev/null
sleep 1
rm -f /data/adb/.oc_ui_pids
nohup sh /data/adb/service.d/99-sml-oc-2210.sh >/dev/null 2>&1 &
sleep 12
echo "== estado =="
for p in 0 6; do d=/sys/devices/system/cpu/cpufreq/policy$p; echo "p$p gov=$(cat $d/scaling_governor) min=$(cat $d/scaling_min_freq) max=$(cat $d/scaling_max_freq) cur=$(cat $d/scaling_cur_freq)"; done
G=/sys/devices/platform/soc/soc:mm/23100000.gpu/devfreq/23100000.gpu
echo "gpu cur=$(cat $G/cur_freq) min=$(cat $G/min_freq) max=$(cat $G/max_freq) gov=$(cat $G/governor)"
echo "uclamp=$(cat /proc/sys/kernel/sched_util_clamp_min)/$(cat /proc/sys/kernel/sched_util_clamp_max)"
echo "refresh=$(dumpsys display 2>/dev/null | grep -m1 -o 'renderFrameRate [0-9.]*')"
echo "procesos: $(ps -A -o PID,ARGS 2>/dev/null | grep -E '99-sml|beast|gpu-1100|ui-max' | grep -v grep | tr '\n' ' ')"
tail -2 /data/local/tmp/sml_oc_2210.log