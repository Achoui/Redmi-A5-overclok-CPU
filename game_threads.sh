#!/system/bin/sh
P=$(pidof org.levimc.launcher)
echo "pid=$P"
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
snap > /data/local/tmp/g1.txt
sleep 3
snap > /data/local/tmp/g2.txt
echo "tid   cpu%   core  nombre"
awk 'NR==FNR{a[$1]=$2; c[$1]=$3; next} {d=$2-a[$1]; if(d>0) printf "%s %5.1f%% %s %s\n", $1, d*100/300, c[$1], $3}' /data/local/tmp/g1.txt /data/local/tmp/g2.txt | while read tid pct core rest; do n=$(cat /proc/$P/task/$tid/comm 2>/dev/null); echo "$tid $pct core=$core $n"; done | sort -k2 -rn | head -12
echo "== cores: 0-5 little, 6-7 big =="