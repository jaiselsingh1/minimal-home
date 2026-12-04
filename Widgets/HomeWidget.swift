import SwiftUI
import WidgetKit

struct HomeEntry: TimelineEntry {
    let date: Date
    var apps: [AppEntry]
    var mode: LaunchMode
    var theme: ThemeChoice

    static func current(at date: Date = Date()) -> HomeEntry {
        HomeEntry(date: date, apps: AppListStore().load(), mode: Settings.launchMode, theme: Settings.theme)
    }

    static let sample = HomeEntry(
        date: Date(),
        apps: ["Messages", "Phone", "Music", "Maps", "Obsidian", "Camera"].map { AppEntry(name: $0, url: "minimalhome://") },
        mode: .relay, theme: .system)
}

struct HomeProvider: TimelineProvider {
    func placeholder(in context: Context) -> HomeEntry { .sample }

    func getSnapshot(in context: Context, completion: @escaping (HomeEntry) -> Void) {
        completion(context.isPreview ? .sample : .current())
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<HomeEntry>) -> Void) {
        // One entry now, then one at each of the next few midnights so the date line turns over.
        let calendar = Calendar.current
        let now = Date()
        var entries = [HomeEntry.current(at: now)]
        var day = calendar.startOfDay(for: now)
        for _ in 0..<3 {
            guard let next = calendar.date(byAdding: .day, value: 1, to: day) else { break }
            entries.append(.current(at: next))
            day = next
        }
        completion(Timeline(entries: entries, policy: .atEnd))
    }
}

struct HomeWidgetView: View {
    let entry: HomeEntry
    @Environment(\.colorScheme) private var scheme

    private var palette: Palette { Theme.palette(entry.theme, scheme: scheme) }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(entry.date, format: .dateTime.weekday(.abbreviated).day().month(.abbreviated))
                .font(Theme.small)
                .foregroundStyle(palette.muted)
            clock
                .font(Theme.time)
                .tracking(-0.5)
                .monospacedDigit()
                .foregroundStyle(palette.text)
                .padding(.bottom, 12)
            if entry.apps.isEmpty {
                Text("Add apps in Minimal Home")
                    .font(Theme.body)
                    .foregroundStyle(palette.muted)
            } else {
                ForEach(entry.apps.prefix(AppListStore.widgetLimit)) { app in
                    OpenLink(link: app.url, mode: entry.mode) {
                        Text(app.name)
                            .font(Theme.body)
                            .foregroundStyle(palette.text)
                            .lineLimit(1)
                            .padding(.vertical, Theme.rowSpacing / 2)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .contentShape(Rectangle())
                    }
                }
            }
            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .themedWidgetBackground(palette)
    }

    /// A clock that keeps itself current. Widgets cannot run code every
    /// minute, so this counts hours and minutes since midnight.
    @ViewBuilder private var clock: some View {
        if #available(iOS 18.0, *) {
            let midnight = Calendar.current.startOfDay(for: entry.date)
            Text(.currentDate, format: .stopwatch(startingAt: midnight, showsHours: true, maxFieldCount: 2, maxPrecision: .seconds(60)))
        } else {
            Text(entry.date, style: .time)
        }
    }
}

struct HomeWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "HomeWidget", provider: HomeProvider()) { entry in
            HomeWidgetView(entry: entry)
        }
        .configurationDisplayName("Home")
        .description("Date, time and your apps as plain text.")
        .supportedFamilies([.systemLarge])
    }
}
