import AppKit
import Carbon.HIToolbox
import Core

/// Offer a file only. A plain-text field should never get the path to the clip.
/// A pasteboard read is a useful signal, though macOS has no attachment receipt.
final class Clip: NSObject, NSPasteboardItemDataProvider {
    let url: URL
    private(set) var wasRead = false
    private(set) var changeCount = -1

    init(_ url: URL) {
        self.url = url
    }

    func write(to board: NSPasteboard) -> Bool {
        let item = NSPasteboardItem()
        guard item.setDataProvider(self, forTypes: [.fileURL]) else { return false }
        board.clearContents()
        guard board.writeObjects([item]) else { return false }
        changeCount = board.changeCount
        return true
    }

    func pasteboard(_ pasteboard: NSPasteboard?, item: NSPasteboardItem, provideDataForType type: NSPasteboard.PasteboardType) {
        wasRead = item.setString(url.absoluteString, forType: type)
    }
}

private extension AXUIElement {
    func attribute(_ name: String) -> CFTypeRef? {
        var result: CFTypeRef?
        guard AXUIElementCopyAttributeValue(self, name as CFString, &result) == .success else { return nil }
        return result
    }

    func element(_ name: String) -> AXUIElement? {
        guard let value = attribute(name), CFGetTypeID(value) == AXUIElementGetTypeID() else { return nil }
        return (value as! AXUIElement)
    }

    var children: [AXUIElement] {
        attribute(kAXChildrenAttribute) as? [AXUIElement] ?? []
    }

    func pasteRoute(in bundleID: String?) -> PasteTarget.Route? {
        PasteTarget.route(
            role: attribute(kAXRoleAttribute) as? String,
            subrole: attribute(kAXSubroleAttribute) as? String,
            editable: attribute("AXEditable") as? Bool == true,
            enabled: attribute(kAXEnabledAttribute) as? Bool != false,
            bundleID: bundleID,
            classes: bundleID == PasteTarget.t3BundleID ? attribute("AXDOMClassList") as? [String] ?? [] : []
        )
    }

    func pasteCommand() -> AXUIElement? {
        guard let bar = element(kAXMenuBarAttribute) else { return nil }
        for top in bar.children {
            guard let menu = top.children.first else { continue }
            for item in menu.children {
                guard let key = item.attribute(kAXMenuItemCmdCharAttribute) as? String,
                      PasteTarget.isPasteCommand(key: key, modifiers: item.attribute(kAXMenuItemCmdModifiersAttribute) as? Int)
                else { continue }
                return item.attribute(kAXEnabledAttribute) as? Bool == true ? item : nil
            }
        }
        return nil
    }
}

enum Paste {
    /// Run accessibility calls off the main thread. The receiving app may synchronously
    /// ask our main run loop for the promised file while handling its Paste command.
    static func attempt(pid: pid_t, changeCount: Int) async -> Bool {
        guard !Task.isCancelled, AXIsProcessTrusted(), pid != ProcessInfo.processInfo.processIdentifier else { return false }
        let bundleID = NSRunningApplication(processIdentifier: pid)?.bundleIdentifier
        let app = AXUIElementCreateApplication(pid)
        AXUIElementSetMessagingTimeout(app, 0.3)

        // Hands-free mode stops on key-down. Let the modifier go before invoking Paste.
        for _ in 0..<15 {
            if await modifiersReleased() { break }
            try? await Task.sleep(for: .milliseconds(50))
        }
        guard await modifiersReleased(), await stillCurrent(pid, changeCount) else { return false }

        // Electron can initially expose only the window, or no focused element at all.
        // Retry focus discovery, never the paste itself.
        if bundleID == PasteTarget.t3BundleID {
            try? await Task.sleep(for: .milliseconds(80))
            if app.element(kAXFocusedUIElementAttribute)?.pasteRoute(in: bundleID) == nil {
                AXUIElementSetAttributeValue(app, "AXManualAccessibility" as CFString, kCFBooleanTrue)
                for _ in 0..<5 {
                    guard await stillCurrent(pid, changeCount) else { return false }
                    try? await Task.sleep(for: .milliseconds(60))
                    if app.element(kAXFocusedUIElementAttribute)?.pasteRoute(in: bundleID) != nil { break }
                }
            }
        }

        guard let input = app.element(kAXFocusedUIElementAttribute),
              let route = input.pasteRoute(in: bundleID) else { return false }
        let paste = route == .menu ? app.pasteCommand() : nil
        guard let current = app.element(kAXFocusedUIElementAttribute), CFEqual(input, current),
              await stillCurrent(pid, changeCount), await modifiersReleased() else { return false }
        if route == .composer {
            // Route the shortcut directly to the composer’s process. This reaches
            // Electron's file-paste handler even when its menu is unavailable.
            guard let down = CGEvent(keyboardEventSource: nil, virtualKey: CGKeyCode(kVK_ANSI_V), keyDown: true),
                  let up = CGEvent(keyboardEventSource: nil, virtualKey: CGKeyCode(kVK_ANSI_V), keyDown: false) else { return false }
            for event in [down, up] {
                event.flags = .maskCommand
                event.postToPid(pid)
            }
            return true
        }
        guard let paste else { return false }
        return AXUIElementPerformAction(paste, kAXPressAction as CFString) == .success
    }

    @MainActor private static func modifiersReleased() -> Bool {
        NSEvent.modifierFlags.intersection([.option, .command, .control, .shift, .function]).isEmpty
    }

    @MainActor private static func stillCurrent(_ pid: pid_t, _ changeCount: Int) -> Bool {
        !Task.isCancelled && NSWorkspace.shared.frontmostApplication?.processIdentifier == pid &&
        NSPasteboard.general.changeCount == changeCount
    }
}
