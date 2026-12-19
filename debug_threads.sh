#!/system/bin/sh
P=657
for t in /proc/$P/task/*; do
  tid=${t##*/}
  line=$(cat $t/stat 2>/dev/null)
  rest=$(printf '%s' "$line" | sed 's/^[0-9]* (.*) //')
  set -- $rest
  echo "$tid ut=$12 st=$13 core=$37"
done | sort -t= -k2 -rn | head -12
echo "--- raw de un hilo ---"
head -c 300 /proc/657/task/657/stat; echo