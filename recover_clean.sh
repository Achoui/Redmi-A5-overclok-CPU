#!/system/bin/sh
echo "== volver a Lawnchair =="
cmd package set-home-activity app.lawnchair/app.lawnchair.LawnchairLauncher 2>&1
sleep 1
input keyevent KEYCODE_HOME
sleep 4
echo "home=$(cmd package resolve-activity --brief -a android.intent.action.MAIN -c android.intent.category.HOME 2>/dev/null)"
echo "focus=$(dumpsys window 2>/dev/null | grep -m1 mCurrentFocus)"
echo "== desinstalar basura =="
for p in com.miui.home com.drdisagree.pixellauncherenhanced fr.neamar.kiss app.olauncher; do
  echo "-- $p"; pm uninstall "$p" 2>&1
done
echo "== launchers restantes =="
pm list packages 2>/dev/null | grep -i -E 'launcher|kiss|olauncher|miui.home|pixellauncher'
echo "== estado =="
echo "hwui=$(getprop debug.hwui.renderer) refresh=$(dumpsys display 2>/dev/null | grep -m1 -o 'renderFrameRate [0-9.]*')"
echo "lawnchair pid=$(pidof app.lawnchair)"