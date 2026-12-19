#!/system/bin/sh
V=/sys/kernel/debug/sprd_regulator/DCDC_GPU/voltage
echo "actual=$(cat $V)"
echo 871 > $V 2>&1; echo "tras 871=$(cat $V)"
sleep 1; echo "1s despues=$(cat $V)"
echo 870 > $V 2>&1; echo "tras 870=$(cat $V)"
sleep 1; echo "1s despues=$(cat $V)"
echo 875 > $V 2>&1; echo "tras 875=$(cat $V)"
sleep 1; echo "1s despues=$(cat $V)"
echo 900 > $V 2>&1; echo "tras 900=$(cat $V)"
sleep 1; echo "1s despues=$(cat $V)"
echo "== nodos regulador =="
for f in /sys/kernel/debug/sprd_regulator/DCDC_GPU/*; do echo "$(basename $f)=$(cat $f 2>/dev/null)"; done
echo "== dmesg gpu/regulator =="
dmesg | grep -i -E 'dcdc_gpu|vddgpu|gpu.*volt|regulator.*gpu|mali.*volt' | tail -10
echo "== gpu freq =="
G=/sys/devices/platform/soc/soc:mm/23100000.gpu/devfreq/23100000.gpu
cat $G/cur_freq $G/min_freq $G/max_freq $G/governor