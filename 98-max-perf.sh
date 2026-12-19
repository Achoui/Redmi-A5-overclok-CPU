#!/system/bin/sh
# 98-max-perf.sh - Rendimiento maximo real (Serenity / UMS9230E)
# No toca la frecuencia de refresco (120 Hz se respeta siempre).
# Consolida y sustituye a ui-max.sh / ui-turbo.sh (renombrados .disabled).
#
# - GPU: governor performance, min=max=OPP maximo (1100), mali_kbase afinado
# - VM: swappiness 100, min_free 96 MB, watermark 120, page-cluster 0
# - cpusets: background/restricted solo en little 0-1; SF/composer en top-app
# - uclamp min/max = 1024 (siempre rendimiento)
# - renice SystemUI/launcher
# - guarda de memoria: si MemAvailable < 350 MB -> am kill-all (solo fondo)
# Log: /data/adb/max-perf.log   Manual: sh 98-max-perf.sh once

LOG=/data/adb/max-perf.log
G=/sys/devices/platform/soc/soc:mm/23100000.gpu/devfreq/23100000.gpu
M=/sys/module/mali_kbase/parameters
log() { echo "$(date '+%m-%d %H:%M:%S') $*" >> "$LOG" 2>/dev/null; }

apply_once() {
  # --- GPU al maximo real ---
  MAXG=$(cat $G/available_frequencies 2>/dev/null | tr ' ' '\n' | sort -n | tail -1)
  [ -n "$MAXG" ] || MAXG=1100000000
  echo 0 > $M/gpu_boost_level2 2>/dev/null
  echo 5 > $M/gpu_pollingtime 2>/dev/null
  echo 10 > $M/gpu_upthreshold 2>/dev/null
  echo 5 > $M/gpu_downdifferential 2>/dev/null
  echo performance > $G/governor 2>/dev/null
  echo $MAXG > $G/max_freq 2>/dev/null
  echo $MAXG > $G/min_freq 2>/dev/null
  echo $MAXG > $G/thermald_max_freq 2>/dev/null

  # --- VM / memoria ---
  echo 100 > /proc/sys/vm/swappiness 2>/dev/null
  echo 10 > /proc/sys/vm/dirty_ratio 2>/dev/null
  echo 5 > /proc/sys/vm/dirty_background_ratio 2>/dev/null
  echo 0 > /proc/sys/vm/page-cluster 2>/dev/null
  echo 98304 > /proc/sys/vm/min_free_kbytes 2>/dev/null
  echo 120 > /proc/sys/vm/watermark_scale_factor 2>/dev/null

  # --- cpusets ---
  [ "$(cat /dev/cpuset/background/cpus 2>/dev/null)" != "0-1" ] && echo 0-1 > /dev/cpuset/background/cpus 2>/dev/null
  [ "$(cat /dev/cpuset/restricted/cpus 2>/dev/null)" != "0-1" ] && echo 0-1 > /dev/cpuset/restricted/cpus 2>/dev/null
  for name in surfaceflinger android.hardware.graphics.composer@2.4-service; do
    for p in $(pidof "$name" 2>/dev/null); do
      case "$(grep cpuset /proc/$p/cgroup 2>/dev/null)" in
        *:/top-app*) ;;
        *) echo "$p" > /dev/cpuset/top-app/tasks 2>/dev/null ;;
      esac
    done
  done

  # --- uclamp siempre al maximo ---
  echo 1024 > /proc/sys/kernel/sched_util_clamp_min 2>/dev/null
  echo 1024 > /proc/sys/kernel/sched_util_clamp_max 2>/dev/null

  # --- prioridad UI ---
  for name in com.android.systemui com.google.android.apps.nexuslauncher; do
    for p in $(pidof "$name" 2>/dev/null); do
      for t in /proc/$p/task/*; do renice -n -8 -p "${t##*/}" >/dev/null 2>&1; done
    done
  done

  # --- guarda de memoria (solo procesos de fondo; no toca el juego) ---
  AV=$(awk '/MemAvailable/{print int($2/1024)}' /proc/meminfo 2>/dev/null)
  if [ -n "$AV" ] && [ "$AV" -lt 350 ]; then
    am kill-all >/dev/null 2>&1
    log "MemAvailable=${AV}MB -> am kill-all"
  fi
}

if [ "$1" = "once" ]; then
  apply_once
  exit 0
fi

i=0
while [ "$(getprop sys.boot_completed)" != "1" ] && [ $i -lt 120 ]; do sleep 1; i=$((i+1)); done
sleep 3
apply_once
log "max-perf activo: gpu=$(cat $G/cur_freq 2>/dev/null)/$(cat $G/max_freq 2>/dev/null) gov=$(cat $G/governor 2>/dev/null) mem=$(awk '/MemAvailable/{print int($2/1024)"MB"}' /proc/meminfo 2>/dev/null)"
while true; do
  sleep 20
  apply_once
done