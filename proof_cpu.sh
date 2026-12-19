#!/system/bin/sh
P6=/sys/devices/system/cpu/cpufreq/policy6
P0=/sys/devices/system/cpu/cpufreq/policy0
echo "== delta time_in_state en 3 s de juego (ticks por OPP) =="
cat $P6/stats/time_in_state > /data/local/tmp/a6.txt
cat $P0/stats/time_in_state > /data/local/tmp/a0.txt
sleep 3
cat $P6/stats/time_in_state > /data/local/tmp/b6.txt
cat $P0/stats/time_in_state > /data/local/tmp/b0.txt
echo "-- big (policy6):"
paste /data/local/tmp/a6.txt /data/local/tmp/b6.txt | awk '{printf "  %s kHz: %d ticks\n", $1, $4-$2}'
echo "-- little (policy0):"
paste /data/local/tmp/a0.txt /data/local/tmp/b0.txt | awk '{printf "  %s kHz: %d ticks\n", $1, $4-$2}'
echo "== estado =="
echo "refresh: $(dumpsys display 2>/dev/null | grep -m1 -o 'renderFrameRate [0-9.]*')"
echo "p6=$(cat $P6/scaling_cur_freq)/$(cat $P6/scaling_max_freq) p0=$(cat $P0/scaling_cur_freq)/$(cat $P0/scaling_max_freq)"
grep -E 'MemAvailable|SwapFree' /proc/meminfo
cat /proc/loadavg