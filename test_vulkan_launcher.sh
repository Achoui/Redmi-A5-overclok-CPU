#!/system/bin/sh
echo "== composicion actual =="
dumpsys SurfaceFlinger 2>/dev/null | grep -i -E 'HWComposer|Composition|Client|Device' | head -12
echo "== probar skiavk para launcher =="
resetprop -n debug.hwui.renderer skiavk 2>/dev/null || resetprop debug.hwui.renderer skiavk 2>/dev/null
echo "prop=$(getprop debug.hwui.renderer)"
am force-stop com.google.android.apps.nexuslauncher
input keyevent KEYCODE_HOME
sleep 4
P=$(pidof com.google.android.apps.nexuslauncher | awk '{print $1}')
echo "launcher pid=$P"
echo "== errores HWUI/Vulkan =="
logcat -d -t 200 2>/dev/null | grep -i -E 'hwui|vulkan|skiavk|RenderThread|FATAL' | tail -10
dumpsys gfxinfo com.google.android.apps.nexuslauncher reset >/dev/null 2>&1
input keyevent KEYCODE_HOME; sleep 0.5
input swipe 360 1400 360 300 200; sleep 0.5
i=0; while [ $i -lt 8 ]; do input swipe 360 1300 360 600 160; sleep 0.2; i=$((i+1)); done
input keyevent KEYCODE_HOME; sleep 1
dumpsys gfxinfo com.google.android.apps.nexuslauncher 2>/dev/null | grep -A8 -i 'Janky frames' | head -10