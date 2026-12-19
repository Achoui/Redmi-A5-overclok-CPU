#!/system/bin/sh
echo "antes: peak=$(settings get system peak_refresh_rate) min=$(settings get system min_refresh_rate) user=$(settings get system user_refresh_rate)"
settings delete system peak_refresh_rate 2>/dev/null
settings delete system min_refresh_rate 2>/dev/null
settings put system user_refresh_rate 120 2>/dev/null
sleep 1
echo "despues: peak=$(settings get system peak_refresh_rate) min=$(settings get system min_refresh_rate) user=$(settings get system user_refresh_rate)"
dumpsys display 2>/dev/null | grep -m1 -o 'renderFrameRate [0-9.]*'