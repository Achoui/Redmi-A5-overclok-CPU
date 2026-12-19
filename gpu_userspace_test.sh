#!/system/bin/sh
G=/sys/devices/platform/soc/soc:mm/23100000.gpu/devfreq/23100000.gpu
V=/sys/kernel/debug/sprd_regulator/DCDC_GPU/voltage
echo "governors: $(cat $G/available_governors)"
echo "actual: cur=$(cat $G/cur_freq) min=$(cat $G/min_freq) max=$(cat $G/max_freq) gov=$(cat $G/governor) volt=$(cat $V)"
echo "-- probar userspace --"
echo userspace > $G/governor 2>&1
ls $G
for f in $G/userspace/*; do echo "$(basename $f)=$(cat $f 2>/dev/null)"; done 2>/dev/null
[ -e $G/userspace/set_freq ] && echo 1100000000 > $G/userspace/set_freq 2>/dev/null
sleep 1
echo "userspace: cur=$(cat $G/cur_freq) gov=$(cat $G/governor) volt=$(cat $V)"
echo 871 > $V 2>/dev/null
for i in 1 2 3 4 5; do sleep 1; echo "t=$i cur=$(cat $G/cur_freq) volt=$(cat $V)"; done
echo "-- dmesg gpu ultimos --"
dmesg | grep -i 'GPU_DVFS' | tail -5
echo "-- volver a performance --"
echo performance > $G/governor 2>/dev/null
sleep 1
echo "final: cur=$(cat $G/cur_freq) min=$(cat $G/min_freq) max=$(cat $G/max_freq) gov=$(cat $G/governor) volt=$(cat $V)"