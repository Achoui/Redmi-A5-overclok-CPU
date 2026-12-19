#!/system/bin/sh
echo "== servicio 99 =="
ps -A -o PID,ARGS 2>/dev/null | grep 99-sml-oc | grep -v grep
cat /data/local/tmp/sml_oc_2210.log 2>/dev/null | tail -5
echo "== service.d =="
ls /data/adb/service.d/
echo "== cpuinfo / available =="
for p in 0 6; do
  d=/sys/devices/system/cpu/cpufreq/policy$p
  echo "p$p cpuinfo_max=$(cat $d/cpuinfo_max_freq) available=$(cat $d/scaling_available_frequencies) max=$(cat $d/scaling_max_freq) min=$(cat $d/scaling_min_freq) gov=$(cat $d/scaling_governor)"
  echo "  bcl=$(cat $d/bcl_max_freq 2>/dev/null) th=$(cat $d/thermald_max_freq 2>/dev/null) usr=$(cat $d/user_max_freq 2>/dev/null) hl=$(cat $d/high_level_max_freq 2>/dev/null) ipa=$(cat $d/ipa_min_freq 2>/dev/null)"
done
echo "== SML table =="
grep -c '^[0-9]' /sys/kernel/debug/sprd-cpufreq-v2/cluster1/dvfs_table 2>/dev/null
tail -3 /sys/kernel/debug/sprd-cpufreq-v2/cluster1/dvfs_table 2>/dev/null
echo "== modulos =="
for m in /data/adb/modules/*; do [ -d "$m" ] || continue; echo "$(basename $m) disabled=$([ -f $m/disable ] && echo SI || echo NO) removed=$([ -f $m/remove ] && echo SI || echo NO)"; done