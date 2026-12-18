#!/system/bin/sh
echo "===== FECHA ====="
date
echo "===== DISPOSITIVO ====="
getprop ro.product.device; getprop ro.product.model; getprop ro.build.version.release; getprop ro.boot.slot_suffix
uname -a
echo "===== PARTICIONES SML ====="
md5sum /dev/block/by-name/sml_a /dev/block/by-name/sml_b
echo "===== TABLA DVFS SML (BIG cluster1) ====="
cat /sys/kernel/debug/sprd-cpufreq-v2/cluster1/dvfs_table
echo "===== TABLA DVFS SML (LITTLE cluster0) ====="
cat /sys/kernel/debug/sprd-cpufreq-v2/cluster0/dvfs_table
echo "===== FREQ DISPONIBLES ====="
echo "policy0 (little): $(cat /sys/devices/system/cpu/cpufreq/policy0/scaling_available_frequencies)"
echo "policy6 (big):    $(cat /sys/devices/system/cpu/cpufreq/policy6/scaling_available_frequencies)"
echo "===== LIMITES ====="
for p in 0 6; do
  d=/sys/devices/system/cpu/cpufreq/policy$p
  echo "policy$p gov=$(cat $d/scaling_governor) min=$(cat $d/scaling_min_freq) max=$(cat $d/scaling_max_freq) cpuinfo_max=$(cat $d/cpuinfo_max_freq) cur=$(cat $d/scaling_cur_freq)"
  echo "  bcl=$(cat $d/bcl_max_freq) thermald=$(cat $d/thermald_max_freq) user=$(cat $d/user_max_freq) high_level=$(cat $d/high_level_max_freq) ipa=$(cat $d/ipa_min_freq)"
done
echo "===== TIME_IN_STATE ====="
echo "-- policy0"; cat /sys/devices/system/cpu/cpufreq/policy0/stats/time_in_state
echo "-- policy6"; cat /sys/devices/system/cpu/cpufreq/policy6/stats/time_in_state
echo "===== SERVICIO ====="
ps -A -o PID,ARGS 2>/dev/null | grep 99-sml-oc-2210 | grep -v grep
cat /data/local/tmp/sml_oc_2210.log
echo "===== TEMPERATURAS (mC) ====="
for z in /sys/class/thermal/thermal_zone*; do echo "$(cat $z/type)=$(cat $z/temp)"; done | head -20
echo "===== FIN ====="