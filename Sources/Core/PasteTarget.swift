import ApplicationServices

/// Restrict automatic paste to an editable, non-password control.
public struct PasteTarget {
    public static func acceptsPaste(role: String?, subrole: String?, editable: Bool, enabled: Bool) -> Bool {
        guard enabled, subrole != kAXSecureTextFieldSubrole else { return false }
        return editable || role == kAXTextAreaRole || role == kAXTextFieldRole || role == kAXComboBoxRole
    }

    public static func isPasteCommand(key: String?, modifiers: Int?) -> Bool {
        // In AXMenuItemCmdModifiers, zero means Command alone.
        key?.lowercased() == "v" && modifiers == 0
    }
}
