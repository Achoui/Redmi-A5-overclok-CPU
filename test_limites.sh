#!/system/bin/sh
P0=/sys/devices/system/cpu/cpufreq/policy0
P6=/sys/devices/system/cpu/cpufreq/policy6
for d in $P0 $P6; do
  M=$(cat $d/cpuinfo_max_freq)
  for f in bcl_max_freq thermald_max_freq user_max_freq high_level_freq_max ipa_min_freq scaling_max_freq; do
    [ -f "$d/$f" ] && echo "$M" > "$d/$f" 2>/dev/null
  done
done
sleep 1
echo "antes: p0 max=$(cat $P0/scaling_max_freq) cur=$(cat $P0/scaling_cur_freq) | p6 max=$(cat $P6/scaling_max_freq) cur=$(cat $P6/scaling_cur_freq)"
for c in 0 1 2 6 7; do taskset $((1<<c)) sh -c 'while :; do :; done' & done
for i in $(seq 1 15); do
  sleep 1
  echo "t=$i p0=$(cat $P0/scaling_cur_freq)/$(cat $P0/scaling_max_freq) p6=$(cat $P6/scaling_cur_freq)/$(cat $P6/scaling_max_freq) soc=$(cat /sys/class/thermal/thermal_zone0/temp) bcl6=$(cat $P6/bcl_max_freq) ipa6=$(cat $P6/ipa_min_freq)"
done
pkill -f "while :" 2>/dev/null
echo "== time_in_state p6 (ultimas) =="
tail -4 $P6/stats/time_in_state
echo "== time_in_state p0 (ultimas) =="
tail -4 $P0/stats/time_in_state