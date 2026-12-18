# Quick Record

Hold **Right Option** until the meter appears, speak, then release to paste an M4A file. For hands-free recording, double-press the key and press it once more to stop and paste. **Esc** discards the clip. If an app can’t accept audio, the file stays on your clipboard.

On macOS 14 or later, drag Quick Record to Applications and open it. Allow **Microphone** and **Accessibility** in Settings. Downloaded builds are ad hoc signed and may require **Open Anyway** in System Settings → Privacy & Security.

Use the waveform menu to change the key, choose a folder or enable **Launch at Login**. Recordings stay on your Mac in `~/Music/Quick Record` by default.

## Build

With Xcode 16 or later, run `swift test` and `./scripts/build.sh`. The universal app and DMG land in `dist/`. Pushing a new tag (e.g. `v1.0.0`) publishes the DMG on GitHub Releases.
