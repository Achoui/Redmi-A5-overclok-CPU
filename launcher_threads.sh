#!/system/bin/sh
P=$(pidof com.google.android.apps.nexuslauncher | awk '{print $1}')
echo "launcher pid=$P"
[ -z "$P" ] && exit 0
snap() {
  for t in /proc/$P/task/*; do
    tid=${t##*/}
    line=$(cat $t/stat 2>/dev/null) || continue
    rest=$(printf '%s' "$line" | sed 's/^[0-9]* (.*) //')
    set -- $rest
    echo "$tid $(( ${12} + ${13} )) ${37}"
  done
}
# abrir cajon de apps
input swipe 360 1400 360 300 200
sleep 1
# swipes en segundo plano mientras medimos
( i=0; while [ $i -lt 8 ]; do input swipe 360 1300 360 500 160; sleep 0.15; i=$((i+1)); done ) &
SW=$!
snap > /data/local/tmp/l1.txt
sleep 3
snap > /data/local/tmp/l2.txt
wait $SW 2>/dev/null
echo "tid   cpu%   core  nombre"
awk 'NR==FNR{a[$1]=$2; c[$1]=$3; next} {d=$2-a[$1]; if(d>0) printf "%s %5.1f%% %s %s\n", $1, d*100/300, c[$1], $3}' /data/local/tmp/l1.txt /data/local/tmp/l2.txt | while read tid pct core rest; do n=$(cat /proc/$P/task/$tid/comm 2>/dev/null); echo "$tid $pct core=$core $n"; done | sort -k2 -rn | head -12
input keyevent KEYCODE_HOME