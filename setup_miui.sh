#!/system/bin/sh
echo "== paquete miui =="
pm list packages 2>/dev/null | grep -i -E 'miui.home|miui'
echo "== actividades HOME =="
cmd package query-activities -a android.intent.action.MAIN -c android.intent.category.HOME 2>/dev/null | grep -E 'name=|packageName=' | head -30
echo "== lanzar MiuiHome =="
cmd package resolve-activity --brief -a android.intent.action.MAIN -c android.intent.category.HOME 2>/dev/null
ACT=$(cmd package query-activities -a android.intent.action.MAIN -c android.intent.category.HOME 2>/dev/null | grep -A1 'packageName=com.miui.home' | grep 'name=' | head -1 | sed 's/.*name=//')
echo "act=$ACT"
if [ -n "$ACT" ]; then
  cmd package set-home-activity "com.miui.home/$ACT" 2>&1
  sleep 1
  input keyevent KEYCODE_HOME
  sleep 4
  echo "focus=$(dumpsys window 2>/dev/null | grep -m1 mCurrentFocus)"
  echo "pid=$(pidof com.miui.home)"
  echo "== crash? =="
  logcat -d -t 200 2>/dev/null | grep -i -E 'miui.home|AndroidRuntime|FATAL|ClassNotFound|NoClassDef' | tail -20
fi