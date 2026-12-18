import SwiftUI
import AVFoundation

@MainActor @Observable
final class Preferences {
    static let defaultFolder = FileManager.default.urls(for: .musicDirectory, in: .userDomainMask)[0]
        .appendingPathComponent("Quick Record", isDirectory: true)

    var shortcut = Shortcut(rawValue: UserDefaults.standard.string(forKey: "shortcut") ?? "") ?? .rightOption {
        didSet {
            UserDefaults.standard.set(shortcut.rawValue, forKey: "shortcut")
            onShortcutChange?(shortcut)
        }
    }

    var folder = UserDefaults.standard.url(forKey: "folder") ?? defaultFolder {
        didSet { UserDefaults.standard.set(folder, forKey: "folder") }
    }

    var microphone = AVCaptureDevice.authorizationStatus(for: .audio)
    var accessibility = AXIsProcessTrusted()
    var onShortcutChange: ((Shortcut) -> Void)?
    var onPermissionChange: (() -> Void)?

    func refresh() {
        microphone = AVCaptureDevice.authorizationStatus(for: .audio)
        let trusted = AXIsProcessTrusted()
        if accessibility != trusted {
            accessibility = trusted
            onPermissionChange?()
        }
    }

    func requestMicrophone() {
        if microphone == .notDetermined {
            Task {
                _ = await AVCaptureDevice.requestAccess(for: .audio)
                refresh()
            }
        } else {
            openPrivacy("Microphone")
        }
    }

    func requestAccessibility() {
        let options = ["AXTrustedCheckOptionPrompt": true] as CFDictionary
        _ = AXIsProcessTrustedWithOptions(options)
        openPrivacy("Accessibility")
    }

    private func openPrivacy(_ pane: String) {
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_\(pane)") {
            NSWorkspace.shared.open(url)
        }
    }

    func chooseFolder() {
        let panel = NSOpenPanel()
        panel.directoryURL = folder
        panel.canChooseDirectories = true
        panel.canChooseFiles = false
        panel.canCreateDirectories = true
        panel.prompt = "Choose"
        if panel.runModal() == .OK, let url = panel.url {
            folder = url
        }
    }
}

struct SettingsView: View {
    @Bindable var preferences: Preferences

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 13) {
                Image(nsImage: NSApp.applicationIconImage)
                    .resizable()
                    .frame(width: 60, height: 60)
                VStack(alignment: .leading, spacing: 3) {
                    Text("Quick Record").font(.title2.bold())
                    Text("Hold to record. Release to paste the audio file.")
                        .foregroundStyle(.secondary)
                }
            }
            .padding(.horizontal, 20).padding(.top, 12)
            Form {
                Section {
                    Picker(selection: $preferences.shortcut) {
                        ForEach(Shortcut.allCases, id: \.self) { key in
                            Text(key.rawValue).tag(key)
                        }
                    } label: {
                        Label("Hold to record", systemImage: "keyboard")
                    }
                    LabeledContent {
                        Menu {
                            Button("Choose Folder…", action: preferences.chooseFolder)
                            Button("Use Default Folder") {
                                preferences.folder = Preferences.defaultFolder
                            }
                        } label: {
                            Label(preferences.folder.lastPathComponent, systemImage: "folder.fill")
                                .lineLimit(1).truncationMode(.middle)
                        }
                        .fixedSize(horizontal: false, vertical: true)
                        .frame(maxWidth: 196)
                        .help(preferences.folder.path)
                    } label: {
                        Label("Save recordings to", systemImage: "folder")
                    }
                } footer: {
                    if preferences.shortcut == .function {
                        Text("If Globe opens another app, choose “Do Nothing” for the Globe key in Keyboard settings.")
                    } else {
                        Text("Press Esc while recording to discard the clip.")
                    }
                }
                Section {
                    permission("Microphone", symbol: "mic", detail: "Record audio on this Mac.",
                               granted: preferences.microphone == .authorized,
                               action: preferences.requestMicrophone)
                    permission("Accessibility", symbol: "accessibility", detail: "Listen for the shortcut and paste into other apps.",
                               granted: preferences.accessibility,
                               action: preferences.requestAccessibility)
                } header: {
                    Text("Permissions")
                } footer: {
                    Text("If an app can’t paste audio, the recording stays on your clipboard.")
                }
            }
            .formStyle(.grouped)
            .scrollDisabled(true)
        }
        .frame(width: 460, height: 416)
        .task {
            while !Task.isCancelled {
                preferences.refresh()
                try? await Task.sleep(for: .seconds(1))
            }
        }
    }

    private func permission(_ title: String, symbol: String, detail: String,
                            granted: Bool, action: @escaping () -> Void) -> some View {
        HStack(spacing: 10) {
            Image(systemName: symbol).frame(width: 18)
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                Text(detail).font(.caption).foregroundStyle(.secondary)
            }
            Spacer()
            if granted {
                Image(systemName: "checkmark.circle.fill")
                    .foregroundStyle(.green).accessibilityLabel("Allowed")
            } else {
                Button("Allow…", action: action)
            }
        }
    }
}
