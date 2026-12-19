#!/system/bin/sh
echo "== paquetes launcher/board =="
pm list packages 2>/dev/null | grep -i -E 'launcher|board|quickstep'
echo "== launcher3 instalado? =="
pm path com.android.launcher3 2>/dev/null
dumpsys package com.android.launcher3 2>/dev/null | grep -E 'versionName|enabled=|codePath' | head -5
echo "== quickstep =="
pm list packages 2>/dev/null | grep -i quickstep
dumpsys package com.google.android.apps.nexuslauncher 2>/dev/null | grep -i -E 'quickstep|recents' | head -5
echo "== home actual =="
cmd package resolve-activity --brief -c android.intent.category.HOME 2>/dev/null
echo "== actividades HOME =="
cmd package query-activities --brief -a android.intent.action.MAIN -c android.intent.category.HOME 2>/dev/null
echo "== recents component =="
settings get secure recents_component 2>/dev/null
dumpsys activity 2>/dev/null | grep -i -m2 -E 'recents|home'
echo "== PLE instalado =="
pm path com.drdisagree.pixellauncherenhanced 2>/dev/null