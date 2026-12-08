import Foundation
import ICRIPCore

/// Explicit live check of the job profile and question continuity. No audio/screenshots.
@main struct PropelSmoke {
    @MainActor static func main() async throws {
        let configured = CommandLine.arguments.contains("--configured-provider")
        let defaults = UserDefaults(suiteName: "co.icrip.desktop")!
        let model = ProcessInfo.processInfo.environment["ICRIP_TEST_MODEL"] ?? defaults.string(forKey: "conversationModel") ?? "gpt-5.6-sol"
        let provider = configured ? defaults.string(forKey: "conversationProvider") ?? "Codex" : "Codex"
        let context = configured ? defaults.string(forKey: "context") ?? "" : ""
        let resume = configured ? defaults.string(forKey: "resume") ?? "" : ""
        let cases: [(String, String, String, String)] = [
            ("leakage", "Why did you split Social Dojo data at the user level, and does that prove the A/B test was randomized?", "", ""),
            ("bayes", "Explain your Naive Bayes project and whether 84% accuracy means it was a good model.", "", ""),
            ("spark", "Have you used Spark, and when would you use it instead of pandas for your Hypixel pipeline?", "", ""),
            ("baseline", "Which exact scikit-learn algorithm did you use and how much did it improve completion rates?", "", "")
        ]
        var rows = [[String: Any]]()
        for (name, question, transcript, history) in cases {
            let backup = ElevenLabsClient()
            backup.responseTimeout = 60
            backup.systemPrompt = Prompt.resolvedSystem(mode: .propelHoldings)
            let client = RateLimitFallbackClient(primary: CodexClient(serviceTier: "fast"), fallback: backup)
            client.fallbackExecutable = NSHomeDirectory() + "/Library/Application Support/ICRIP/.env.local"
            let prompt = provider == "ElevenLabs" ?
                Prompt.fastConversation(context: context, resume: resume, question: question,
                    transcript: transcript, previousAnswer: "", codingContext: "", mode: .propelHoldings, questionContext: history) :
                Prompt.make(mode: .propelHoldings, language: "", context: context, question: question,
                    transcript: transcript, resume: resume, questionContext: history)
            let start = Date()
            let answer = provider == "ElevenLabs" ?
                try await backup.answer(executable: client.fallbackExecutable, prompt: prompt, image: nil, model: model, effort: "low") :
                try await client.answer(executable: CodexClient.discover(), prompt: prompt, image: nil, model: model, effort: "low")
            client.cancel()
            guard !answer.contains("```"), !answer.isEmpty else {
                throw ICRIPError.message("Conversation-only answer check failed for " + name)
            }
            rows.append(["case": name, "question": question, "answer": answer,
                         "seconds": Date().timeIntervalSince(start), "fallback": client.usedFallback,
                         "prompt_characters": prompt.count, "provider": provider])
            print("\(name): \(String(format: "%.1f", Date().timeIntervalSince(start)))s\n\(answer)\n")
            try JSONSerialization.data(withJSONObject: rows, options: [.prettyPrinted, .sortedKeys])
                .write(to: URL(fileURLWithPath: configured ? "docs/propel-configured-smoke.json" : "docs/propel-smoke.json"))
        }
    }
}
