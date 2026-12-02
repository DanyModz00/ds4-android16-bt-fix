#!/system/bin/sh
MODDIR="${0%/*}"
echo "Checking for disabled DualShock 4 devices..."
/system/bin/sh "$MODDIR/fix_ds4.sh" --once
/system/bin/dumpsys input | grep -E "Device [0-9]+: Wireless Controller|Wireless Controller|Enabled:" | head -n 30
