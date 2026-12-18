# Quick Record

Hold **Right Option** until the meter appears, speak, then release to paste an M4A file. If the app can’t accept the clip, it stays on your clipboard. Press **Esc** while recording to discard it.

On macOS 14 or later, drag Quick Record to Applications and open it. Allow **Microphone** and **Accessibility** in Settings. Downloaded builds are ad hoc signed and may require **Open Anyway** in System Settings → Privacy & Security.

Use the waveform menu to change the key or save folder. Recordings stay on your Mac in `~/Music/Quick Record` by default.

## Build

With Xcode 16 or later, run `swift test` and `./scripts/build.sh`. The universal app and DMG land in `dist/`. Pushing a new tag (e.g. `v1.0.0`) publishes the DMG on GitHub Releases.
