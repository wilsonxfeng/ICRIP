import Foundation

public struct ReferenceDocument: Codable, Identifiable, Equatable, Sendable {
    public var id: UUID
    public var title: String
    public var text: String
    public var isExcerpt: Bool?
    public init(id: UUID = UUID(), title: String, text: String, isExcerpt: Bool? = nil) {
        self.id = id; self.title = title; self.text = text; self.isExcerpt = isExcerpt
    }
}

public struct ReferenceContext: Codable, Equatable, Sendable {
    public static let characterLimit = 5_000_000
    public var documents: [ReferenceDocument]
    public var sourceOnly: Bool
    public var includePersonalContext: Bool
    public init(documents: [ReferenceDocument] = [], sourceOnly: Bool = false, includePersonalContext: Bool = true) {
        self.documents = documents; self.sourceOnly = sourceOnly; self.includePersonalContext = includePersonalContext
    }
    public var characterCount: Int { documents.reduce(0) { $0 + $1.title.count + $1.text.count } }
    public var validationMessage: String? {
        if characterCount > Self.characterLimit {
            return "Source material exceeds 5,000,000 characters. Split the library into smaller sets in Settings → Sources."
        }
        if documents.contains(where: { $0.title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || $0.text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }) {
            return "Each source needs a title and readable text. Update it in Settings → Sources."
        }
        if sourceOnly && documents.isEmpty {
            return "Add source material in Settings → Sources, or turn off ‘Use only these sources’ to allow general knowledge."
        }
        return nil
    }
    public var encodedDocuments: String {
        let sources = documents.enumerated().map { index, document in
            ["source_id": "S\(index + 1)", "title": document.title, "text": document.text, "coverage": document.isExcerpt == true ? "selected_passages" : "complete_document"]
        }
        return String(decoding: try! JSONSerialization.data(withJSONObject: sources, options: [.sortedKeys]), as: UTF8.self)
    }
}
