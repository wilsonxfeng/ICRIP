import Foundation
import ICRIPCore

/// Explicit live check of the job profile and question continuity. No audio/screenshots.
@main struct OntarioHealthSmoke {
    @MainActor static func main() async throws {
        let configured = CommandLine.arguments.contains("--configured-provider")
        let defaults = UserDefaults(suiteName: "co.icrip.desktop")!
        let model = ProcessInfo.processInfo.environment["ICRIP_TEST_MODEL"] ?? defaults.string(forKey: "conversationModel") ?? "gpt-5.6-sol"
        let provider = configured ? defaults.string(forKey: "conversationProvider") ?? "Codex" : "Codex"
        let context = configured ? defaults.string(forKey: "context") ?? "" : ""
        let resume = configured ? defaults.string(forKey: "resume") ?? "" : ""
        let setup = "We have a small application change with a new booking status. How would you clarify requirements and assess risk before release?"
        let continuation = "And what would you put in a runbook for Dev, QA, IT and Production, including verification and rollback?"
        let cases: [(String, String, String, String)] = [
            ("rz-application", "Tell me about a project relevant to this software engineering role and how you handled user requirements.", "", ""),
            ("social-dojo-quality", "What experience do you have with application testing, CI and reproducible troubleshooting?", "", ""),
            ("question-continuation", continuation, setup + " " + continuation, setup),
            ("microsoft-assets", "Have you used SharePoint Online, Power Apps or Power Automate? What experience could help you learn them?", "", ""),
            ("verbal-code", "Write TypeScript code for an API endpoint to update an appointment status. Explain validation, authorization and how you would test it.", "", ""),
            ("honest-missing-incident", "Tell me about a specific production outage you caused at RZ Artistry, its root cause and how you resolved it.", "", ""),
            ("remotion-team", "Tell me about your ReMotion team project, the tests and how the AI-assisted queries were grounded in recorded data.", "", ""),
            ("healthcare-motivation", "Why Ontario Health, and how would you approach reliability, privacy and accessibility as a student engineer?", "", "")
        ]
        var rows = [[String: Any]]()
        for (name, question, transcript, history) in cases where name == "remotion-team" {
            let backup = ElevenLabsClient()
            backup.responseTimeout = 60
            backup.systemPrompt = Prompt.resolvedSystem(mode: .ontarioHealth)
            let client = RateLimitFallbackClient(primary: CodexClient(serviceTier: "fast"), fallback: backup)
            client.fallbackExecutable = NSHomeDirectory() + "/Library/Application Support/ICRIP/.env.local"
            let prompt = provider == "ElevenLabs" ?
                Prompt.fastConversation(context: context, resume: resume, question: question,
                    transcript: transcript, previousAnswer: "", codingContext: "", mode: .ontarioHealth, questionContext: history) :
                Prompt.make(mode: .ontarioHealth, language: "", context: context, question: question,
                    transcript: transcript, resume: resume, questionContext: history)
            let start = Date()
            let answer = provider == "ElevenLabs" ?
                try await backup.answer(executable: client.fallbackExecutable, prompt: prompt, image: nil, model: model, effort: "low") :
                try await client.answer(executable: CodexClient.discover(), prompt: prompt, image: nil, model: model, effort: "low")
            client.cancel()
            guard !answer.contains("```"), !answer.isEmpty else {
                throw ICRIPError.message("Conversation-only answer check failed for " + name)
            }
            if name == "rz-application", !answer.lowercased().contains("rz artistry") {
                throw ICRIPError.message("Preferred project was missing")
            }
            if name == "honest-missing-incident", !answer.lowercased().contains("[add the actual incident") {
                throw ICRIPError.message("Missing incident must be a placeholder, not a fabricated story: " + answer)
            }
            if name == "social-dojo-quality", !answer.lowercased().contains("social dojo") {
                throw ICRIPError.message("Testing example was missing")
            }
            rows.append(["case": name, "question": question, "answer": answer,
                         "seconds": Date().timeIntervalSince(start), "fallback": client.usedFallback,
                         "prompt_characters": prompt.count, "provider": provider])
            print("\(name): \(String(format: "%.1f", Date().timeIntervalSince(start)))s\n\(answer)\n")
            try JSONSerialization.data(withJSONObject: rows, options: [.prettyPrinted, .sortedKeys])
                .write(to: URL(fileURLWithPath: configured ? "tmp/ontario-health-remotion-recheck.json" : "tmp/ontario-health-remotion-recheck.json"))
        }
    }
}
