import SwiftUI
import WidgetKit

struct HomeEntry: TimelineEntry {
    var date: Date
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
        let now = Date()
        // Read the app list and settings once, not once per minute.
        let base = HomeEntry.current(at: now)
        let entries = ClockTimeline.minutes(from: now).map { date -> HomeEntry in
            var entry = base
            entry.date = date
            return entry
        }
        completion(Timeline(entries: entries, policy: .after(ClockTimeline.reloadDate(from: now))))
    }
}

struct HomeWidgetView: View {
    let entry: HomeEntry
    @Environment(\.colorScheme) private var scheme
    @Environment(\.widgetRenderingMode) private var renderingMode

    private var palette: Palette { Theme.widgetPalette(entry.theme, scheme: scheme, mode: renderingMode) }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(entry.date, format: .dateTime.weekday(.abbreviated).day().month(.abbreviated))
                .font(Theme.small)
                .foregroundStyle(palette.muted)
            Text(entry.date, format: .dateTime.hour(.defaultDigits(amPM: .omitted)).minute())
                .font(Theme.time)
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
