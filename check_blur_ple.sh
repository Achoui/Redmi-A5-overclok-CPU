#!/system/bin/sh
echo "== overlays blur/launcher =="
cmd overlay list 2>/dev/null | grep -i -E 'blur|nexuslauncher' 
echo "== estado blur overlay =="
for o in com.google.android.apps.nexuslauncher.blur.overlay com.google.android.apps.nexuslauncher.overlay.custom com.google.android.apps.nexuslauncher.icons.overlay; do
  echo "$o -> $(cmd overlay list 2>/dev/null | grep -E "\[.\] $o" | cut -c1-4)"
done
echo "== strings PLE (features) =="
APK=$(pm path com.drdisagree.pixellauncherenhanced | sed 's/package://')
cp "$APK" /data/local/tmp/ple.apk 2>/dev/null
chmod 644 /data/local/tmp/ple.apk
strings /data/local/tmp/ple.apk 2>/dev/null | grep -i -E 'grid|drawer|blur|search|theme|icon|animation|perf|smooth|double|hidden' | sort -u | head -40
echo "== actividades PLE =="
dumpsys package com.drdisagree.pixellauncherenhanced 2>/dev/null | grep -oE 'com\.drdisagree[^ ]*Activity[^ ]*' | sort -u | head -20