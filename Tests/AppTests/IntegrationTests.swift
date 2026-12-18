import AppKit
import IOKit.hidsystem
import Testing
@testable import QuickRecord

@MainActor @Test func clipboardSuppliesFileOnly() throws {
    let board = NSPasteboard.withUniqueName()
    defer { board.releaseGlobally() }
    let url = FileManager.default.temporaryDirectory.appendingPathComponent("Voice clip #1.m4a")
    let clip = Clip(url)
    #expect(clip.write(to: board))
    #expect(clip.changeCount == board.changeCount)
    #expect(!clip.wasRead)
    #expect(board.string(forType: .string) == nil)
    let files = board.readObjects(forClasses: [NSURL.self], options: [.urlReadingFileURLsOnly: true]) as? [URL]
    #expect(files == [url])
    #expect(clip.wasRead)
    board.clearContents()
    #expect(clip.changeCount != board.changeCount)
}

@Test func shortcutSeparatesSidesAndChords() {
    let right = NSEvent.ModifierFlags(rawValue: UInt(NX_DEVICERALTKEYMASK)).union(.option)
    #expect(Shortcut.rightOption.isHeld(right))
    #expect(!Shortcut.leftOption.isHeld(right))
    #expect(Shortcut.rightOption.isAlone(right))
    #expect(!Shortcut.rightOption.isAlone(right.union(.command)))
    #expect(Shortcut.function.isHeld(.function))
    #expect(!Shortcut.function.isHeld(right))
}
