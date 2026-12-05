import AppIntents
import SwiftUI
import WidgetKit

struct TodoEntry: TimelineEntry {
    let date: Date
    var snapshot: TodoSnapshot
    var mode: LaunchMode
    var theme: ThemeChoice
    var noteLink: String?

    static func current(refreshing: Bool) -> TodoEntry {
        let snapshot = refreshing ? TodoSnapshot.refresh(reportAccessProblems: false) : TodoSnapshot.load()
        let link = VaultAccess.vaultName.map { LaunchURL.obsidianNote(vault: $0, path: VaultAccess.notePath).absoluteString }
        return TodoEntry(date: Date(), snapshot: snapshot, mode: Settings.launchMode, theme: Settings.theme, noteLink: link)
    }

    static let sample = TodoEntry(
        date: Date(),
        snapshot: TodoSnapshot(items: ["Buy milk", "Email advisor", "Book flights"].enumerated().map {
            TodoItem(line: $0.offset, text: $0.element, done: false)
        }),
        mode: .relay, theme: .system, noteLink: nil)
}

struct TodoProvider: TimelineProvider {
    func placeholder(in context: Context) -> TodoEntry { .sample }

    func getSnapshot(in context: Context, completion: @escaping (TodoEntry) -> Void) {
        completion(context.isPreview ? .sample : .current(refreshing: false))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<TodoEntry>) -> Void) {
        let entry = TodoEntry.current(refreshing: true)
        completion(Timeline(entries: [entry], policy: .after(Date().addingTimeInterval(15 * 60))))
    }
}

struct TodoWidgetView: View {
    let entry: TodoEntry
    @Environment(\.colorScheme) private var scheme
    @Environment(\.widgetRenderingMode) private var renderingMode

    private var palette: Palette { Theme.widgetPalette(entry.theme, scheme: scheme, mode: renderingMode) }
    private var items: [TodoItem] { entry.snapshot.items }
    private var hidden: Int { max(0, items.count - TodoSnapshot.widgetLimit) }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            header
            Rectangle()
                .fill(palette.hairline)
                .frame(height: 1)
                .padding(.top, 5)
                .padding(.bottom, 6)
            if let problem = entry.snapshot.problem {
                note(problem)
            } else if items.isEmpty {
                note("Nothing to do")
            } else {
                ForEach(items.prefix(TodoSnapshot.widgetLimit)) { item in
                    row(item)
                }
            }
            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        // With a problem showing, a tap opens Minimal Home so it can be fixed.
        .widgetURL(entry.snapshot.problem == nil ? entry.noteLink.map { LaunchURL.relay(for: $0) } : nil)
        .themedWidgetBackground(palette)
    }

    private var header: some View {
        HStack(spacing: 0) {
            let title = Text(hidden > 0 ? "To-do · \(hidden) more" : "To-do")
                .font(Theme.small)
                .foregroundStyle(palette.muted)
                .frame(maxWidth: .infinity, alignment: .leading)
                .contentShape(Rectangle())
            if let link = entry.noteLink, entry.snapshot.problem == nil {
                OpenLink(link: link, mode: entry.mode) { title }
            } else {
                title
            }
            Link(destination: LaunchURL.quickAdd) {
                Text("+")
                    .font(.system(size: 22, weight: .regular))
                    .foregroundStyle(palette.muted)
                    .frame(width: 44, height: 20, alignment: .trailing)
                    .contentShape(Rectangle())
            }
        }
    }

    private func note(_ text: String) -> some View {
        Text(text)
            .font(Theme.small)
            .foregroundStyle(palette.muted)
            .padding(.top, 2)
    }

    private func row(_ item: TodoItem) -> some View {
        HStack(spacing: 2) {
            Button(intent: ToggleTodoIntent(line: item.line, text: item.text)) {
                Image(systemName: "circle")
                    .font(.system(size: 14, weight: .regular))
                    .foregroundStyle(palette.muted)
                    .frame(width: 28, height: 25, alignment: .leading)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            Text(item.text)
                .font(.system(size: 16, weight: .regular))
                .foregroundStyle(palette.text)
                .lineLimit(1)
        }
    }
}

struct TodoWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "TodoWidget", provider: TodoProvider()) { entry in
            TodoWidgetView(entry: entry)
        }
        .configurationDisplayName("To-do")
        .description("Open items from your Obsidian to-do note.")
        .supportedFamilies([.systemMedium])
    }
}
