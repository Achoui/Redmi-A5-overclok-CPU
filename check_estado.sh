#!/system/bin/sh
for p in 0 6; do d=/sys/devices/system/cpu/cpufreq/policy$p; echo "p$p min=$(cat $d/scaling_min_freq) max=$(cat $d/scaling_max_freq) cur=$(cat $d/scaling_cur_freq) gov=$(cat $d/scaling_governor)"; done
G=/sys/devices/platform/soc/soc:mm/23100000.gpu/devfreq/23100000.gpu
echo "gpu min=$(cat $G/min_freq) max=$(cat $G/max_freq) cur=$(cat $G/cur_freq) gov=$(cat $G/governor)"
echo "hwui=$(getprop debug.hwui.renderer)"
echo "refresh=$(dumpsys display 2>/dev/null | grep -m1 -o 'renderFrameRate [0-9.]*')"
echo "thermal=$(dumpsys thermalservice 2>/dev/null | grep -m1 'Thermal Status')"
echo "home=$(cmd package resolve-activity --brief -a android.intent.action.MAIN -c android.intent.category.HOME 2>/dev/null | tail -1)"
echo "focus=$(dumpsys window 2>/dev/null | grep -m1 mCurrentFocus)"