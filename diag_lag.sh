#!/system/bin/sh
echo "== fecha =="; date
echo "== app en primer plano =="
dumpsys activity activities 2>/dev/null | grep -m2 -E 'mResumedActivity|topResumedActivity'
dumpsys window 2>/dev/null | grep -m1 mCurrentFocus
echo "== load / memoria =="
cat /proc/loadavg
free -m 2>/dev/null | head -4
echo "== CPU =="
for p in 0 6; do
  d=/sys/devices/system/cpu/cpufreq/policy$p
  echo "policy$p gov=$(cat $d/scaling_governor) min=$(cat $d/scaling_min_freq) max=$(cat $d/scaling_max_freq) cur=$(cat $d/scaling_cur_freq) cimax=$(cat $d/cpuinfo_max_freq)"
done
echo "== tabla SML (num OPPs) =="
echo "cluster1: $(grep -c '^[0-9]' /sys/kernel/debug/sprd-cpufreq-v2/cluster1/dvfs_table)"
echo "cluster0: $(grep -c '^[0-9]' /sys/kernel/debug/sprd-cpufreq-v2/cluster0/dvfs_table)"
echo "== temps =="
for z in /sys/class/thermal/thermal_zone*; do
  t=$(cat $z/type 2>/dev/null); v=$(cat $z/temp 2>/dev/null)
  case "$t" in soc*|cputop*|gpu*|board*|skin*|battery) echo "$t=$v";; esac
done
echo "== cooling =="
for c in /sys/class/thermal/cooling_device*; do
  echo "$(cat $c/type)=$(cat $c/cur_state)/$(cat $c/max_state)"
done
echo "== GPU =="
G=/sys/devices/platform/soc/soc:mm/23100000.gpu/devfreq/23100000.gpu
for f in governor cur_freq min_freq max_freq available_frequencies; do echo "$f=$(cat $G/$f 2>/dev/null)"; done
for f in gpu_boost_level2 gpu_pollingtime gpu_upthreshold gpu_downdifferential; do echo "$f=$(cat /sys/module/mali_kbase/parameters/$f 2>/dev/null)"; done
echo "== uclamp/stune =="
for f in /dev/stune/top-app/schedtune.boost /dev/stune/foreground/schedtune.boost /proc/sys/kernel/sched_util_clamp_min /proc/sys/kernel/sched_util_clamp_max; do
  [ -f "$f" ] && echo "$f=$(cat $f 2>/dev/null)"
done
echo "== top procesos (delta 3s) =="
snap() { for p in /proc/[0-9]*; do [ -r "$p/stat" ] || continue; pid=${p#/proc/}; read -r name rest < "$p/stat" 2>/dev/null || continue; set -- $rest; echo "$pid $(( $12 + $13 )) $name"; done; }
snap > /data/local/tmp/s1.txt; sleep 3; snap > /data/local/tmp/s2.txt
awk 'NR==FNR{a[$1]=$2;next}{d=$2-a[$1]; if(d>0) print d,$1,$3}' /data/local/tmp/s1.txt /data/local/tmp/s2.txt | sort -rn | head -10