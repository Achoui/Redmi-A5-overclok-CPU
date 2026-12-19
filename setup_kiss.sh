#!/system/bin/sh
echo "== actividades HOME KISS/Olauncher =="
cmd package query-activities -a android.intent.action.MAIN -c android.intent.category.HOME 2>/dev/null | grep -E 'name=|packageName=' | head -20
echo "== set KISS home =="
cmd package set-home-activity fr.neamar.kiss/fr.neamar.kiss.MainActivity 2>&1
sleep 1
input keyevent KEYCODE_HOME
sleep 3
echo "focus=$(dumpsys window 2>/dev/null | grep -m1 mCurrentFocus)"
echo "kiss pid=$(pidof fr.neamar.kiss)"
echo "== test scroll KISS =="
dumpsys gfxinfo fr.neamar.kiss reset >/dev/null 2>&1
i=0; while [ $i -lt 6 ]; do input swipe 360 1400 360 500 200; sleep 0.3; i=$((i+1)); done
input keyevent KEYCODE_HOME; sleep 1
dumpsys gfxinfo fr.neamar.kiss 2>/dev/null | grep -A8 -i 'Janky frames' | head -10
echo "== recents =="
input keyevent KEYCODE_APP_SWITCH; sleep 2
echo "focus=$(dumpsys window 2>/dev/null | grep -m1 mCurrentFocus)"
input keyevent KEYCODE_HOME; sleep 1
echo "== top =="
top -b -n 1 2>/dev/null | head -8
cat /proc/loadavg