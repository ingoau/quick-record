import ApplicationServices

/// Restrict automatic paste to an editable, non-password control.
public enum PasteTarget {
    public static let t3BundleID = "com.t3tools.t3code"

    public enum Route { case menu, composer }

    public static func route(role: String?, subrole: String?, editable: Bool, enabled: Bool,
                             bundleID: String?, classes: [String]) -> Route? {
        guard enabled, subrole != kAXSecureTextFieldSubrole else { return nil }
        // An Electron contenteditable can appear as a group while the AX tree loads.
        if bundleID == t3BundleID, classes.contains("composer-tiptap") { return .composer }
        if editable || role == kAXTextAreaRole || role == kAXTextFieldRole || role == kAXComboBoxRole {
            return .menu
        }
        return nil
    }

    public static func isPasteCommand(key: String?, modifiers: Int?) -> Bool {
        // In AXMenuItemCmdModifiers, zero means Command alone.
        key?.lowercased() == "v" && modifiers == 0
    }
}
