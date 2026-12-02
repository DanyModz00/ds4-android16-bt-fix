#!/system/bin/sh
# Fix DualShock 4 disabled by InputManagerService.evaluateBluetoothPointerSuppression()
# Transaction code 4 = android.hardware.input.IInputManager.enableInputDevice(int deviceId)
# Verified in /system/framework/framework.jar (classes2.dex) on Android 16 (SDK 36).

MODDIR="${0%/*}"
BB="/data/adb/ksu/bin/busybox"
[ -x "$BB" ] || BB="busybox"
LOGFILE="/dev/ds4_fix.log"

log_msg() {
    echo "$(date '+%Y-%m-%d %H:%M:%S') $1" >> "$LOGFILE"
}

find_disabled_ds4_ids() {
    /system/bin/dumpsys input 2>/dev/null | "$BB" awk '
    BEGIN {
        in_eh = 0
        in_ir = 0
        eh_id = ""
        eh_enabled = ""
        eh_match = 0
        dev_id = ""
    }
    /^Event Hub State:/ { in_eh = 1; in_ir = 0; next }
    /^Input Reader State/ {
        if (eh_id != "" && eh_enabled == "false" && eh_match == 1) {
            disabled_eh[eh_id] = 1
        }
        eh_id = ""
        in_eh = 0
        in_ir = 1
        next
    }
    /^Input Dispatcher State:/ { in_ir = 0; next }

    in_eh {
        if ($0 ~ /^    [0-9]+: /) {
            if (eh_id != "" && eh_enabled == "false" && eh_match == 1) {
                disabled_eh[eh_id] = 1
            }
            eh_id = $1
            sub(/:/, "", eh_id)
            eh_enabled = ""
            eh_match = 0
            next
        }
        if ($0 ~ /^      Enabled: /) {
            eh_enabled = $2
            next
        }
        if ($0 ~ /^      Identifier: / && $0 ~ /vendor=0x054c/ && ($0 ~ /product=0x05c4/ || $0 ~ /product=0x09cc/)) {
            eh_match = 1
            next
        }
    }

    in_ir {
        if ($0 ~ /^  Device [0-9]+: /) {
            dev_id = $2
            sub(/:/, "", dev_id)
            next
        }
        if ($0 ~ /^    EventHub Devices: \[/ && dev_id != "") {
            n = split($0, parts, " ")
            for (i = 1; i <= n; i++) {
                if (parts[i] ~ /^[0-9]+$/ && (parts[i] in disabled_eh)) {
                    print dev_id
                    dev_id = ""
                    break
                }
            }
            next
        }
    }'
}

enable_once() {
    ids="$(find_disabled_ds4_ids)"
    [ -n "$ids" ] || return 1
    for id in $ids; do
        res=$(/system/bin/service call input 4 i32 "$id" 2>&1)
        log_msg "Enabled DS4 logical deviceId=$id -> $res"
    done
    return 0
}

# Rotate log if > 64KB
if [ -f "$LOGFILE" ]; then
    sz=$("$BB" wc -c < "$LOGFILE" 2>/dev/null)
    [ "${sz:-0}" -gt 65536 ] && : > "$LOGFILE"
fi

if [ "$1" = "--once" ]; then
    enable_once
    exit 0
fi

# On hotplug, wait past evaluateBluetoothPointerSuppression() (~50ms) and re-check a few times
for delay in 0.25 0.45 0.90 1.50; do
    "$BB" sleep "$delay"
    enable_once
done
