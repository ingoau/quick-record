import AppKit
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

    var isInput: Bool {
        PasteTarget.acceptsPaste(
            role: attribute(kAXRoleAttribute) as? String,
            subrole: attribute(kAXSubroleAttribute) as? String,
            editable: attribute("AXEditable") as? Bool == true,
            enabled: attribute(kAXEnabledAttribute) as? Bool != false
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
        let app = AXUIElementCreateApplication(pid)
        AXUIElementSetMessagingTimeout(app, 0.3)
        guard let input = app.element(kAXFocusedUIElementAttribute), input.isInput,
              let paste = app.pasteCommand(),
              let current = app.element(kAXFocusedUIElementAttribute), CFEqual(input, current),
              await MainActor.run(body: {
                  !Task.isCancelled && NSWorkspace.shared.frontmostApplication?.processIdentifier == pid &&
                  NSPasteboard.general.changeCount == changeCount
              })
        else { return false }
        return AXUIElementPerformAction(paste, kAXPressAction as CFString) == .success
    }
}
