#!/system/bin/sh
if [ -f /dev/ds4_fix.pid ]; then
    old_pid=$(cat /dev/ds4_fix.pid 2>/dev/null)
    [ -n "$old_pid" ] && kill "$old_pid" 2>/dev/null
    rm -f /dev/ds4_fix.pid
fi
rm -f /dev/ds4_fix.log
