#!/system/bin/sh
run_test() {
  dumpsys gfxinfo app.lawnchair reset >/dev/null 2>&1
  input keyevent KEYCODE_HOME; sleep 1
  input swipe 360 1400 360 300 300; sleep 0.8
  i=0; while [ $i -lt 5 ]; do input swipe 360 1250 360 700 350; sleep 0.3; i=$((i+1)); done
  input keyevent KEYCODE_HOME; sleep 1
  dumpsys gfxinfo app.lawnchair 2>/dev/null | grep -A8 -i 'Janky frames' | head -10
}
echo "===== SKIAGL ====="
resetprop -n debug.hwui.renderer skiagl 2>/dev/null
echo "prop=$(getprop debug.hwui.renderer)"
am force-stop app.lawnchair; input keyevent KEYCODE_HOME; sleep 3
run_test
echo "===== SKIAVK ====="
resetprop -n debug.hwui.renderer skiavk 2>/dev/null
echo "prop=$(getprop debug.hwui.renderer)"
am force-stop app.lawnchair; input keyevent KEYCODE_HOME; sleep 3
run_test