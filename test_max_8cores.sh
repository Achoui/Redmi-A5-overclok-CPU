#!/system/bin/sh
# Test de carga maxima: 8 nucleos al 100% (2 big A75 + 6 little A55)
# Muestrea frecuencias reales, temperatura y cooling cada segundo.
P0=/sys/devices/system/cpu/cpufreq/policy0
P6=/sys/devices/system/cpu/cpufreq/policy6
for d in $P0 $P6; do
  M=$(cat $d/cpuinfo_max_freq)
  for f in bcl_max_freq thermald_max_freq user_max_freq high_level_freq_max ipa_min_freq scaling_max_freq; do
    [ -f "$d/$f" ] && echo "$M" > "$d/$f" 2>/dev/null
  done
done
sleep 1
echo "== antes =="
echo "p0 cur/max = $(cat $P0/scaling_cur_freq)/$(cat $P0/scaling_max_freq)  gov=$(cat $P0/scaling_governor)"
echo "p6 cur/max = $(cat $P6/scaling_cur_freq)/$(cat $P6/scaling_max_freq)  gov=$(cat $P6/scaling_governor)"
echo "soc=$(cat /sys/class/thermal/thermal_zone0/temp) mC"
echo "== 8 hilos al 100% durante 20 s =="
i=0
while [ $i -lt 8 ]; do
  taskset $((1<<i)) sh -c 'while :; do :; done' &
  i=$((i+1))
done
n=1
while [ $n -le 20 ]; do
  sleep 1
  echo "t=${n}s p0=$(cat $P0/scaling_cur_freq) p6=$(cat $P6/scaling_cur_freq) soc=$(cat /sys/class/thermal/thermal_zone0/temp) cool6=$(cat /sys/class/thermal/cooling_device1/cur_state) max6=$(cat $P6/scaling_max_freq) max0=$(cat $P0/scaling_max_freq)"
  n=$((n+1))
done
pkill -f "while :" 2>/dev/null
sleep 2
echo "== despues (reposo) =="
echo "p0=$(cat $P0/scaling_cur_freq) p6=$(cat $P6/scaling_cur_freq) soc=$(cat /sys/class/thermal/thermal_zone0/temp)"
echo "== time_in_state p6 =="; cat $P6/stats/time_in_state
echo "== time_in_state p0 =="; cat $P0/stats/time_in_state