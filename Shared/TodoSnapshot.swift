import Foundation
import WidgetKit

/// The to-do items the widget shows, cached where the widget can always read them.
struct TodoSnapshot: Codable {
    static let widgetLimit = 4
    static let reconnectMessage = "Open app to reconnect vault"
    static let connectMessage = "Open app to choose your vault"
    static let downloadMessage = "Note isn't downloaded yet"

    /// What to show when the note could not be reached. The widget keeps
    /// quiet about access problems: it may simply not be allowed to open the
    /// vault itself, and the app will say so if something is really wrong.
    static func problem(for error: Error, inApp: Bool) -> String? {
        switch error as? VaultError {
        case .notConnected: connectMessage
        case .notDownloaded: inApp ? downloadMessage : nil
        default: inApp ? reconnectMessage : nil
        }
    }

    /// Unchecked items, in note order.
    var items: [TodoItem] = []
    var updated = Date.distantPast
    var problem: String?

    private static var fileURL: URL { SharedContainer.directory.appending(path: "todo-snapshot.json") }

    static func load() -> TodoSnapshot {
        guard let data = try? Data(contentsOf: fileURL),
              let snapshot = try? JSONDecoder().decode(TodoSnapshot.self, from: data)
        else { return TodoSnapshot(problem: VaultAccess.isConnected ? nil : connectMessage) }
        return snapshot
    }

    func save() {
        try? JSONEncoder().encode(self).write(to: Self.fileURL, options: .atomic)
    }

    /// Re-reads the note and saves the result. When the note cannot be read
    /// the old items are kept, and nothing is saved unless there is a problem
    /// to report. `reportAccessProblems` is false in the widget.
    @discardableResult
    static func refresh(reportAccessProblems: Bool = true) -> TodoSnapshot {
        var snapshot = load()
        do {
            let note = try VaultAccess.readNote()
            let open = TodoParser.parse(note).filter { !$0.done }
            snapshot.items = hiding(pending: PendingTicks.all, from: open)
            snapshot.updated = Date()
            snapshot.problem = nil
        } catch VaultError.notConnected {
            snapshot.items = []
            snapshot.problem = connectMessage
        } catch {
            guard let problem = problem(for: error, inApp: reportAccessProblems) else { return snapshot }
            snapshot.problem = problem
        }
        snapshot.save()
        return snapshot
    }

    /// Drops one item per pending tick, so a tick that could not be written
    /// yet still disappears from the widget.
    static func hiding(pending: [String], from items: [TodoItem]) -> [TodoItem] {
        var remaining = items
        for text in pending {
            if let index = remaining.firstIndex(where: { $0.text == text }) {
                remaining.remove(at: index)
            }
        }
        return remaining
    }
}

/// Ticks made while the vault could not be written. The app applies them the
/// next time it runs.
enum PendingTicks {
    private static let key = "pendingTicks"

    static var all: [String] {
        get { SharedContainer.defaults.stringArray(forKey: key) ?? [] }
        set { SharedContainer.defaults.set(newValue, forKey: key) }
    }

    /// The note with each queued item ticked once, or nil when that changes nothing.
    static func apply(_ pending: [String], to note: String) -> String? {
        var updated = note
        for text in pending {
            updated = TodoParser.tick(updated, line: -1, text: text) ?? updated
        }
        return updated == note ? nil : updated
    }

    /// The queue without the entries just applied, keeping any added meanwhile.
    static func removing(_ applied: [String], from queue: [String]) -> [String] {
        var remaining = queue
        for text in applied {
            if let index = remaining.firstIndex(of: text) { remaining.remove(at: index) }
        }
        return remaining
    }
}

enum TodoActions {
    /// Marks an item done in the note, or queues the tick when the note
    /// cannot be written from the current process.
    static func tick(line: Int, text: String) {
        do {
            try VaultAccess.updateNote { TodoParser.tick($0, line: line, text: text) }
            TodoSnapshot.refresh()
        } catch {
            PendingTicks.all.append(text)
            var snapshot = TodoSnapshot.load()
            if let index = snapshot.items.firstIndex(where: { $0.text == text }) {
                snapshot.items.remove(at: index)
            }
            // In the app a failed write is a real problem worth showing; the
            // widget's own process may just not be allowed into the vault.
            if let problem = TodoSnapshot.problem(for: error, inApp: !SharedContainer.isExtension) {
                snapshot.problem = problem
            }
            snapshot.save()
        }
        WidgetCenter.shared.reloadAllTimelines()
    }

    /// Writes any queued ticks. Leaves the queue alone when the vault is unreachable.
    static func applyPending() {
        let pending = PendingTicks.all
        guard !pending.isEmpty else { return }
        do {
            try VaultAccess.updateNote { PendingTicks.apply(pending, to: $0) }
            PendingTicks.all = PendingTicks.removing(pending, from: PendingTicks.all)
        } catch {}
    }

    static func add(_ text: String) throws {
        try VaultAccess.updateNote { TodoParser.append($0, text: text) }
        TodoSnapshot.refresh()
        WidgetCenter.shared.reloadAllTimelines()
    }
}
