import Foundation

public struct ReferenceSelection: Sendable {
    public var context: ReferenceContext
    public var totalCharacters: Int
    public var sentCharacters: Int
    public var passageCount: Int
    public var isPartial: Bool
}

/// Immutable lexical index. All source text remains local; results retain original line numbers.
public struct ReferenceIndex: Sendable {
    public static let fullTextThreshold = 24_000
    public static let passageBudget = 18_000
    private struct Passage: Sendable {
        var document: Int; var start: Int; var end: Int; var text: String
        var terms: [String: Int]; var length: Int
    }
    private let documents: [ReferenceDocument]
    private var passages: [Passage] = []
    private var postings: [String: [Int]] = [:]
    private var meanLength = 1.0
    private static let stopWords = Set("a an the of to in on at for and or is are was were be been being as by from with that this these those it its which what when where who why how not except all following according source sources text question answer choose correct best most least".split(separator: " ").map(String.init))

    public static func terms(_ text: String) -> [String] {
        text.folding(options: [.diacriticInsensitive, .caseInsensitive], locale: Locale(identifier: "en_US_POSIX"))
            .components(separatedBy: CharacterSet.alphanumerics.inverted)
            .filter { $0.count > 1 && !stopWords.contains($0) }
    }

    public init(documents: [ReferenceDocument]) {
        self.documents = documents
        for (documentIndex, document) in documents.enumerated() {
            let lines = document.text.replacingOccurrences(of: "\r\n", with: "\n").replacingOccurrences(of: "\r", with: "\n").components(separatedBy: "\n")
            var text = ""; var start = 1; var end = 1
            func append() {
                guard !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return }
                let tokens = Self.terms(document.title + " " + text)
                var counts: [String: Int] = [:]
                for term in tokens { counts[term, default: 0] += 1 }
                passages.append(Passage(document: documentIndex, start: start, end: end,
                                        text: text, terms: counts, length: tokens.count))
            }
            for (lineIndex, line) in lines.enumerated() {
                // Split unusually long paragraphs while keeping the original line locator.
                var remaining = line[...]
                repeat {
                    var cut = remaining.index(remaining.startIndex, offsetBy: min(1600, remaining.count))
                    if cut < remaining.endIndex, let space = remaining[..<cut].lastIndex(where: { $0.isWhitespace }), remaining.distance(from: remaining.startIndex, to: space) > 800 { cut = remaining.index(after: space) }
                    let piece = String(remaining[..<cut])
                    if !text.isEmpty && text.count + piece.count > 2000 { append(); text = "" }
                    if text.isEmpty { start = lineIndex + 1 }
                    text += piece + "\n"; end = lineIndex + 1
                    remaining = remaining[cut...]
                } while !remaining.isEmpty
            }
            append()
        }
        for (index, passage) in passages.enumerated() {
            for term in passage.terms.keys { postings[term, default: []].append(index) }
        }
        meanLength = max(1, Double(passages.reduce(0) { $0 + $1.length }) / Double(max(1, passages.count)))
    }

    public func select(query: String, context: ReferenceContext, budget: Int = Self.passageBudget) throws -> ReferenceSelection {
        let total = context.characterCount
        if total <= Self.fullTextThreshold {
            return ReferenceSelection(context: context, totalCharacters: total, sentCharacters: total, passageCount: documents.count, isPartial: false)
        }
        let queryTerms = Set(Self.terms(query))
        guard !queryTerms.isEmpty else { throw ICRIPError.message("Couldn’t read enough question text to search your sources. Type the question or capture a clearer image.") }
        var scores: [Int: Double] = [:]
        for term in queryTerms {
            guard let matches = postings[term] else { continue }
            let idf = log(1 + (Double(passages.count - matches.count) + 0.5) / (Double(matches.count) + 0.5))
            for index in matches {
                let passage = passages[index]; let frequency = Double(passage.terms[term] ?? 0)
                scores[index, default: 0] += idf * frequency * 2.2 / (frequency + 1.2 * (0.25 + 0.75 * Double(passage.length) / meanLength))
            }
        }
        guard !scores.isEmpty else { throw ICRIPError.message("No source passages matched the question. Add a more specific name or term to the typed question, or add the relevant source.") }
        let ranking = scores.keys.sorted { scores[$0] == scores[$1] ? $0 < $1 : scores[$0]! > scores[$1]! }
        var selected = Set<Int>(); var used = 0
        func include(_ index: Int) {
            guard !selected.contains(index), used + passages[index].text.count + 100 <= budget else { return }
            selected.insert(index); used += passages[index].text.count + 100
        }
        // Reserve most space for independent matches, then add neighboring context.
        for index in ranking.prefix(30) {
            if used >= budget * 3 / 4 { break }
            include(index)
        }
        for index in selected.sorted() {
            for neighbor in [index - 1, index + 1] where passages.indices.contains(neighbor) && passages[neighbor].document == passages[index].document { include(neighbor) }
        }
        var excerpts = [Int: [String]]()
        for index in selected.sorted() {
            let passage = passages[index]
            excerpts[passage.document, default: []].append("[Lines \(passage.start)-\(passage.end)]\n" + passage.text)
        }
        // Keep every original document in order so citation IDs never shift between queries.
        var result = context
        result.documents = documents.enumerated().map { index, document in
            ReferenceDocument(id: document.id, title: document.title,
                text: excerpts[index]?.joined(separator: "\n") ?? "[No matching passages selected from this document.]",
                isExcerpt: true)
        }
        return ReferenceSelection(context: result, totalCharacters: total, sentCharacters: result.characterCount, passageCount: selected.count, isPartial: true)
    }
}

/// Cache the index across questions; rebuilding runs outside the UI actor.
public actor ReferenceSearch {
    private var cachedDocuments: [ReferenceDocument] = []
    private var index: ReferenceIndex?
    public init() {}
    public func prepare(documents: [ReferenceDocument]) {
        if documents != cachedDocuments || index == nil {
            cachedDocuments = documents
            index = ReferenceIndex(documents: documents)
        }
    }
    public func select(query: String, context: ReferenceContext, budget: Int = ReferenceIndex.passageBudget) throws -> ReferenceSelection {
        prepare(documents: context.documents)
        return try index!.select(query: query, context: context, budget: budget)
    }
}
