#!/system/bin/sh
echo "== props huella =="
getprop | grep -i -E 'finger|biometric' | head -20
echo "== procesos huella =="
ps -A -o PID,ARGS 2>/dev/null | grep -i -E 'finger|biometric' | grep -v grep
echo "== binarios/init huella =="
ls -l /vendor/bin/hw/ 2>/dev/null | grep -i -E 'finger|biometric'
ls -l /vendor/etc/init/ 2>/dev/null | grep -i -E 'finger|biometric'
ls -l /system_ext/bin/hw/ 2>/dev/null | grep -i -E 'finger|biometric'
echo "== servicios init huella =="
getprop | grep -i -E 'init.svc.*finger|init.svc.*biometric'
echo "== evolution-speed contenido =="
find /data/adb/modules/evolution-speed -type f -printf '%P\n' 2>/dev/null
echo "== modulos con finger =="
grep -r -l -i 'finger' /data/adb/modules 2>/dev/null | head
echo "== settings biometricos =="
settings get secure fingerprint_enabled 2>/dev/null
settings get secure biometrics 2>/dev/null
echo "== service list =="
service list 2>/dev/null | grep -i -E 'finger|biometric'