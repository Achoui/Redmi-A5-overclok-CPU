#!/system/bin/sh
pkill -f dgame3 2>/dev/null
pkill -f "grep -a -r" 2>/dev/null
pkill -f "SurfaceFlinger --latency" 2>/dev/null
echo limpio
echo "freq: p6=$(cat /sys/devices/system/cpu/cpufreq/policy6/scaling_cur_freq)/$(cat /sys/devices/system/cpu/cpufreq/policy6/scaling_max_freq) p0=$(cat /sys/devices/system/cpu/cpufreq/policy0/scaling_cur_freq)/$(cat /sys/devices/system/cpu/cpufreq/policy0/scaling_max_freq)"
dumpsys display 2>/dev/null | grep -m1 -o 'renderFrameRate [0-9.]*'
grep -E 'MemAvailable|SwapFree' /proc/meminfo