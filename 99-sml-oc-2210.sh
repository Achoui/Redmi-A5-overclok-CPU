#!/system/bin/sh
# SML OC 2210/1820 (Redmi A5 serenity, T7250) - servicio Magisk late_start
#
# MODO SIEMPRE AL MAXIMO: governor performance + min=max, de modo que el big
# queda clavado en 2210 MHz y el little en 1820 MHz todo el tiempo (tambien
# en reposo). El watchdog reaplica los topes porque el sistema (power HAL /
# thermald / BCL / IPA) los baja a los valores stock.
#
# La proteccion termica del KERNEL sigue activa (cooling devices por freq_qos):
# si el SoC se calienta demasiado, el kernel recorta por encima de esto.
#
# Desactivar: crear /data/adb/sml_oc_2210.disabled y reiniciar.
# Para volver a bajar en reposo: pon GOV=schedutil y PIN=0.

LOG=/data/local/tmp/sml_oc_2210.log
GOV=performance
PIN=1          # 1 = fija scaling_min_freq = scaling_max_freq (siempre al tope)
INTERVAL=5

exec >>"$LOG" 2>&1
echo "[$(date '+%F %T')] sml_oc_2210: inicio (GOV=$GOV PIN=$PIN)"

[ -f /data/adb/sml_oc_2210.disabled ] && { echo "desactivado por flag"; exit 0; }

# esperar arranque completo
while [ "$(getprop sys.boot_completed)" != "1" ]; do sleep 2; done
sleep 8

apply_limits() {
  for d in /sys/devices/system/cpu/cpufreq/policy*; do
    [ -d "$d" ] || continue
    M=$(cat "$d/cpuinfo_max_freq" 2>/dev/null)
    [ -n "$M" ] || continue
    if [ -n "$GOV" ]; then
      G=$(cat "$d/scaling_governor" 2>/dev/null)
      [ "$G" = "$GOV" ] || echo "$GOV" > "$d/scaling_governor" 2>/dev/null
    fi
    for f in bcl_max_freq thermald_max_freq user_max_freq high_level_freq_max ipa_min_freq scaling_max_freq; do
      [ -f "$d/$f" ] || continue
      [ "$(cat "$d/$f" 2>/dev/null)" = "$M" ] || echo "$M" > "$d/$f" 2>/dev/null
    done
    if [ "$PIN" = "1" ] && [ -f "$d/scaling_min_freq" ]; then
      [ "$(cat "$d/scaling_min_freq" 2>/dev/null)" = "$M" ] || echo "$M" > "$d/scaling_min_freq" 2>/dev/null
    fi
  done
}

apply_limits
echo "[$(date '+%F %T')] limites aplicados (siempre al maximo)"

while true; do
  [ -f /data/adb/sml_oc_2210.disabled ] && { echo "flag detectada, saliendo"; exit 0; }
  CAP=$(cat /sys/class/power_supply/battery/capacity 2>/dev/null)
  # con bateria muy baja no forzamos (dejamos actuar a BCL)
  if [ -n "$CAP" ] && [ "$CAP" -ge 15 ] 2>/dev/null; then
    apply_limits
  fi
  sleep $INTERVAL
done