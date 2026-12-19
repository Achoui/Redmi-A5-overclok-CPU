#!/system/bin/sh
HZ=$(getconf CLK_TCK 2>/dev/null); [ -z "$HZ" ] && HZ=100
cpusnap() {
  for p in /proc/[0-9]*; do
    [ -r "$p/stat" ] || continue
    pid=${p#/proc/}
    line=$(cat "$p/stat" 2>/dev/null) || continue
    rest=$(printf '%s' "$line" | sed 's/^[0-9]* (.*) //')
    set -- $rest
    ut=$12; st=$13
    name=$(cat "$p/comm" 2>/dev/null | tr ' ' '_')
    echo "$pid $((ut+st)) $name"
  done
}
report() {
  cpusnap > /data/local/tmp/a.txt
  sleep 3
  cpusnap > /data/local/tmp/b.txt
  echo "-- top CPU% (3 s, HZ=$HZ) --"
  awk -v hz="$HZ" 'NR==FNR{a[$1]=$2;next}{d=$2-a[$1]; if(d>0) printf "%5.1f%%  %s\n", d*100/(3*hz), $3}' /data/local/tmp/a.txt /data/local/tmp/b.txt | sort -rn | head -8
}
echo "== ANTES (120 Hz) =="
dumpsys display 2>/dev/null | grep -m1 -o 'renderFrameRate [0-9.]*'
report
grep -E 'MemAvailable|SwapFree' /proc/meminfo

echo "== aplicar 60 Hz + limpiar memoria =="
settings put system peak_refresh_rate 60.0
settings put system min_refresh_rate 60.0
am kill-all 2>/dev/null
am trim-caches 512M 2>/dev/null
echo 98304 > /proc/sys/vm/min_free_kbytes 2>/dev/null
echo 120 > /proc/sys/vm/watermark_scale_factor 2>/dev/null
sleep 8
dumpsys display 2>/dev/null | grep -m1 -o 'renderFrameRate [0-9.]*'
report
grep -E 'MemAvailable|SwapFree' /proc/meminfo
for p in 0 6; do d=/sys/devices/system/cpu/cpufreq/policy$p; echo "p$p cur=$(cat $d/scaling_cur_freq) max=$(cat $d/scaling_max_freq) gov=$(cat $d/scaling_governor)"; done
echo "soc=$(cat /sys/class/thermal/thermal_zone0/temp)"