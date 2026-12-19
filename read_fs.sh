#!/system/bin/sh
echo "== header framestats =="
grep -n 'Flags' /data/local/tmp/fs.txt | head -3
echo "== primera linea numerica =="
grep -n -m1 '^[0-9]' /data/local/tmp/fs.txt
echo "== PREFS launcher =="
cat /data/data/com.google.android.apps.nexuslauncher/shared_prefs/com.android.launcher3.prefs.xml
echo
echo "== PREFS device =="
cat /data/data/com.google.android.apps.nexuslauncher/shared_prefs/com.android.launcher3.device.prefs.xml
echo
echo "== analisis etapas (ms) =="
awk -F, 'BEGIN{} /^[0-9]+,/ { n++; ui=(($10-$8)/1000000); dr=(($13-$10)/1000000); tot=(($14-$2)/1000000); printf "f=%d ui=%.1f draw=%.1f total=%.1f\n", n, ui, dr, tot }' /data/local/tmp/fs.txt | tail -25