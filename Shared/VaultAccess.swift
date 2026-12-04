import Foundation

enum VaultError: Error, Equatable {
    case notConnected
    case accessDenied
    case io(String)
}

/// Reads and writes the to-do note inside the Obsidian vault folder the user chose.
enum VaultAccess {
    private static let bookmarkKey = "vaultBookmark"
    private static let nameKey = "vaultName"
    private static let pathKey = "notePath"
    static let defaultNotePath = "To-do.md"

    static var isConnected: Bool { SharedContainer.defaults.data(forKey: bookmarkKey) != nil }

    /// Folder name, which is also the vault name Obsidian links use.
    static var vaultName: String? { SharedContainer.defaults.string(forKey: nameKey) }

    static var notePath: String {
        get {
            let stored = SharedContainer.defaults.string(forKey: pathKey)?.trimmingCharacters(in: .whitespaces) ?? ""
            return stored.isEmpty ? defaultNotePath : stored
        }
        set { SharedContainer.defaults.set(newValue, forKey: pathKey) }
    }

    static func connect(folder: URL) throws {
        let scoped = folder.startAccessingSecurityScopedResource()
        defer { if scoped { folder.stopAccessingSecurityScopedResource() } }
        do {
            let bookmark = try folder.bookmarkData()
            SharedContainer.defaults.set(bookmark, forKey: bookmarkKey)
            SharedContainer.defaults.set(folder.lastPathComponent, forKey: nameKey)
        } catch {
            throw VaultError.io(error.localizedDescription)
        }
    }

    static func disconnect() {
        SharedContainer.defaults.removeObject(forKey: bookmarkKey)
        SharedContainer.defaults.removeObject(forKey: nameKey)
    }

    /// The note's text. Creates an empty note when it does not exist yet.
    static func readNote() throws -> String {
        try withNote { url in
            if !FileManager.default.fileExists(atPath: url.path) {
                try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
                try Data().write(to: url)
                return ""
            }
            var result: Result<String, Error> = .failure(VaultError.accessDenied)
            var coordinationError: NSError?
            NSFileCoordinator().coordinate(readingItemAt: url, options: [], error: &coordinationError) { actual in
                result = Result { String(decoding: try Data(contentsOf: actual), as: UTF8.self) }
            }
            if let coordinationError { throw coordinationError }
            return try result.get()
        }
    }

    static func writeNote(_ text: String) throws {
        try withNote { url in
            var result: Result<Void, Error> = .failure(VaultError.accessDenied)
            var coordinationError: NSError?
            NSFileCoordinator().coordinate(writingItemAt: url, options: [], error: &coordinationError) { actual in
                result = Result {
                    let data = Data(text.utf8)
                    do {
                        try data.write(to: actual, options: .atomic)
                    } catch {
                        // Some file providers refuse the temporary file an atomic write needs.
                        try data.write(to: actual)
                    }
                }
            }
            if let coordinationError { throw coordinationError }
            try result.get()
        }
    }

    private static func withNote<T>(_ body: (URL) throws -> T) throws -> T {
        guard let bookmark = SharedContainer.defaults.data(forKey: bookmarkKey) else { throw VaultError.notConnected }
        var stale = false
        guard let folder = try? URL(resolvingBookmarkData: bookmark, bookmarkDataIsStale: &stale) else {
            throw VaultError.accessDenied
        }
        let scoped = folder.startAccessingSecurityScopedResource()
        defer { if scoped { folder.stopAccessingSecurityScopedResource() } }
        if stale, let fresh = try? folder.bookmarkData() {
            SharedContainer.defaults.set(fresh, forKey: bookmarkKey)
        }
        guard FileManager.default.fileExists(atPath: folder.path) else { throw VaultError.accessDenied }
        let note = notePath.split(separator: "/").reduce(folder) { $0.appending(path: String($1)) }
        do {
            return try body(note)
        } catch let error as VaultError {
            throw error
        } catch {
            throw VaultError.io(error.localizedDescription)
        }
    }
}
