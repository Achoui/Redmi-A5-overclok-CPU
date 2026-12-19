#!/system/bin/sh
P6=/sys/devices/system/cpu/cpufreq/policy6
P0=/sys/devices/system/cpu/cpufreq/policy0
echo "== uso real CPU (delta 5s time_in_state) =="
cat $P6/stats/time_in_state > /data/local/tmp/t1.txt
cat $P0/stats/time_in_state > /data/local/tmp/u1.txt
sleep 5
echo "-- p6 delta:"; paste /data/local/tmp/t1.txt $P6/stats/time_in_state | awk '{print $1, $3-$2}'
echo "-- p0 delta:"; paste /data/local/tmp/u1.txt $P0/stats/time_in_state | awk '{print $1, $3-$2}'
echo "== fps capa Minecraft =="
L=$(dumpsys SurfaceFlinger --list 2>/dev/null | grep -m1 -E 'VRI\[MinecraftActivity\]' | sed 's/^[[:space:]]*//')
echo "layer=[$L]"
if [ -n "$L" ]; then
  dumpsys SurfaceFlinger --latency "$L" 2>/dev/null > /data/local/tmp/lat.txt
  awk 'NR==1{next} $2>0 && $2<99999999999 { if(p>0 && $2>p){ d[++n]=($2-p)/1e6; s+=d[n] } p=$2 } END{ if(n>0) printf "frames=%d  avg=%.1f ms  fps=%.1f\n", n, s/n, 1000/(s/n); else print "sin datos" }' /data/local/tmp/lat.txt
fi
echo "== config launcher =="
ls -la /data/data/org.levimc.launcher/files/ 2>/dev/null | head -20
find /data/data/org.levimc.launcher -maxdepth 3 -type f \( -name '*.json' -o -name '*.cfg' -o -name '*.properties' -o -name 'options.txt' \) 2>/dev/null | head -20
echo "== gpu busy/idle delta 3s =="
cat /sys/kernel/debug/mali0/dvfs_utilization > /data/local/tmp/g1.txt; sleep 3; cat /sys/kernel/debug/mali0/dvfs_utilization > /data/local/tmp/g2.txt
echo "antes: $(cat /data/local/tmp/g1.txt)"; echo "ahora: $(cat /data/local/tmp/g2.txt)"
echo "== mem =="
grep -E 'MemAvailable|SwapFree' /proc/meminfo
echo "== freq ahora =="
echo "p6=$(cat $P6/scaling_cur_freq)/$(cat $P6/scaling_max_freq) p0=$(cat $P0/scaling_cur_freq)/$(cat $P0/scaling_max_freq) soc=$(cat /sys/class/thermal/thermal_zone0/temp) gpu=$(cat /sys/class/devfreq/23100000.gpu/cur_freq 2>/dev/null)"