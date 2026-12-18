#!/system/bin/sh
for p in 0 6; do
  d=/sys/devices/system/cpu/cpufreq/policy$p
  echo "policy$p gov=$(cat $d/scaling_governor) avail=[$(cat $d/scaling_available_governors)]"
  echo "  min=$(cat $d/scaling_min_freq) max=$(cat $d/scaling_max_freq) cpuinfo_max=$(cat $d/cpuinfo_max_freq) cur=$(cat $d/scaling_cur_freq)"
  echo "  freqs=[$(cat $d/scaling_available_frequencies)]"
  echo "  bcl=$(cat $d/bcl_max_freq) th=$(cat $d/thermald_max_freq) usr=$(cat $d/user_max_freq) hl=$(cat $d/high_level_freq_max) ipa=$(cat $d/ipa_min_freq)"
done
echo "temps: soc=$(cat /sys/class/thermal/thermal_zone0/temp) cputop0=$(cat /sys/class/thermal/thermal_zone16/temp) cputop1=$(cat /sys/class/thermal/thermal_zone17/temp)"
echo "cooling: $(for c in /sys/class/thermal/cooling_device*; do echo -n "$(cat $c/type)=$(cat $c/cur_state) "; done)"