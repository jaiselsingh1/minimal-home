import Foundation

struct TodoItem: Equatable, Codable, Identifiable {
    /// 0-based line index in the note.
    let line: Int
    /// Text after the checkbox, trimmed.
    let text: String
    let done: Bool
    var id: String { "\(line):\(text)" }
}

/// Pure functions over the text of a Markdown note. Everything that is not
/// the one checkbox being changed is left byte-for-byte as it was.
enum TodoParser {
    static func parse(_ note: String) -> [TodoItem] {
        lines(of: note).enumerated().compactMap { index, raw in
            item(in: raw).map { TodoItem(line: index, text: $0.text, done: $0.done) }
        }
    }

    /// Marks an item done. Uses `line` if that line still holds an unchecked
    /// item with `text`; otherwise the first unchecked item with identical
    /// text. Returns nil when there is no such item.
    static func tick(_ note: String, line: Int, text: String) -> String? {
        var all = lines(of: note)
        func matches(_ index: Int) -> Bool {
            guard all.indices.contains(index), let found = item(in: all[index]) else { return false }
            return !found.done && found.text == text
        }
        guard let target = matches(line) ? line : all.indices.first(where: matches) else { return nil }
        var scalars = Array(all[target].unicodeScalars)
        scalars[3] = "x"
        all[target] = String(String.UnicodeScalarView(scalars))
        return all.joined(separator: "\n")
    }

    /// Adds `- [ ] text` as a new last line.
    static func append(_ note: String, text: String) -> String {
        let cleaned = text
            .components(separatedBy: .newlines).joined(separator: " ")
            .trimmingCharacters(in: .whitespaces)
        guard !cleaned.isEmpty else { return note }
        let newline = note.contains("\r\n") ? "\r\n" : "\n"
        let endsWithNewline = note.utf8.last == UInt8(ascii: "\n")
        let lead = note.isEmpty || endsWithNewline ? "" : newline
        return note + lead + "- [ ] " + cleaned + newline
    }

    /// Splits on LF only, so a CRLF note keeps its `\r` at the end of each piece.
    private static func lines(of note: String) -> [String] {
        note.components(separatedBy: "\n")
    }

    private static func item(in raw: String) -> (text: String, done: Bool)? {
        let s = Array(raw.unicodeScalars)
        guard s.count > 6,
              s[0] == "-" || s[0] == "*", s[1] == " ", s[2] == "[",
              s[3] == " " || s[3] == "x" || s[3] == "X",
              s[4] == "]", s[5] == " "
        else { return nil }
        let text = String(String.UnicodeScalarView(s[6...])).trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return nil }
        return (text, s[3] != " ")
    }
}
