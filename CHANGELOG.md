# Changelog

## v1.0
- Initial release.
- Added event-driven `inotifyd` watcher on `/dev/input` for zero idle CPU overhead.
- Automatically re-enables Sony DualShock 4 (`054c:05c4` and `054c:09cc`) via `IInputManager.enableInputDevice` (Binder transaction `4` on Android 16 / SDK 36).
- Added KernelSU Next `action.sh` support for manual status check and re-enable.
