#!/system/bin/sh
echo "== flag =="
ls -l /data/adb/sml_oc_2210.disabled 2>/dev/null || echo "sin flag"
echo "== log =="
tail -8 /data/local/tmp/sml_oc_2210.log 2>/dev/null
echo "== proceso =="
ps -A -o PID,NAME,ARGS 2>/dev/null | grep -E '99-sml|sml_oc' | grep -v grep
echo "== policy files =="
for p in 0 6; do
  d=/sys/devices/system/cpu/cpufreq/policy$p
  echo "p$p:"
  for f in cpuinfo_max_freq scaling_max_freq scaling_min_freq scaling_cur_freq scaling_governor bcl_max_freq thermald_max_freq user_max_freq high_level_freq_max ipa_min_freq; do
    [ -f "$d/$f" ] && echo "  $f=$(cat $d/$f 2>/dev/null)"
  done
done
echo "== forcando =="
sh /data/adb/service.d/99-sml-oc-2210.sh once
for p in 0 6; do d=/sys/devices/system/cpu/cpufreq/policy$p; echo "p$p max=$(cat $d/scaling_max_freq) min=$(cat $d/scaling_min_freq) cur=$(cat $d/scaling_cur_freq)"; done
sleep 2
for p in 0 6; do d=/sys/devices/system/cpu/cpufreq/policy$p; echo "p$p (+2s) max=$(cat $d/scaling_max_freq) min=$(cat $d/scaling_min_freq) cur=$(cat $d/scaling_cur_freq)"; done
echo "== limpiar paquetes basura =="
for p in com.drdisagree.pixellauncherenhanced fr.neamar.kiss app.olauncher app.lawnchair amirz.rootless.nexuslauncher; do
  echo "-- $p"
  pm list packages 2>/dev/null | grep -q "package:$p" || { echo "  no instalado"; continue; }
  pm uninstall "$p" 2>&1 || true
  pm uninstall --user 0 "$p" 2>&1 || true
done
echo "== restantes =="
pm list packages 2>/dev/null | grep -i -E 'lawnchair|kiss|olauncher|tessera|rootless|pixellauncher|miui.home'