import Foundation
import WidgetKit

/// The to-do items the widget shows, cached where the widget can always read them.
struct TodoSnapshot: Codable {
    static let widgetLimit = 4
    static let reconnectMessage = "Open app to reconnect vault"
    static let connectMessage = "Open app to choose your vault"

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
    /// the old items are kept. `reportAccessProblems` is false in the widget,
    /// which may simply not be allowed to open the vault itself.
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
            if reportAccessProblems { snapshot.problem = reconnectMessage }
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
}

enum TodoActions {
    /// Marks an item done in the note, or queues the tick when the note
    /// cannot be written from the current process.
    static func tick(line: Int, text: String) {
        do {
            let note = try VaultAccess.readNote()
            if let updated = TodoParser.tick(note, line: line, text: text) {
                try VaultAccess.writeNote(updated)
            }
            TodoSnapshot.refresh()
        } catch {
            PendingTicks.all.append(text)
            var snapshot = TodoSnapshot.load()
            if let index = snapshot.items.firstIndex(where: { $0.text == text }) {
                snapshot.items.remove(at: index)
            }
            snapshot.save()
        }
        WidgetCenter.shared.reloadAllTimelines()
    }

    /// Writes any queued ticks. Returns without changes when the vault is unreachable.
    static func applyPending() {
        let pending = PendingTicks.all
        guard !pending.isEmpty, var note = try? VaultAccess.readNote() else { return }
        for text in pending {
            note = TodoParser.tick(note, line: -1, text: text) ?? note
        }
        guard (try? VaultAccess.writeNote(note)) != nil else { return }
        PendingTicks.all = []
    }

    static func add(_ text: String) throws {
        let note = try VaultAccess.readNote()
        let updated = TodoParser.append(note, text: text)
        if updated != note { try VaultAccess.writeNote(updated) }
        TodoSnapshot.refresh()
        WidgetCenter.shared.reloadAllTimelines()
    }
}
