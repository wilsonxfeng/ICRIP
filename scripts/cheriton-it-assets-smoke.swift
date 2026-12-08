import Foundation
import ICRIPCore

/// Explicit live check of the job profile and question continuity. No audio/screenshots.
@main struct CheritonSmoke {
    @MainActor static func main() async throws {
        let configured = CommandLine.arguments.contains("--configured-provider")
        let defaults = UserDefaults(suiteName: "co.icrip.desktop")!
        let model = ProcessInfo.processInfo.environment["ICRIP_TEST_MODEL"] ?? defaults.string(forKey: "conversationModel") ?? "gpt-5.6-sol"
        let provider = configured ? defaults.string(forKey: "conversationProvider") ?? "Codex" : "Codex"
        let context = configured ? defaults.string(forKey: "context") ?? "" : ""
        let resume = configured ? defaults.string(forKey: "resume") ?? "" : ""
        let setup = "We are moving an IT asset inventory into production. How would you validate the migration?"
        let continuation = "And how would you track unresolved discrepancies and get stakeholder sign-off before launch?"
        let cases: [(String, String, String, String)] = [
            ("role-fit", "Tell me about experience relevant to this IT asset management and operational improvement role.", "", ""),
            ("glpi-scope", "What have you actually used GLPI for? Have you migrated a production hardware inventory?", "", ""),
            ("question-continuation", continuation, setup + " " + continuation, setup),
            ("course-confirmation", "How would you confirm course software with instructors and TAs each term? Include the two-week checkpoint and how you would handle nonresponses.", "", ""),
            ("excel-reconciliation", "Tell me about your Excel reconciliation and support documentation at RZ Artistry.", "", ""),
            ("documentation-training", "What documentation and video tutorials have you created, and how would you support adoption of our new system?", "", ""),
            ("verbal-sql", "Write SQL to find duplicate asset IDs and missing ownership. Explain how you would validate and route the exceptions.", "", ""),
            ("honest-missing-incident", "Tell me about a specific time a professor refused your course software confirmation request and how you resolved that disagreement.", "", "")
        ]
        var rows = [[String: Any]]()
        for (name, question, transcript, history) in cases {
            let backup = ElevenLabsClient()
            backup.responseTimeout = 60
            backup.systemPrompt = Prompt.resolvedSystem(mode: .cheritonITAssets)
            let client = RateLimitFallbackClient(primary: CodexClient(serviceTier: "fast"), fallback: backup)
            client.fallbackExecutable = NSHomeDirectory() + "/Library/Application Support/ICRIP/.env.local"
            let prompt = provider == "ElevenLabs" ?
                Prompt.fastConversation(context: context, resume: resume, question: question,
                    transcript: transcript, previousAnswer: "", codingContext: "", mode: .cheritonITAssets, questionContext: history) :
                Prompt.make(mode: .cheritonITAssets, language: "", context: context, question: question,
                    transcript: transcript, resume: resume, questionContext: history)
            let start = Date()
            let answer = provider == "ElevenLabs" ?
                try await backup.answer(executable: client.fallbackExecutable, prompt: prompt, image: nil, model: model, effort: "low") :
                try await client.answer(executable: CodexClient.discover(), prompt: prompt, image: nil, model: model, effort: "low")
            client.cancel()
            guard !answer.contains("```"), !answer.isEmpty else {
                throw ICRIPError.message("Conversation-only answer check failed for " + name)
            }
            if name == "role-fit", !answer.lowercased().contains("social dojo") {
                throw ICRIPError.message("Relevant project was missing")
            }
            if name == "honest-missing-incident", !answer.lowercased().contains("[add the actual incident") {
                throw ICRIPError.message("Missing incident must be a placeholder, not a fabricated story: " + answer)
            }
            if name == "excel-reconciliation", !answer.lowercased().contains("rz artistry") {
                throw ICRIPError.message("Excel reconciliation example was missing")
            }
            rows.append(["case": name, "question": question, "answer": answer,
                         "seconds": Date().timeIntervalSince(start), "fallback": client.usedFallback,
                         "prompt_characters": prompt.count, "provider": provider])
            print("\(name): \(String(format: "%.1f", Date().timeIntervalSince(start)))s\n\(answer)\n")
            try JSONSerialization.data(withJSONObject: rows, options: [.prettyPrinted, .sortedKeys])
                .write(to: URL(fileURLWithPath: configured ? "docs/cheriton-it-assets-configured-smoke.json" : "docs/cheriton-it-assets-smoke.json"))
        }
    }
}
