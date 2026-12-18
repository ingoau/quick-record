import Testing
import Core

@Test func editableControlsOnly() {
    #expect(PasteTarget.acceptsPaste(role: "AXTextArea", subrole: nil, editable: false, enabled: true))
    #expect(PasteTarget.acceptsPaste(role: "AXGroup", subrole: nil, editable: true, enabled: true))
    #expect(!PasteTarget.acceptsPaste(role: "AXTextField", subrole: "AXSecureTextField", editable: true, enabled: true))
    #expect(!PasteTarget.acceptsPaste(role: "AXTextArea", subrole: nil, editable: true, enabled: false))
    #expect(!PasteTarget.acceptsPaste(role: "AXButton", subrole: nil, editable: false, enabled: true))
    #expect(!PasteTarget.acceptsPaste(role: nil, subrole: nil, editable: false, enabled: true))
}

@Test func matchesOrdinaryPasteInAnyLanguage() {
    #expect(PasteTarget.isPasteCommand(key: "V", modifiers: 0))
    #expect(!PasteTarget.isPasteCommand(key: "v", modifiers: 1))
    #expect(!PasteTarget.isPasteCommand(key: "C", modifiers: 0))
    #expect(!PasteTarget.isPasteCommand(key: nil, modifiers: nil))
}
