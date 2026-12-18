import Foundation
import Testing
import Core

@Test func filesAreLocalAndUnique() throws {
    let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
    defer { try? FileManager.default.removeItem(at: folder) }
    let store = RecordingStore(folder: folder, fallback: folder)
    let now = Date()
    let file = try store.newFile(now: now)
    #expect(file.deletingLastPathComponent() == folder)
    #expect(file.pathExtension == "m4a")
    try Data([1]).write(to: file)
    #expect(try store.newFile(now: now) != file)
}

@Test func missingDestinationFallsBack() throws {
    let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
    defer { try? FileManager.default.removeItem(at: root) }
    let folder = root.appendingPathComponent("custom", isDirectory: true)
    let fallback = root.appendingPathComponent("default", isDirectory: true)
    let store = RecordingStore(folder: folder, fallback: fallback)
    #expect(try store.newFile().deletingLastPathComponent() == fallback)
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: false)
    #expect(try store.newFile().deletingLastPathComponent() == folder)
}
