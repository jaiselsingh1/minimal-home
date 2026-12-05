import Foundation

/// Careful reading and writing of one note file that other apps (Obsidian,
/// its sync, iCloud) also touch.
enum NoteFile {
    /// One change at a time within this process; file coordination covers
    /// other processes.
    private static let lock = NSLock()

    /// The note's text, or nil when there is no note. Never creates one.
    static func read(_ url: URL) throws -> String? {
        guard FileManager.default.fileExists(atPath: url.path) else {
            try refuseIfNotDownloaded(url)
            return nil
        }
        var result: Result<String, Error> = .failure(VaultError.accessDenied)
        var coordinationError: NSError?
        NSFileCoordinator().coordinate(readingItemAt: url, options: [], error: &coordinationError) { actual in
            result = Result { try decode(Data(contentsOf: actual)) }
        }
        if let coordinationError { throw coordinationError }
        return try result.get()
    }

    /// Reads the note, hands the text to `transform`, and writes what comes
    /// back, as one step no other writer can get in between. A missing note
    /// reads as empty and is created by the write. Returning nil, or the same
    /// text for a note that exists, writes nothing. Returns whether it wrote.
    @discardableResult
    static func update(_ url: URL, _ transform: (String) -> String?) throws -> Bool {
        lock.lock()
        defer { lock.unlock() }
        if !FileManager.default.fileExists(atPath: url.path) { try refuseIfNotDownloaded(url) }
        var result: Result<Bool, Error> = .failure(VaultError.accessDenied)
        var coordinationError: NSError?
        NSFileCoordinator().coordinate(writingItemAt: url, options: [], error: &coordinationError) { actual in
            result = Result {
                let present = FileManager.default.fileExists(atPath: actual.path)
                let current = present ? try decode(Data(contentsOf: actual)) : ""
                guard let updated = transform(current), updated != current || !present else { return false }
                if !present {
                    try FileManager.default.createDirectory(at: actual.deletingLastPathComponent(), withIntermediateDirectories: true)
                }
                let data = Data(updated.utf8)
                do {
                    try data.write(to: actual, options: .atomic)
                } catch {
                    // Some file providers refuse the temporary file an atomic write needs.
                    try data.write(to: actual)
                }
                return true
            }
        }
        if let coordinationError { throw coordinationError }
        return try result.get()
    }

    /// Text that is not valid UTF-8 is refused rather than read with
    /// replacement characters, which a later write would save into the note.
    private static func decode(_ data: Data) throws -> String {
        guard let text = String(data: data, encoding: .utf8) else { throw VaultError.io("The note is not plain text.") }
        return text
    }

    /// iCloud can leave a `.name.icloud` stand-in for a file it has not
    /// downloaded. That is not a missing note, so nothing may be created.
    private static func refuseIfNotDownloaded(_ url: URL) throws {
        let placeholder = url.deletingLastPathComponent().appending(path: ".\(url.lastPathComponent).icloud")
        guard FileManager.default.fileExists(atPath: placeholder.path) else { return }
        try? FileManager.default.startDownloadingUbiquitousItem(at: url)
        throw VaultError.notDownloaded
    }
}
