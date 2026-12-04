import Foundation

/// Builds and reads the links the widgets use.
enum LaunchURL {
    static let scheme = "minimalhome"
    static let quickAdd = URL(string: "minimalhome://add")!

    private static let unreserved = CharacterSet.alphanumerics.union(CharacterSet(charactersIn: "-._~"))

    private static func encode(_ value: String) -> String {
        value.addingPercentEncoding(withAllowedCharacters: unreserved) ?? ""
    }

    /// `minimalhome://open?url=<target>`: Minimal Home opens, then forwards to `target`.
    static func relay(for target: String) -> URL {
        URL(string: "minimalhome://open?url=\(encode(target))")!
    }

    static func target(fromRelay url: URL) -> URL? {
        guard url.scheme == scheme, url.host == "open",
              let value = query(url)["url"], !value.isEmpty,
              let target = URL(string: value), let targetScheme = target.scheme,
              targetScheme.lowercased() != scheme
        else { return nil }
        return target
    }

    static func obsidianNote(vault: String, path: String) -> URL {
        URL(string: "obsidian://open?vault=\(encode(vault))&file=\(encode(path))")!
    }

    static func tick(line: Int, text: String) -> URL {
        URL(string: "minimalhome://tick?line=\(line)&text=\(encode(text))")!
    }

    static func tick(from url: URL) -> (line: Int, text: String)? {
        guard url.scheme == scheme, url.host == "tick" else { return nil }
        let items = query(url)
        guard let text = items["text"], !text.isEmpty else { return nil }
        return (items["line"].flatMap(Int.init) ?? -1, text)
    }

    private static func query(_ url: URL) -> [String: String] {
        let items = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems ?? []
        return Dictionary(items.compactMap { item in item.value.map { (item.name, $0) } }, uniquingKeysWith: { first, _ in first })
    }
}
