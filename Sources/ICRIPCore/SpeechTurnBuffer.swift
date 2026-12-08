import Foundation

/// Separates pending speech from answered history without cutting off question clauses.
/// Token matching tolerates punctuation/case revisions and the rolling transcript window.
public struct SpeechTurnBuffer {
    private var committed = [String]()
    public private(set) var latest = ""
    public init() {}

    public mutating func update(_ text: String) { latest = text }
    public mutating func reset(to text: String = "") { latest = text; committed = tokens(text) }
    public mutating func commit(_ snapshot: String) { committed = tokens(snapshot) }

    public var pending: String {
        let words = latest.split(whereSeparator: \.isWhitespace).map(String.init)
        let normalized = words.map(normalize)
        guard !committed.isEmpty else { return words.joined(separator: " ") }
        var common = 0
        while common < min(committed.count, normalized.count), committed[common] == normalized[common] { common += 1 }
        var consumed = common
        if common == min(committed.count, normalized.count) {
            consumed = common
        } else if common > 0 && common >= committed.count - 2 {
            // Recognition occasionally revises the final word of an already answered turn.
            consumed = min(committed.count, normalized.count)
        } else {
            consumed = 0
            for size in stride(from: min(committed.count, normalized.count), through: 1, by: -1) {
                if committed.suffix(size).elementsEqual(normalized.prefix(size)) { consumed = size; break }
            }
        }
        // Rolling recognition can replay a whole older tail after revising its prefix.
        // Remove an already committed prefix of that tail instead of replaying it.
        if consumed == 0 {
            for start in committed.indices {
                let tail = Array(committed[start...])
                var matched = 0
                while matched < min(tail.count, normalized.count), tail[matched] == normalized[matched] { matched += 1 }
                if matched >= 5 { consumed = max(consumed, matched) }
            }
        }
        return words.dropFirst(consumed).joined(separator: " ")
    }

    private func tokens(_ text: String) -> [String] { text.split(whereSeparator: \.isWhitespace).map { normalize(String($0)) } }
    private func normalize(_ word: String) -> String { word.lowercased().trimmingCharacters(in: .punctuationCharacters) }
}
