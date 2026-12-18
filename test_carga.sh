#!/system/bin/sh
P0=/sys/devices/system/cpu/cpufreq/policy0
P6=/sys/devices/system/cpu/cpufreq/policy6
echo "inicio: p0=$(cat $P0/scaling_cur_freq)/$(cat $P0/scaling_max_freq) p6=$(cat $P6/scaling_cur_freq)/$(cat $P6/scaling_max_freq) soc=$(cat /sys/class/thermal/thermal_zone0/temp)"
# carga 2 hilos big + 2 little
for c in 0 1 6 7; do taskset $((1<<c)) sh -c 'while :; do :; done' & done
for i in $(seq 1 10); do
  sleep 1
  echo "t=$i p0=$(cat $P0/scaling_cur_freq) p6=$(cat $P6/scaling_cur_freq) soc=$(cat /sys/class/thermal/thermal_zone0/temp) cool6=$(cat /sys/class/thermal/cooling_device1/cur_state)"
done
pkill -f "while :" 2>/dev/null
sleep 1
echo "reposo: p0=$(cat $P0/scaling_cur_freq) p6=$(cat $P6/scaling_cur_freq) soc=$(cat /sys/class/thermal/thermal_zone0/temp)"
echo "== time_in_state p6 =="; cat $P6/stats/time_in_state
echo "== time_in_state p0 =="; cat $P0/stats/time_in_state