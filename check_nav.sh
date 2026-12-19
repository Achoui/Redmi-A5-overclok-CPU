#!/system/bin/sh
echo "android=$(getprop ro.build.version.release) sdk=$(getprop ro.build.version.sdk)"
echo "navmode=$(settings get secure navigation_mode)"
echo "recents_component=$(settings get secure recents_component)"
echo "== Launcher3 en sistema =="
find /system /product /system_ext -maxdepth 6 -iname '*Launcher3*' 2>/dev/null | head -20
ls /system/system_ext/priv-app 2>/dev/null | grep -i -E 'launcher|quickstep'
echo "== overlays quickstep/recents =="
cmd overlay list 2>/dev/null | grep -i -E 'quickstep|recents|launcher3'
echo "== home actual =="
cmd package resolve-activity --brief -c android.intent.category.HOME 2>/dev/null