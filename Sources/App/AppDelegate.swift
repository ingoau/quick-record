import AppKit
import SwiftUI
import Core

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate, NSWindowDelegate {
    private let preferences = Preferences()
    private let monitor = ShortcutMonitor()
    private let recorder = Recorder()
    private lazy var hud = HUD()
    private let status = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
    private var settings: NSWindow?
    private var latest: URL?
    private var pendingPaste: Task<Void, Never>?
    private var currentClip: Clip?

    func applicationDidFinishLaunching(_ notification: Notification) {
        let menu = NSMenu()
        menu.delegate = self
        status.menu = menu
        updateIcon(recording: false)
        monitor.shortcut = preferences.shortcut
        preferences.onShortcutChange = { [weak self] shortcut in
            self?.monitor.shortcut = shortcut
            self?.updateIcon(recording: false)
        }
        preferences.onPermissionChange = { [weak self] in self?.monitor.start() }
        monitor.onAction = { [weak self] action in
            switch action {
            case .start, .startHandsFree: self?.begin(handsFree: action == .startHandsFree)
            case .finish: self?.finish()
            case .cancel: self?.cancelRecording()
            case .arm, .disarm: break
            }
        }
        monitor.start()
        for name in [NSWorkspace.willSleepNotification, NSWorkspace.sessionDidResignActiveNotification,
                     NSWorkspace.screensDidSleepNotification] {
            NSWorkspace.shared.notificationCenter.addObserver(self, selector: #selector(suspend),
                                                             name: name, object: nil)
        }
        if preferences.microphone != .authorized || !preferences.accessibility {
            showSettings()
        }
    }

    @objc private func suspend() {
        pendingPaste?.cancel()
        // Keep any audio already recorded, without pasting it on wake.
        if let url = try? recorder.stop() { latest = url }
        monitor.cancel()
        updateIcon(recording: false)
        hud.hide()
    }

    func applicationWillTerminate(_ notification: Notification) {
        pendingPaste?.cancel()
        _ = try? recorder.stop()
        // Resolve any outstanding promise while our data provider is still alive.
        if let clip = currentClip, !clip.wasRead, clip.changeCount == NSPasteboard.general.changeCount {
            _ = NSPasteboard.general.data(forType: .fileURL)
        }
    }

    private func updateIcon(recording: Bool) {
        let title = recording ? "Recording…" : "Quick Record – Hold \(preferences.shortcut.rawValue)"
        let icon = NSImage(systemSymbolName: recording ? "record.circle.fill" : "waveform",
                           accessibilityDescription: title)
        status.button?.image = icon
        status.button?.contentTintColor = recording ? .systemRed : nil
        status.button?.toolTip = title
    }

    func menuNeedsUpdate(_ menu: NSMenu) {
        menu.removeAllItems()
        menu.addItem(withTitle: "Hold \(preferences.shortcut.rawValue) to Record", action: nil, keyEquivalent: "")
        menu.addItem(.separator())
        if let latest, FileManager.default.fileExists(atPath: latest.path) {
            menu.addItem(withTitle: "Copy Last Recording", action: #selector(copyLast), keyEquivalent: "")
        }
        menu.addItem(withTitle: "Open Recordings", action: #selector(openFolder), keyEquivalent: "o")
        menu.addItem(withTitle: "Settings…", action: #selector(showSettings), keyEquivalent: ",")
        menu.addItem(.separator())
        menu.addItem(withTitle: "Quit Quick Record", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        for item in menu.items where item.action != nil {
            item.target = item.action == #selector(NSApplication.terminate(_:)) ? NSApp : self
        }
    }

    @objc private func openFolder() {
        let folder = preferences.folder
        if folder == Preferences.defaultFolder {
            try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        }
        if !NSWorkspace.shared.open(folder) {
            hud.notify("Choose an available recordings folder in Settings.", icon: "folder.badge.questionmark")
        }
    }

    @objc private func copyLast() {
        guard let latest else { return }
        pendingPaste?.cancel()
        let board = NSPasteboard.general
        board.clearContents()
        if board.setString(latest.absoluteString, forType: .fileURL) {
            hud.notify("Recording copied to clipboard")
        } else {
            hud.notify("Couldn’t copy recording", icon: "exclamationmark.triangle")
        }
    }

    @objc private func showSettings() {
        preferences.refresh()
        if settings == nil {
            let window = NSWindow(contentViewController: NSHostingController(rootView: SettingsView(preferences: preferences)))
            window.styleMask = [.titled, .closable, .miniaturizable]
            window.title = "Quick Record"
            window.isReleasedWhenClosed = false
            window.delegate = self
            window.center()
            settings = window
        }
        NSApp.activate(ignoringOtherApps: true)
        settings?.makeKeyAndOrderFront(nil)
    }

    func windowWillClose(_ notification: Notification) {
        settings = nil
    }

    private func begin(handsFree: Bool) {
        pendingPaste?.cancel()
        preferences.refresh()
        guard preferences.microphone == .authorized else {
            monitor.cancel()
            showSettings()
            hud.notify("Allow microphone access to record.", icon: "mic.slash")
            return
        }
        do {
            let store = RecordingStore(folder: preferences.folder, fallback: Preferences.defaultFolder)
            let audio = try recorder.start(in: store)
            updateIcon(recording: true)
            hud.recording(audio, handsFree: handsFree)
        } catch {
            monitor.cancel()
            hud.notify("Can’t record. Check the microphone and save folder.", icon: "exclamationmark.triangle")
        }
    }

    private func cancelRecording() {
        if recorder.isRecording {
            _ = try? recorder.stop(discard: true)
            updateIcon(recording: false)
            hud.hide()
        }
    }

    private func finish() {
        guard recorder.isRecording else { return }
        let target = NSWorkspace.shared.frontmostApplication?.processIdentifier
        updateIcon(recording: false)
        hud.hide()
        do {
            guard let url = try recorder.stop() else { return }
            latest = url
            let clip = Clip(url)
            guard clip.write(to: .general) else {
                hud.notify("Recording saved. Couldn’t copy to clipboard.", icon: "folder")
                return
            }
            currentClip = clip
            let usedFallback = url.deletingLastPathComponent().standardizedFileURL != preferences.folder.standardizedFileURL
            pendingPaste = Task {
                var attempted = false
                if let target {
                    attempted = await Paste.attempt(pid: target, changeCount: clip.changeCount)
                }
                if attempted { try? await Task.sleep(for: .milliseconds(650)) }
                guard !Task.isCancelled else { return }
                if usedFallback {
                    let action = attempted && clip.wasRead ? "Saved" : "Copied and saved"
                    hud.notify("\(action) in ~/Music/Quick Record instead", icon: "folder")
                } else if NSPasteboard.general.changeCount != clip.changeCount {
                    hud.notify("Recording saved", icon: "folder")
                } else if !attempted || !clip.wasRead {
                    hud.notify("Recording copied to clipboard")
                }
            }
        } catch {
            hud.notify("No audio captured. Try holding a little longer.", icon: "mic.slash")
        }
    }
}
