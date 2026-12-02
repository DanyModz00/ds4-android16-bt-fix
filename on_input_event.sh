#!/system/bin/sh
# Invoked by busybox inotifyd: $1=events, $2=dir, $3=subfile

[ "$1" = "n" ] || exit 0
case "$3" in
    event*) ;;
    *) exit 0 ;;
esac

MODDIR="${0%/*}"
(
    BB="/data/adb/ksu/bin/busybox"
    [ -x "$BB" ] || BB="busybox"
    SYS="/sys/class/input/$3/device"

    [ -r "$SYS/id/vendor" ] || "$BB" sleep 0.05
    VENDOR=$(cat "$SYS/id/vendor" 2>/dev/null)
    [ "$VENDOR" = "054c" ] || exit 0

    PRODUCT=$(cat "$SYS/id/product" 2>/dev/null)
    case "$PRODUCT" in
        05c4|09cc) ;;
        *) exit 0 ;;
    esac

    NAME=$(cat "$SYS/name" 2>/dev/null)
    case "$NAME" in
        *Touchpad*|*"Motion Sensors"*) exit 0 ;;
    esac

    exec /system/bin/sh "$MODDIR/fix_ds4.sh"
) >/dev/null 2>&1 &
