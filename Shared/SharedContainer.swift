import Foundation

/// Storage shared by the app and its widgets.
enum SharedContainer {
    static let groupID = "group.dev.minimalhome.j4cda"

    static let defaults: UserDefaults = UserDefaults(suiteName: groupID) ?? .standard

    /// The App Group folder; falls back to a private folder when the group is
    /// unavailable (unit tests, or a signing setup without App Groups).
    static let directory: URL = {
        if let url = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: groupID) {
            return url
        }
        let fallback = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        try? FileManager.default.createDirectory(at: fallback, withIntermediateDirectories: true)
        return fallback
    }()

    static var isShared: Bool {
        FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: groupID) != nil
    }

    /// True in the widget extension, false in the app.
    static var isExtension: Bool { Bundle.main.bundlePath.hasSuffix(".appex") }
}

/// How tapping an app name on the widget reaches the other app.
enum LaunchMode: String, CaseIterable, Codable {
    /// A button that asks iOS to open the link. The default: in testing it
    /// opened the other app with no stop in Minimal Home. Needs iOS 18; on
    /// earlier versions the widget uses `relay`.
    case intent
    /// Through Minimal Home, which then opens the other app. Always works,
    /// and can say so when the app cannot be opened.
    case relay

    var label: String {
        switch self {
        case .intent: "Directly"
        case .relay: "Through Minimal Home"
        }
    }
}

enum Settings {
    static var theme: ThemeChoice {
        get { SharedContainer.defaults.string(forKey: "theme").flatMap(ThemeChoice.init) ?? .system }
        set { SharedContainer.defaults.set(newValue.rawValue, forKey: "theme") }
    }

    static var launchMode: LaunchMode {
        get { SharedContainer.defaults.string(forKey: "launchMode").flatMap(LaunchMode.init) ?? .intent }
        set { SharedContainer.defaults.set(newValue.rawValue, forKey: "launchMode") }
    }
}
