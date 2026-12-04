import AppIntents
import Foundation

/// Ticks a to-do from the widget. As a `LiveActivityIntent` it runs inside the
/// app's process, which is the one allowed to open the vault folder.
struct ToggleTodoIntent: LiveActivityIntent {
    static var title: LocalizedStringResource = "Complete to-do"
    static var isDiscoverable = false

    @Parameter(title: "Line") var line: Int
    @Parameter(title: "Text") var text: String

    init() {}

    init(line: Int, text: String) {
        self.line = line
        self.text = text
    }

    func perform() async throws -> some IntentResult {
        TodoActions.tick(line: line, text: text)
        return .result()
    }
}

/// Opens another app's link straight from a widget button.
@available(iOS 18.0, *)
struct OpenAppIntent: AppIntent {
    static var title: LocalizedStringResource = "Open app"
    static var isDiscoverable = false

    @Parameter(title: "Link") var link: String

    init() {}

    init(link: String) {
        self.link = link
    }

    func perform() async throws -> some IntentResult & OpensIntent {
        guard let url = URL(string: link) else { throw VaultError.io("Bad link") }
        return .result(opensIntent: OpenURLIntent(url))
    }
}
