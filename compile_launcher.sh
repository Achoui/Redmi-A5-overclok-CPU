#!/system/bin/sh
echo "== compilando launcher (speed) =="
cmd package compile -m speed -f com.google.android.apps.nexuslauncher 2>&1
echo "== compilando systemui (speed) =="
cmd package compile -m speed -f com.android.systemui 2>&1
echo "== estado tras compilar =="
dumpsys package com.google.android.apps.nexuslauncher 2>/dev/null | grep -i -E 'status=|compiler|dexopt' | head -5
echo "== reiniciar launcher =="
am force-stop com.google.android.apps.nexuslauncher
input keyevent KEYCODE_HOME
sleep 3
echo "launcher pid=$(pidof com.google.android.apps.nexuslauncher | awk '{print $1}')"