import Testing
import Core

private func route(role: String?, subrole: String? = nil, editable: Bool = false,
                   enabled: Bool = true, bundleID: String? = nil, classes: [String] = []) -> PasteTarget.Route? {
    PasteTarget.route(role: role, subrole: subrole, editable: editable, enabled: enabled,
                      bundleID: bundleID, classes: classes)
}

@Test func editableControlsOnly() {
    #expect(route(role: "AXTextArea") == .menu)
    #expect(route(role: "AXGroup", editable: true) == .menu)
    #expect(route(role: "AXTextField", subrole: "AXSecureTextField", editable: true) == nil)
    #expect(route(role: "AXTextArea", enabled: false) == nil)
    #expect(route(role: "AXButton") == nil)
    #expect(route(role: nil) == nil)
}

@Test func directPasteIsLimitedToTheT3Composer() {
    let classes = ["tiptap", "ProseMirror", "composer-tiptap"]
    let t3 = "com.t3tools.t3code"
    #expect(route(role: "AXTextArea", bundleID: t3, classes: classes) == .composer)
    #expect(route(role: "AXGroup", bundleID: t3, classes: classes) == .composer)
    #expect(route(role: "AXGroup", bundleID: "another.app", classes: classes) == nil)
    #expect(route(role: "AXTextArea", bundleID: t3) == .menu)
    #expect(route(role: "AXTextArea", enabled: false, bundleID: t3, classes: classes) == nil)
    #expect(route(role: "AXTextField", subrole: "AXSecureTextField", bundleID: t3, classes: classes) == nil)
}

@Test func matchesOrdinaryPasteInAnyLanguage() {
    #expect(PasteTarget.isPasteCommand(key: "V", modifiers: 0))
    #expect(!PasteTarget.isPasteCommand(key: "v", modifiers: 1))
    #expect(!PasteTarget.isPasteCommand(key: "C", modifiers: 0))
    #expect(!PasteTarget.isPasteCommand(key: nil, modifiers: nil))
}
