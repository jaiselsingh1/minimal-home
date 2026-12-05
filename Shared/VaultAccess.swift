import Foundation

enum VaultError: Error, Equatable {
    case notConnected
    case accessDenied
    /// The note exists in iCloud but is not on this device yet.
    case notDownloaded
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

    /// Obsidian keeps its settings in a `.obsidian` folder at the top of every vault.
    static func looksLikeVault(_ folder: URL) -> Bool {
        let scoped = folder.startAccessingSecurityScopedResource()
        defer { if scoped { folder.stopAccessingSecurityScopedResource() } }
        var isDirectory: ObjCBool = false
        return FileManager.default.fileExists(atPath: folder.appending(path: ".obsidian").path, isDirectory: &isDirectory)
            && isDirectory.boolValue
    }

    static func disconnect() {
        SharedContainer.defaults.removeObject(forKey: bookmarkKey)
        SharedContainer.defaults.removeObject(forKey: nameKey)
    }

    /// The note's text; empty when there is no note yet. Never creates one.
    static func readNote() throws -> String {
        try withNote { try NoteFile.read($0) ?? "" }
    }

    /// Changes the note in one read-and-write step. See `NoteFile.update`.
    static func updateNote(_ transform: (String) -> String?) throws {
        try withNote { _ = try NoteFile.update($0, transform) }
    }

    /// Makes an empty note when there is none. Only the app does this, when
    /// the user picks a vault or a note path.
    static func createNoteIfMissing() throws {
        try withNote { _ = try NoteFile.update($0) { $0 } }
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
        // Obsidian links use the folder's name, which the user may have changed.
        if SharedContainer.defaults.string(forKey: nameKey) != folder.lastPathComponent {
            SharedContainer.defaults.set(folder.lastPathComponent, forKey: nameKey)
        }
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
