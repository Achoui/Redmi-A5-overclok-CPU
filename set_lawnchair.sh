#!/system/bin/sh
echo "== actividades HOME de Lawnchair =="
cmd package query-activities -a android.intent.action.MAIN -c android.intent.category.HOME 2>/dev/null
echo "== componentes de Lawnchair =="
dumpsys package app.lawnchair 2>/dev/null | grep -E 'app\.lawnchair/[^ ]*' | grep -i -E 'launcher|home' | head -10
echo "== set-home =="
cmd package set-home-activity app.lawnchair/app.lawnchair.LawnchairLauncher 2>&1
sleep 1
echo "home ahora: $(cmd package resolve-activity -a android.intent.action.MAIN -c android.intent.category.HOME 2>/dev/null | grep -m1 -E 'packageName|name=' )"
input keyevent KEYCODE_HOME
sleep 3
echo "foreground: $(dumpsys window 2>/dev/null | grep -m1 mCurrentFocus)"
echo "lawnchair pid=$(pidof app.lawnchair)"