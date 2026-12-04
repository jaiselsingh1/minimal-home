import Foundation

struct AppEntry: Codable, Equatable, Identifiable {
    var id = UUID()
    var name: String
    var url: String

    /// A usable link has a scheme and parses as a URL.
    static func isValid(url: String) -> Bool {
        guard !url.contains(" "), let parsed = URL(string: url), let scheme = parsed.scheme else { return false }
        return !scheme.isEmpty
    }
}

struct AppListStore {
    /// How many apps fit on the home widget.
    static let widgetLimit = 6

    let fileURL: URL

    init(fileURL: URL = SharedContainer.directory.appending(path: "apps.json")) {
        self.fileURL = fileURL
    }

    func load() -> [AppEntry] {
        guard let data = try? Data(contentsOf: fileURL) else { return [] }
        return (try? JSONDecoder().decode([AppEntry].self, from: data)) ?? []
    }

    func save(_ apps: [AppEntry]) throws {
        try JSONEncoder().encode(apps).write(to: fileURL, options: .atomic)
    }
}
