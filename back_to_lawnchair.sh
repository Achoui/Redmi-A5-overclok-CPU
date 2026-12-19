#!/system/bin/sh
echo "== home Lawnchair =="
cmd package set-home-activity app.lawnchair/app.lawnchair.LawnchairLauncher 2>&1
input keyevent KEYCODE_HOME; sleep 3
echo "focus=$(dumpsys window 2>/dev/null | grep -m1 mCurrentFocus)"
echo "== AOT Lawnchair =="
cmd package compile -m speed -f app.lawnchair 2>&1
am force-stop app.lawnchair
input keyevent KEYCODE_HOME; sleep 3
echo "lawnchair pid=$(pidof app.lawnchair)"
echo "== quitar KISS/Olauncher =="
pm uninstall fr.neamar.kiss 2>&1
pm uninstall app.olauncher 2>&1
echo "== estado =="
echo "hwui=$(getprop debug.hwui.renderer) refresh=$(dumpsys display 2>/dev/null | grep -m1 -o 'renderFrameRate [0-9.]*')"
for p in 0 6; do d=/sys/devices/system/cpu/cpufreq/policy$p; echo "p$p max=$(cat $d/scaling_max_freq) cur=$(cat $d/scaling_cur_freq)"; done
echo "== prefs Lawnchair =="
ls -la /data/data/app.lawnchair/shared_prefs/ 2>/dev/null | head
for f in /data/data/app.lawnchair/shared_prefs/*.xml; do echo "-- $(basename $f)"; grep -i -E 'search|smart|animation|drawer|icon|grid|theme|blur' "$f" 2>/dev/null | head -20; done