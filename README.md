# DualShock 4 Android 16 Bluetooth Fix (`ds4_fix`)

A lightweight, root-only KernelSU Next / Magisk module that fixes the **Sony DualShock 4 Bluetooth auto-disable bug on Android 16 (SDK 36)**.

## The Problem

When pairing and connecting a Sony DualShock 4 over Bluetooth on Android 16, the kernel (`hid-playstation`) properly creates three input event nodes:
- `Wireless Controller Touchpad`
- `Wireless Controller Motion Sensors`
- `Wireless Controller` (buttons, D-pad, analog sticks, triggers)

Android's `InputReader` groups these nodes into a single composite logical `InputDevice`. Shortly after connection (~50 ms), `InputManagerService.evaluateBluetoothPointerSuppression()` sees that the composite device exposes `SOURCE_MOUSE | SOURCE_TOUCHPAD` (due to the integrated touchpad), checks `BluetoothDevice.getBluetoothClass().getDeviceClass()`, and determines that the controller is not a real Bluetooth mouse or trackpad. It then suppresses the **entire logical device** (`Enabled: false`), making the gamepad, touchpad, and sensors completely unresponsive.

## How It Works

Instead of creating a virtual `uinput` clone (which would lose rumble, lightbar LEDs, battery reporting, and motion sensors), this module applies a **native framework fix**:

1. **Zero-CPU Event Watcher (`service.sh` + `on_input_event.sh`)**: At boot, `service.sh` launches `busybox inotifyd` watching `/dev/input` for newly created `event*` nodes (`n` mask), consuming 0% CPU while idle.
2. **Targeted Hardware Filter**: When a new `event*` node appears, `on_input_event.sh` checks `/sys/class/input/<event>/device` for Sony (`054c`) DualShock 4 product IDs (`05c4` or `09cc`), ignoring the `Touchpad` and `Motion Sensors` sub-nodes so it triggers once per controller.
3. **Native Binder Re-Enable (`fix_ds4.sh`)**: Parses `dumpsys input` to locate the disabled logical `Device <ID>:` and calls:
   ```sh
   service call input 4 i32 <DEVICE_ID>
   ```
   Transaction code `4` maps to `android.hardware.input.IInputManager.enableInputDevice(int deviceId)` in Android 16 (`framework.jar`). Because `InputManagerService` has already recorded the device ID in `mSuppressedBluetoothPointers`, it does not disable the device again, and the controller remains `Enabled: true`.

## Supported Controllers

- **Sony DualShock 4 v1** (`054c:05c4` / CUH-ZCT1)
- **Sony DualShock 4 v2** (`054c:09cc` / CUH-ZCT2)

## Compatibility Note

- Tested and verified on **Android 16 (SDK 36)** AOSP-based ROM (**Project Infinity X** on **Xiaomi 12T Pro / `diting`**) with **KernelSU Next**.
- The AIDL Binder transaction code (`4` for `enableInputDevice`) was extracted from Android 16 `IInputManager$Stub`. On other Android versions or heavily modified OEM ROMs (such as HyperOS or OneUI), the transaction code may differ.

## Installation

1. Download the latest flashable zip (`ds4_fix-v1.0.zip`) from the [Releases](https://github.com/DanyModz00/ds4-android16-bt-fix/releases) page.
2. Open **KernelSU Next** (or **Magisk**), go to **Modules** → **Install from storage**, and select `ds4_fix-v1.0.zip`.
3. Reboot your device.
4. Connect your DualShock 4 via Bluetooth — it will be re-enabled automatically within a fraction of a second. You can also tap **Action** on the module card in KernelSU Next to manually inspect and re-enable connected DualShock 4 devices.
