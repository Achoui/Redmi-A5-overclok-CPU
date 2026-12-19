#!/system/bin/sh
echo "== meminfo =="
grep -E 'MemTotal|MemFree|MemAvailable|Cached|SwapTotal|SwapFree|Dirty|Writeback' /proc/meminfo
echo "== zram =="
for f in disksize comp_algorithm mm_stat; do echo "$f=$(cat /sys/block/zram0/$f 2>/dev/null)"; done
echo "== vm =="
for f in swappiness dirty_ratio dirty_background_ratio vfs_cache_pressure min_free_kbytes watermark_scale_factor page-cluster; do echo "$f=$(cat /proc/sys/vm/$f 2>/dev/null)"; done
echo "== lmk =="
cat /sys/module/lowmemorykiller/parameters/minfree 2>/dev/null
echo "== refresh =="
dumpsys display 2>/dev/null | grep -m3 -E 'mRefreshRate|fps'
echo "== top cpu (top -b) =="
top -b -n 1 2>/dev/null | head -22
echo "== 10 s de frecuencias/tiempo en juego =="
P6=/sys/devices/system/cpu/cpufreq/policy6
P0=/sys/devices/system/cpu/cpufreq/policy0
i=1
while [ $i -le 10 ]; do
  echo "t=$i p6=$(cat $P6/scaling_cur_freq)/$(cat $P6/scaling_max_freq) p0=$(cat $P0/scaling_cur_freq)/$(cat $P0/scaling_max_freq) soc=$(cat /sys/class/thermal/thermal_zone0/temp) cool6=$(cat /sys/class/thermal/cooling_device1/cur_state)"
  sleep 1
  i=$((i+1))
done
echo "== time_in_state p6 =="; cat $P6/stats/time_in_state
echo "== time_in_state p0 =="; cat $P0/stats/time_in_state