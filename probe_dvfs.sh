#!/system/bin/sh
mount -t debugfs none /sys/kernel/debug 2>/dev/null
echo "== cmdline =="
cat /proc/cmdline
echo "== dvfs debugfs =="
find /sys/kernel/debug -maxdepth 3 \( -iname '*dvfs*' -o -iname '*cpufreq*' -o -iname '*cluster*' \) 2>/dev/null
echo "== sprd debug dirs =="
ls -la /sys/kernel/debug | head -60
echo "== cpufreq =="
for p in /sys/devices/system/cpu/cpufreq/policy*; do
  echo "-- $p"
  cat $p/related_cpus $p/scaling_available_frequencies $p/scaling_cur_freq $p/cpuinfo_max_freq 2>/dev/null
done
echo "== dmesg dvfs =="
dmesg | grep -i -E 'apcpu-dvfs|cpufreq|dvfs' | tail -40
echo "== sip_svc =="
ls -la /sys/module/sprd_sip_svc 2>/dev/null; ls -la /sys/module/sprd_cpufreq_v2 2>/dev/null
echo "== module params =="
find /sys/module -maxdepth 2 -name parameters -path '*sprd*' 2>/dev/null
echo "== nvmem dvfs =="
find /sys -iname '*dvfs*' 2>/dev/null | head -40
