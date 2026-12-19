#!/system/bin/sh
echo "===== PROPS SF/HWUI ====="
getprop | grep -i -E 'surface_flinger|hwui|debug\.sf|sf\.|egl|skia|renderengine|vulkan' | head -40
echo "===== CPUSETS ====="
for c in /dev/cpuset/*/cpus; do echo "$c=$(cat $c 2>/dev/null)"; done
echo "top-app tasks: $(cat /dev/cpuset/top-app/tasks 2>/dev/null | wc -l)"
echo "===== UCLAMP ====="
cat /proc/sys/kernel/sched_util_clamp_min /proc/sys/kernel/sched_util_clamp_max 2>/dev/null
echo "===== SurfaceFlinger resumen ====="
dumpsys SurfaceFlinger 2>/dev/null | grep -i -E 'Display|refresh|GLES|HWComposer|Composition|frame|buffer|vsync|RenderEngine' | head -40
echo "===== gfxinfo SystemUI ====="
dumpsys gfxinfo com.android.systemui 2>/dev/null | grep -A12 -i 'Janky frames' | head -20
echo "===== gfxinfo launcher ====="
for p in com.google.android.apps.nexuslauncher com.android.launcher3 org.lineageos.trebuchet; do
  echo "-- $p"
  dumpsys gfxinfo $p 2>/dev/null | grep -A8 -i 'Janky frames' | head -12
done
echo "===== capas visibles ====="
dumpsys SurfaceFlinger --list 2>/dev/null | grep -v -E 'Background for|ActivityRecordInputSink|Bounds for' | head -20
echo "===== top ====="
top -b -n 1 2>/dev/null | head -14
echo "===== mem/load ====="
grep -E 'MemAvailable|SwapFree' /proc/meminfo; cat /proc/loadavg
echo "===== foreground ====="
dumpsys window 2>/dev/null | grep -m1 mCurrentFocus