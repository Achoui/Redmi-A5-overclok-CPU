#!/system/bin/sh
cmd package set-home-activity com.miui.home/com.miui.home.launcher.Launcher 2>&1
sleep 1
input keyevent KEYCODE_HOME
sleep 5
echo "home=$(cmd package resolve-activity --brief -a android.intent.action.MAIN -c android.intent.category.HOME 2>/dev/null)"
echo "focus=$(dumpsys window 2>/dev/null | grep -m1 mCurrentFocus)"
echo "pid=$(pidof com.miui.home)"
echo "== crashes =="
logcat -d -t 300 2>/dev/null | grep -i -E 'com.miui.home|AndroidRuntime|FATAL EXCEPTION|ClassNotFound|NoClassDefFound|ResourcesNotFound' | tail -30
echo "== test scroll =="
dumpsys gfxinfo com.miui.home reset >/dev/null 2>&1
i=0; while [ $i -lt 5 ]; do input swipe 360 1400 360 500 300; sleep 0.4; i=$((i+1)); done
input keyevent KEYCODE_HOME; sleep 1
dumpsys gfxinfo com.miui.home 2>/dev/null | grep -A8 -i 'Janky frames' | head -10
echo "== quitar KISS/Olauncher =="
pm uninstall fr.neamar.kiss 2>&1
pm uninstall app.olauncher 2>&1