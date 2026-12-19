#!/system/bin/sh
echo "== procesos en top-app (conteo por nombre) =="
for pid in $(cat /dev/cpuset/top-app/tasks 2>/dev/null); do
  cat /proc/$pid/comm 2>/dev/null
done | sort | uniq -c | sort -rn | head -25
echo "== buckets de apps pesadas =="
for p in com.google.android.gm com.android.chrome com.google.android.youtube com.google.android.gms com.google.android.apps.photos com.google.android.apps.docs com.google.android.apps.maps com.android.vending; do
  b=$(am get-standby-bucket $p 2>/dev/null)
  echo "$p bucket=$b"
done
echo "== appops background =="
for p in com.google.android.gm com.android.chrome com.google.android.youtube; do
  echo "-- $p"; cmd appops get $p RUN_IN_BACKGROUND 2>/dev/null; cmd appops get $p RUN_ANY_IN_BACKGROUND 2>/dev/null
done
echo "== estado de proceso (oom_adj/cgroup) =="
for p in com.google.android.gm com.android.chrome com.google.android.youtube com.google.android.gms; do
  pid=$(pidof $p | awk '{print $1}')
  [ -n "$pid" ] && echo "$p pid=$pid oom=$(cat /proc/$pid/oom_score_adj 2>/dev/null) cgroup=$(grep cpuset /proc/$pid/cgroup 2>/dev/null | cut -d: -f3)"
done
echo "== settings UI =="
for k in disable_window_blur disable_window_blurs window_animation_scale transition_animation_scale animator_duration_scale cached_apps_freezer; do
  echo "$k=$(settings get global $k 2>/dev/null)"
done
echo "== fixed performance =="
cmd power get-fixed-performance-mode-enabled 2>/dev/null
echo "== freezers =="
getprop | grep -i -E 'freezer|lmk|psi' | head -10