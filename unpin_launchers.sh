#!/system/bin/sh
P=$(pidof com.google.android.apps.nexuslauncher | awk '{print $1}')
if [ -n "$P" ]; then
  for t in /proc/$P/task/*; do taskset -p ff "${t##*/}" >/dev/null 2>&1; done
  echo "afinidad launcher restaurada: $(taskset -p $P)"
fi
echo "== launchers instalados =="
pm list packages 2>/dev/null | grep -i -E 'launcher|trebuchet|quickstep'
echo "== home actual =="
cmd package resolve-activity --brief -c android.intent.category.HOME 2>/dev/null
echo "== actividades HOME =="
cmd package query-activities --brief -a android.intent.action.MAIN -c android.intent.category.HOME 2>/dev/null | head -10
echo "== apps totales =="
pm list packages 2>/dev/null | wc -l