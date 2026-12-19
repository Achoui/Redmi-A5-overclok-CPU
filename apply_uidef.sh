#!/system/bin/sh
# 1) instalar modulo ui-def
mkdir -p /data/adb/modules/ui-def
cp /data/local/tmp/ui-def/module.prop /data/adb/modules/ui-def/
cp /data/local/tmp/ui-def/system.prop /data/adb/modules/ui-def/
cp /data/local/tmp/ui-def/post-fs-data.sh /data/adb/modules/ui-def/
cp /data/local/tmp/ui-def/service.sh /data/adb/modules/ui-def/
chmod 755 /data/adb/modules/ui-def/post-fs-data.sh /data/adb/modules/ui-def/service.sh
# 2) desactivar modulos viejos de UI/rendimiento
for m in ui-max hwui-gl evolution-speed mc-power; do
  [ -d /data/adb/modules/$m ] && touch /data/adb/modules/$m/disable
done
# 3) retirar scripts viejos de service.d
mkdir -p /data/adb/old_ui_backup
for f in ui-max.sh.disabled ui-turbo.sh.disabled beast-mode.sh tune-evolution.sh 98-max-perf.sh.disabled gpu-1100.sh.disabled; do
  [ -f /data/adb/service.d/$f ] && mv /data/adb/service.d/$f /data/adb/old_ui_backup/
done
# 4) matar bucles viejos
pkill -f "ui-max.sh" 2>/dev/null
pkill -f "beast-mode.sh" 2>/dev/null
pkill -f "gpu-1100-guard" 2>/dev/null
pkill -f "mc-power/service.sh" 2>/dev/null
pkill -f "tune-evolution.sh" 2>/dev/null
# 5) 99 sin uclamp global a 1024 (performance ya fija la frecuencia)
cp /data/local/tmp/99sml0.sh /data/adb/service.d/99-sml-oc-2210.sh
chmod 755 /data/adb/service.d/99-sml-oc-2210.sh
pkill -9 -f "99-sml-oc-2210" 2>/dev/null
# 6) aplicar ui-def una vez y arrancar 99
sh /data/adb/modules/ui-def/service.sh once
sleep 1
nohup sh /data/adb/service.d/99-sml-oc-2210.sh >/dev/null 2>&1 &
# 7) liberar apps de fondo pesadas
am force-stop com.google.android.gm 2>/dev/null
am force-stop com.android.chrome 2>/dev/null
am force-stop com.google.android.youtube 2>/dev/null
# 8) reset estadisticas de jank para medir desde ahora
dumpsys gfxinfo com.android.systemui reset >/dev/null 2>&1
dumpsys gfxinfo com.google.android.apps.nexuslauncher reset >/dev/null 2>&1
sleep 3
echo "== modulos =="
for m in ui-def ui-max hwui-gl evolution-speed mc-power; do
  [ -d /data/adb/modules/$m ] && echo "$m disabled=$([ -f /data/adb/modules/$m/disable ] && echo SI || echo NO)"
done
echo "== service.d =="
ls /data/adb/service.d/
echo "== estado =="
echo "hwui=$(getprop debug.hwui.renderer) blur=$(settings get global disable_window_blur) blur2=$(settings get global disable_window_blurs)"
for p in 0 6; do d=/sys/devices/system/cpu/cpufreq/policy$p; echo "p$p gov=$(cat $d/scaling_governor) min=$(cat $d/scaling_min_freq) max=$(cat $d/scaling_max_freq)"; done
echo "uclamp=$(cat /proc/sys/kernel/sched_util_clamp_min)/$(cat /proc/sys/kernel/sched_util_clamp_max)"
echo "cpusets: fg=$(cat /dev/cpuset/foreground/cpus) top=$(cat /dev/cpuset/top-app/cpus) bg=$(cat /dev/cpuset/background/cpus)"
G=/sys/devices/platform/soc/soc:mm/23100000.gpu/devfreq/23100000.gpu
echo "gpu cur=$(cat $G/cur_freq) min=$(cat $G/min_freq) max=$(cat $G/max_freq) gov=$(cat $G/governor)"
echo "refresh=$(dumpsys display 2>/dev/null | grep -m1 -o 'renderFrameRate [0-9.]*')"
echo "apps: gm=$(am get-standby-bucket com.google.android.gm 2>/dev/null) chrome=$(am get-standby-bucket com.android.chrome 2>/dev/null) yt=$(am get-standby-bucket com.google.android.youtube 2>/dev/null)"
echo "procesos: $(ps -A -o PID,ARGS 2>/dev/null | grep -E '99-sml|ui-max|mc-power|beast|gpu-1100' | grep -v grep | tr '\n' ' ')"
grep -E 'MemAvailable|SwapFree' /proc/meminfo; cat /proc/loadavg