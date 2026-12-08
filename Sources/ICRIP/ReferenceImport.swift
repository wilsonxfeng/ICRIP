import Foundation
import PDFKit
import ICRIPCore

/// Extract locally; no source file paths are sent to an answer provider.
enum ReferenceImport {
    static func read(_ url: URL) throws -> String {
        let size = try url.resourceValues(forKeys: [.fileSizeKey]).fileSize ?? 0
        guard size <= 25_000_000 else { throw ImportError.message("This file exceeds 25 MB. Import a shorter excerpt.") }
        let text: String
        if url.pathExtension.lowercased() == "pdf" {
            guard let pdf = PDFDocument(url: url) else { throw ImportError.message("This PDF could not be opened. Try an unlocked copy or paste its text.") }
            var pages: [String] = []
            var count = 0
            for index in 0..<pdf.pageCount {
                let page = pdf.page(at: index)?.string?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
                guard !page.isEmpty else {
                    throw ImportError.message("PDF page \(index + 1) has no readable text. Use a text-based PDF or paste an OCR transcript; pages will not be silently skipped.")
                }
                let section = "[Page \(index + 1)]\n" + page
                count += section.count
                guard count <= ReferenceContext.characterLimit else { throw ImportError.message("This PDF exceeds 5,000,000 characters. Import selected pages or a shorter excerpt.") }
                pages.append(section)
            }
            text = pages.joined(separator: "\n\n")
        } else {
            text = try String(contentsOf: url, encoding: .utf8)
        }
        guard !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { throw ImportError.message("No readable text was found. Paste the source text instead.") }
        guard text.count <= ReferenceContext.characterLimit else { throw ImportError.message("This source exceeds 5,000,000 characters. Import a shorter excerpt.") }
        return text
    }
    enum ImportError: LocalizedError {
        case message(String)
        var errorDescription: String? { if case .message(let value) = self { return value }; return nil }
    }
}
