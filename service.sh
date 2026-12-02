#!/system/bin/sh
MODDIR="${0%/*}"
BB="/data/adb/ksu/bin/busybox"
[ -x "$BB" ] || BB="busybox"
PIDFILE="/dev/ds4_fix.pid"

if [ "$1" != "--daemon" ]; then
    /system/bin/sh "$0" --daemon >/dev/null 2>&1 &
    exit 0
fi

while [ "$(getprop sys.boot_completed)" != "1" ]; do
    sleep 2
done

while ! /system/bin/service check input 2>/dev/null | grep -q "found"; do
    sleep 1
done

/system/bin/sh "$MODDIR/fix_ds4.sh" --once

if [ -f "$PIDFILE" ]; then
    old_pid=$(cat "$PIDFILE" 2>/dev/null)
    [ -n "$old_pid" ] && kill "$old_pid" 2>/dev/null
fi

echo $$ > "$PIDFILE"
exec "$BB" inotifyd "$MODDIR/on_input_event.sh" /dev/input:n
