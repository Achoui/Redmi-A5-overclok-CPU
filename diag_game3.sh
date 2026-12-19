#!/system/bin/sh
echo "== capa VRI =="
dumpsys SurfaceFlinger --list 2>/dev/null | grep -F 'VRI[MinecraftActivity]' | head -3
L=$(dumpsys SurfaceFlinger --list 2>/dev/null | grep -F 'VRI[MinecraftActivity]' | head -1 | tr -d '\r' | sed 's/^[[:space:]]*//')
echo "layer=[$L]"
if [ -n "$L" ]; then
  dumpsys SurfaceFlinger --latency "$L" > /data/local/tmp/lat.txt 2>/dev/null
  wc -l /data/local/tmp/lat.txt
  awk 'NR==1{next} $2>0 && $2<99999999999 { if(p>0 && $2>p){ d[++n]=( $2-p)/1e6; s+=d[n]; if(d[n]>mx) mx=d[n] } p=$2 } END{ if(n>0) printf "frames=%d avg=%.1f ms fps=%.1f max=%.1f ms\n", n, s/n, 1000/(s/n), mx; else print "sin datos" }' /data/local/tmp/lat.txt
fi
echo "== renderer en config launcher =="
grep -a -r -o -E 'renderer[^"<]{0,40}|renderer_[a-z_]+|ZINK|VIRGL|GL4ES|LTW|ANGLE|zink|virgl|gl4es|xmx[^"<]{0,20}|Xmx[^"<]{0,20}|java_args[^<]{0,120}' /data/data/org.levimc.launcher/files /data/data/org.levimc.launcher/shared_prefs 2>/dev/null | sort -u | head -20
echo "== datastore =="
ls -la /data/data/org.levimc.launcher/files/datastore/ 2>/dev/null
for f in /data/data/org.levimc.launcher/files/datastore/*; do [ -f "$f" ] && grep -a -o -E '[A-Za-z0-9_/.-]*(render|zink|virgl|gl4es|angle|java|jvm|mem|distance|fps)[A-Za-z0-9_/.-]*' "$f" 2>/dev/null | sort -u | head -20; done
echo "== libs minecraft =="
ls /data/data/org.levimc.launcher/files/minecraft_libs/ 2>/dev/null
find /data/data/org.levimc.launcher/files/minecraft_libs -maxdepth 3 -type d 2>/dev/null | head -15