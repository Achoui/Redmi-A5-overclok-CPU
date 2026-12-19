#!/system/bin/sh
pkill -f 98-max-perf 2>/dev/null
sleep 1
nohup sh /data/adb/service.d/98-max-perf.sh >/dev/null 2>&1 &
sleep 2
echo "98 pid=$(pgrep -f 98-max-perf)"
echo "refresh=$(dumpsys display 2>/dev/null | grep -m1 -o 'renderFrameRate [0-9.]*')"
echo "gpu=$(cat /sys/devices/platform/soc/soc:mm/23100000.gpu/devfreq/23100000.gpu/cur_freq)/$(cat /sys/devices/platform/soc/soc:mm/23100000.gpu/devfreq/23100000.gpu/max_freq) gov=$(cat /sys/devices/platform/soc/soc:mm/23100000.gpu/devfreq/23100000.gpu/governor)"
echo "log:"; tail -3 /data/adb/max-perf.log 2>/dev/null