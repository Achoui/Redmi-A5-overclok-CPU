#!/system/bin/sh
echo "== estado =="
dumpsys window 2>/dev/null | grep -m1 mCurrentFocus
echo "hwui=$(getprop debug.hwui.renderer) refresh=$(dumpsys display 2>/dev/null | grep -m1 -o 'renderFrameRate [0-9.]*')"
dumpsys gfxinfo app.lawnchair reset >/dev/null 2>&1
input keyevent KEYCODE_HOME
sleep 1
# abrir cajon de apps (swipe arriba) y desplazar
input swipe 360 1400 360 300 200
sleep 0.6
i=0
while [ $i -lt 8 ]; do input swipe 360 1300 360 600 160; sleep 0.2; i=$((i+1)); done
input keyevent KEYCODE_HOME
sleep 1
echo "== gfxinfo Lawnchair =="
dumpsys gfxinfo app.lawnchair 2>/dev/null | grep -A8 -i 'Janky frames' | head -10
echo "== recientes =="
input keyevent KEYCODE_APP_SWITCH
sleep 2
echo "focus tras recents: $(dumpsys window 2>/dev/null | grep -m1 mCurrentFocus)"
input keyevent KEYCODE_HOME
sleep 1
echo "lawnchair pid=$(pidof app.lawnchair)"
echo "== top =="
top -b -n 1 2>/dev/null | head -8
cat /proc/loadavg