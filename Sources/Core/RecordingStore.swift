import Foundation

public struct RecordingStore {
    public let folder: URL
    public let fallback: URL

    public init(folder: URL, fallback: URL) {
        self.folder = folder
        self.fallback = fallback
    }

    public func newFile(now: Date = Date()) throws -> URL {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd HH.mm.ss.SSS"
        let name = "Recording \(formatter.string(from: now)).m4a"
        let manager = FileManager.default
        // Never recreate a missing custom directory (it could be on an offline volume).
        if folder != fallback && manager.isWritableFile(atPath: folder.path),
           (try? folder.resourceValues(forKeys: [.isDirectoryKey]))?.isDirectory == true {
            return uniqueURL(in: folder, name: name)
        }
        try manager.createDirectory(at: fallback, withIntermediateDirectories: true)
        return uniqueURL(in: fallback, name: name)
    }

    private func uniqueURL(in folder: URL, name: String) -> URL {
        let file = folder.appendingPathComponent(name)
        if !FileManager.default.fileExists(atPath: file.path) { return file }
        return folder.appendingPathComponent("Recording \(UUID().uuidString).m4a")
    }
}
