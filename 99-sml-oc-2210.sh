#!/system/bin/sh
# 99-sml-oc-2210.sh - Redmi A5 serenity (UMS9230E)
#
# CPU SIEMPRE AL TOPE: BIG 2210 / LITTLE 1820 (performance + min=max).
# GPU SIEMPRE 1100 (min=max, performance).
# uclamp 1024. VM/memoria, cpusets, renice UI (una vez), guarda de memoria.
# Unico servicio: sin bucles pesados ni dumpsys. NO toca el refresco (120 Hz).
#
# Log: /data/local/tmp/sml_oc_2210.log   Manual: sh 99-sml-oc-2210.sh once
# Desactivar: /data/adb/sml_oc_2210.disabled + reiniciar

LOG=/data/local/tmp/sml_oc_2210.log
G=/sys/devices/platform/soc/soc:mm/23100000.gpu/devfreq/23100000.gpu
M=/sys/module/mali_kbase/parameters
RENICED=/data/adb/.oc_ui_pids
MEMSTAMP=/data/adb/.oc_mem_guard
GPU_MAX=1100000000

log() { echo "$(date '+%F %T') $*" >> "$LOG"; }

set_if() {
  [ -f "$1" ] || return 0
  [ "$(cat "$1" 2>/dev/null)" = "$2" ] || echo "$2" > "$1" 2>/dev/null
}

cpu_max() {
  for d in /sys/devices/system/cpu/cpufreq/policy*; do
    [ -d "$d" ] || continue
    MAXF=$(cat "$d/cpuinfo_max_freq" 2>/dev/null); [ -n "$MAXF" ] || continue
    for f in bcl_max_freq thermald_max_freq user_max_freq high_level_freq_max ipa_min_freq scaling_max_freq; do
      set_if "$d/$f" "$MAXF"
    done
    set_if "$d/scaling_min_freq" "$MAXF"
    set_if "$d/scaling_governor" performance
  done
}

gpu_max() {
  set_if "$M/gpu_boost_level2" 0
  set_if "$M/gpu_pollingtime" 5
  set_if "$M/gpu_upthreshold" 10
  set_if "$M/gpu_downdifferential" 5
  set_if "$G/max_freq" $GPU_MAX
  set_if "$G/thermald_max_freq" $GPU_MAX
  set_if "$G/min_freq" $GPU_MAX
  set_if "$G/governor" performance
}

vm_mem() {
  set_if /proc/sys/vm/swappiness 100
  set_if /proc/sys/vm/dirty_ratio 10
  set_if /proc/sys/vm/dirty_background_ratio 5
  set_if /proc/sys/vm/page-cluster 0
  set_if /proc/sys/vm/min_free_kbytes 98304
  set_if /proc/sys/vm/watermark_scale_factor 120
}

cpusets() {
  set_if /dev/cpuset/background/cpus 0-1
  set_if /dev/cpuset/restricted/cpus 0-1
  for name in surfaceflinger android.hardware.graphics.composer@2.4-service; do
    for p in $(pidof "$name" 2>/dev/null); do
      case "$(grep cpuset /proc/$p/cgroup 2>/dev/null)" in
        *:/top-app*) ;;
        *) echo "$p" > /dev/cpuset/top-app/tasks 2>/dev/null ;;
      esac
    done
  done
}

ui_nice() {
  PIDS=$(pidof com.android.systemui com.google.android.apps.nexuslauncher 2>/dev/null)
  [ -n "$PIDS" ] || return 0
  [ "$PIDS" = "$(cat "$RENICED" 2>/dev/null)" ] && return 0
  for p in $PIDS; do
    for t in /proc/$p/task/*; do renice -n -8 -p "${t##*/}" >/dev/null 2>&1; done
  done
  echo "$PIDS" > "$RENICED" 2>/dev/null
}

mem_guard() {
  AV=$(awk '/MemAvailable/{print int($2/1024)}' /proc/meminfo 2>/dev/null)
  [ -n "$AV" ] || return 0
  [ "$AV" -ge 350 ] && return 0
  NOW=$(date +%s); LAST=$(cat "$MEMSTAMP" 2>/dev/null); [ -n "$LAST" ] || LAST=0
  [ $((NOW - LAST)) -ge 300 ] || return 0
  echo "$NOW" > "$MEMSTAMP" 2>/dev/null
  am kill-all >/dev/null 2>&1
  log "MemAvailable=${AV}MB -> am kill-all"
}

apply_once() {
  cpu_max
  gpu_max
  vm_mem
  cpusets
  ui_nice
  set_if /proc/sys/kernel/sched_util_clamp_min 0
  set_if /proc/sys/kernel/sched_util_clamp_max 1024
  mem_guard
}

[ "$1" = "once" ] && { apply_once; exit 0; }
[ -f /data/adb/sml_oc_2210.disabled ] && exit 0
i=0
while [ "$(getprop sys.boot_completed)" != "1" ] && [ $i -lt 120 ]; do sleep 1; i=$((i+1)); done
sleep 8
apply_once
log "inicio: cpu=$(cat /sys/devices/system/cpu/cpufreq/policy6/scaling_cur_freq 2>/dev/null) gpu=$(cat $G/cur_freq 2>/dev/null)/$(cat $G/max_freq 2>/dev/null) vgpu=$(cat /sys/kernel/debug/sprd_regulator/DCDC_GPU/voltage 2>/dev/null)"
while true; do
  [ -f /data/adb/sml_oc_2210.disabled ] && { log "flag, saliendo"; exit 0; }
  apply_once
  sleep 15
done