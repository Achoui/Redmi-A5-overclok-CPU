#!/system/bin/sh
P0=/sys/devices/system/cpu/cpufreq/policy0
P6=/sys/devices/system/cpu/cpufreq/policy6
echo "reposo con min=max (30 s):"
i=1
while [ $i -le 10 ]; do
  echo "t=$((i*3))s p0=$(cat $P0/scaling_cur_freq) p6=$(cat $P6/scaling_cur_freq) soc=$(cat /sys/class/thermal/thermal_zone0/temp) cool6=$(cat /sys/class/thermal/cooling_device1/cur_state)"
  sleep 3
  i=$((i+1))
done
echo "time_in_state p6:"; cat $P6/stats/time_in_state
echo "time_in_state p0:"; cat $P0/stats/time_in_state