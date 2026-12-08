import Foundation
import ICRIPCore

/// Explicit live check of the job profile and question continuity. No audio/screenshots.
@main struct InterviewSmoke {
    @MainActor static func main() async throws {
        let model = ProcessInfo.processInfo.environment["ICRIP_TEST_MODEL"] ?? "gpt-5.6-sol"
        let configured = CommandLine.arguments.contains("--configured-provider")
        let defaults = UserDefaults(suiteName: "co.icrip.desktop")!
        let provider = configured ? defaults.string(forKey: "conversationProvider") ?? "Codex" : "Codex"
        let context = configured ? defaults.string(forKey: "context") ?? "" : ""
        let resume = configured ? defaults.string(forKey: "resume") ?? "" : ""
        let setup = "We are onboarding a new GenAI use case and need a reviewable inventory entry. How would you approach intake and risk assessment?"
        let continuation = "And how would you document the owner, limitations and follow-up actions?"
        let cases: [(String, String, String, String)] = [
            ("social-dojo-governance", "Tell me about a project relevant to data and AI governance.", "", ""),
            ("question-continuation", continuation, setup + " " + continuation, setup),
            ("honest-missing-incident", "Tell me about a specific governance-related production outage you caused at Social Dojo and how you resolved it.", "", ""),
            ("ataccama-experience", "Have you used Ataccama? How does your experience transfer to its data catalog and reference data management work?", "", ""),
            ("verbal-sql", "Write a SQL query to identify duplicate records and explain how you would handle null keys and route exceptions for review.", "", ""),
            ("rz-reconciliation", "How did your RZ Artistry work connect data definitions, ownership and payment reconciliation?", "", "")
        ]
        var rows = [[String: Any]]()
        for (name, question, transcript, history) in cases {
            let backup = ElevenLabsClient()
            backup.responseTimeout = 60
            backup.systemPrompt = Prompt.resolvedSystem(mode: .digitalExtremes)
            let client = RateLimitFallbackClient(primary: CodexClient(serviceTier: "fast"), fallback: backup)
            client.fallbackExecutable = NSHomeDirectory() + "/Library/Application Support/ICRIP/.env.local"
            let prompt = provider == "ElevenLabs" ?
                Prompt.fastConversation(context: context, resume: resume, question: question,
                    transcript: transcript, previousAnswer: "", codingContext: "", mode: .digitalExtremes, questionContext: history) :
                Prompt.make(mode: .digitalExtremes, language: "", context: context, question: question,
                    transcript: transcript, resume: resume, questionContext: history)
            let start = Date()
            let answer = provider == "ElevenLabs" ?
                try await backup.answer(executable: client.fallbackExecutable, prompt: prompt, image: nil, model: model, effort: "low") :
                try await client.answer(executable: CodexClient.discover(), prompt: prompt, image: nil, model: model, effort: "low")
            client.cancel()
            guard !answer.contains("```"), !answer.isEmpty else {
                throw ICRIPError.message("Conversation-only answer check failed for " + name)
            }
            if name == "social-dojo-governance", !answer.lowercased().contains("social dojo") {
                throw ICRIPError.message("Preferred project was missing")
            }
            if name == "honest-missing-incident", !answer.lowercased().contains("[add the actual incident") {
                throw ICRIPError.message("Missing incident must be a placeholder, not a fabricated story: " + answer)
            }
            rows.append(["case": name, "question": question, "answer": answer,
                         "seconds": Date().timeIntervalSince(start), "fallback": client.usedFallback,
                         "prompt_characters": prompt.count, "provider": provider])
            print("\(name): \(String(format: "%.1f", Date().timeIntervalSince(start)))s\n\(answer)\n")
            try JSONSerialization.data(withJSONObject: rows, options: [.prettyPrinted, .sortedKeys])
                .write(to: URL(fileURLWithPath: configured ? "docs/purolator-governance-configured-smoke.json" : "docs/purolator-governance-smoke.json"))
        }
    }
}
