#!/system/bin/sh
G=/sys/devices/platform/soc/soc:mm/23100000.gpu/devfreq/23100000.gpu
echo "== GPU devfreq =="
for f in cur_freq min_freq max_freq governor available_frequencies thermald_max_freq; do echo "$f=$(cat $G/$f 2>/dev/null)"; done
echo "== mali params =="
for f in gpu_boost_level2 gpu_pollingtime gpu_upthreshold gpu_downdifferential; do echo "$f=$(cat /sys/module/mali_kbase/parameters/$f 2>/dev/null)"; done
echo "== DCDC_GPU debugfs =="
mount | grep -q debugfs || mount -t debugfs none /sys/kernel/debug 2>/dev/null
ls -l /sys/kernel/debug/sprd_regulator/ 2>/dev/null | head
echo "volt=$(cat /sys/kernel/debug/sprd_regulator/DCDC_GPU/voltage 2>/dev/null)"
for f in /sys/kernel/debug/sprd_regulator/DCDC_GPU/*; do echo "$(basename $f)=$(cat $f 2>/dev/null | head -1)"; done 2>/dev/null
echo "== servicios =="
ls -l /data/adb/service.d/
echo "== procesos =="
ps -A -o PID,ARGS 2>/dev/null | grep -E '99-sml|98-max|gpu-1100|beast|ui-max|ui-turbo' | grep -v grep
echo "== GPU temps =="
for z in /sys/class/thermal/thermal_zone*; do t=$(cat $z/type 2>/dev/null); case "$t" in *gpu*) echo "$t=$(cat $z/temp)";; esac; done
echo "== game fg =="
dumpsys window 2>/dev/null | grep -m1 mCurrentFocus