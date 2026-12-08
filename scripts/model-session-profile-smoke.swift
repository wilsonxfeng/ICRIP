import Foundation
import ICRIPCore

@main struct BulletSmoke {
    @MainActor static func main() async throws {
        let defaults = UserDefaults(suiteName: "co.icrip.desktop")!
        let client = ElevenLabsClient(defaults: defaults)
        let environment = NSHomeDirectory() + "/Library/Application Support/ICRIP/.env.local"
        try await client.warm(environmentFile: environment, model: "gpt-6-luna", effort: "low")
        let context = String((1...90).map { "Study note \($0): university coursework in SQL indexes, algorithms, interpreter design, testing and distributed systems. No production traffic or management metrics supplied." }.joined(separator: "\n").prefix(13286))
        let resume = String((1...260).map { "Course lab \($0): investigated event-driven ingestion, database normalization, regression testing and structured debugging using synthetic datasets." }.joined(separator: "\n").prefix(34000)) + "\nPortfolio: Aurora is a local search index for personal notes; implemented tokenization and an inverted index. Learned that token normalization must be consistent when indexing and searching."
        let cases = [
            ("large-profile-1", "What did you build for Aurora, and what did you learn?", context),
            ("large-profile-2", "How did that project change how you think about search quality?", context),
            ("profile-updated", "What did I build for my portfolio project, and what did I learn?", context),
            ("profile-cleared", "What did I build for my portfolio project, and what did I learn?", "")
        ]
        var rows = [[String: Any]]()
        for (name, question, context) in cases {
            let prompt = Prompt.fastConversation(context: context, resume: name == "profile-cleared" ? "" : (name == "profile-updated" ? resume.replacingOccurrences(of: "Aurora", with: "Borealis") : resume), question: question,
                transcript: "", previousAnswer: "", codingContext: "Two sum: iterate nums; check target - value in a map before saving value -> index. O(n) time and O(n) space.")
            let start = Date(); var first: Double?
            client.onPartial = { _ in if first == nil { first = Date().timeIntervalSince(start) } }
            let answer = try await client.answer(executable: environment, prompt: prompt, image: nil,
                model: "gpt-6-luna", effort: "low")
            let lines = answer.split(separator: "\n").map(String.init).filter { !$0.trimmingCharacters(in: .whitespaces).isEmpty }
            let words = lines.map { $0.dropFirst(2).split(whereSeparator: { $0.isWhitespace }).count }
            guard (2...7).contains(lines.count), lines.allSatisfy({ $0.hasPrefix("- ") }), words.reduce(0, +) <= 220 else {
                throw NSError(domain: "BulletSmoke", code: 1, userInfo: [NSLocalizedDescriptionKey: "Style check failed: " + answer])
            }
            if name == "missing-facts", !answer.lowercased().contains("add") {
                throw NSError(domain: "BulletSmoke", code: 2, userInfo: [NSLocalizedDescriptionKey: "Missing experience guardrail failed: " + answer])
            }
            if name == "profile-updated", !answer.contains("Borealis") || answer.contains("Aurora") { throw NSError(domain: "ProfileUpdate", code: 1, userInfo: [NSLocalizedDescriptionKey: answer]) }
            if name == "profile-cleared", answer.contains("Aurora") || answer.contains("Borealis") || !answer.lowercased().contains("add") { throw NSError(domain: "ProfileClear", code: 1, userInfo: [NSLocalizedDescriptionKey: answer]) }
            let row: [String: Any] = ["case": name, "question": question, "answer": answer,
                "words_per_bullet": words, "complete_s": Date().timeIntervalSince(start), "first_s": first ?? 0, "prompt_characters": prompt.count]
            rows.append(row)
            print("\(name): \(words) words per bullet\n\(answer)")
        }
        client.cancel()
        let bytes = try JSONSerialization.data(withJSONObject: rows, options: [.sortedKeys, .prettyPrinted])
        try bytes.write(to: URL(fileURLWithPath: "docs/gpt6-luna-session-profile.json"))
    }
}
