import Foundation
import AppKit
import ICRIPCore

@main struct ModelBenchmark {
    @MainActor static func main() async throws {
        let environment = NSHomeDirectory() + "/Library/Application Support/ICRIP/.env.local"
        var rows = [[String: Any]]()
        func save() throws {
            try JSONSerialization.data(withJSONObject: rows, options: [.prettyPrinted, .sortedKeys])
                .write(to: URL(fileURLWithPath: "docs/gpt6-luna-benchmark.json"))
        }
        let profile = "Synthetic profile: Built a campus event finder in a coursework project. Initially prioritized more search filters. Feedback from five classmates showed they mainly needed clear dates and locations. Simplified event cards and tested a new version with those same classmates; no measured retention outcome. Learned to check the user need before adding features, separate feedback from proof of impact, and test an assumption with a small change first. No leadership or conflict example supplied."
        let questions = [
            ("learning", "Tell me about a project that changed how you think about product decisions."),
            ("analytics", "How did you use evidence and what would you improve next time?"),
            ("missing-facts", "Describe a time you led a team through conflict.")]
        for (model, effort) in [("gpt-5.6-luna", "low"), ("gpt-6-luna", "none"), ("gpt-6-luna", "low")] {
            let client = ElevenLabsClient(defaults: UserDefaults(suiteName: "co.icrip.desktop")!)
            let warmStart = Date()
            do {
                try await client.warm(environmentFile: environment, model: model, effort: effort)
                let warmSeconds = Date().timeIntervalSince(warmStart)
                for (name, question) in questions {
                    let start = Date(); var first: Double?
                    client.onPartial = { partial in if first == nil && !partial.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { first = Date().timeIntervalSince(start) } }
                    let prompt = Prompt.fastConversation(context: profile, resume: "Coursework project: campus event finder. Built event cards and search UI.", question: question, transcript: "", previousAnswer: "", codingContext: "")
                    let answer = try await client.answer(executable: environment, prompt: prompt, image: nil, model: model, effort: effort)
                    let seconds = Date().timeIntervalSince(start)
                    rows.append(["provider": "ElevenLabs", "model": model, "effort": effort, "case": name, "first_s": first ?? seconds, "complete_s": seconds, "warm_s": warmSeconds, "answer": answer])
                    try save()
                    print("ElevenLabs \(model)/\(effort) \(name): first \(first ?? seconds)s full \(seconds)s")
                    fflush(stdout)
                }
            } catch {
                rows.append(["provider": "ElevenLabs", "model": model, "effort": effort, "error": error.localizedDescription]); try save()
                print("ElevenLabs \(model)/\(effort): \(error.localizedDescription)"); fflush(stdout)
            }
            client.cancel()
        }
        let bitmap = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: 1100, pixelsHigh: 260, bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
        NSGraphicsContext.saveGraphicsState(); NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: bitmap)
        NSColor.white.setFill(); NSRect(x: 0, y: 0, width: 1100, height: 260).fill()
        let imageText = "Two sum: return two different indices whose values add to target.\nExactly one solution; duplicate values are allowed.\nPython function two_sum(nums, target). Example: [3,3], target 6 -> [0,1]."
        (imageText as NSString).draw(in: NSRect(x: 20, y: 20, width: 1060, height: 220), withAttributes: [.font: NSFont.systemFont(ofSize: 26), .foregroundColor: NSColor.black])
        NSGraphicsContext.restoreGraphicsState()
        let image = bitmap.representation(using: .png, properties: [:])!
        let codingCases: [(String, String, Data?)] = [
            ("two-sum-image", "Solve the problem in the attached image.", image),
            ("prefix-negatives", "Implement Python function count_subarrays(nums, k): number of contiguous non-empty subarrays with sum k. Integers may be positive, negative or zero. Return an integer. Need O(n) expected time. Example [1,-1,0], k=0 -> 3; [0,0,0], k=0 -> 6.", nil),
            ("minimum-window", "Implement Python function min_window(s, t) returning the shortest substring of s containing all characters of t with multiplicity. Any shortest tie acceptable. Return empty string if impossible or t is empty. Need O(len(s)+len(t)) time. Examples ADOBECODEBANC / ABC -> BANC; aa / aa -> aa; a / aa -> empty.", nil)]
        for (model, effort) in [("gpt-5.6-terra", "medium"), ("gpt-6-luna", "none"), ("gpt-6-luna", "low"), ("gpt-5.6-luna", "low"), ("gpt-5.6-luna", "medium")] {
            for (name, question, png) in codingCases {
                let start = Date()
                do {
                    let prompt = Prompt.make(mode: .coding, language: "Python", context: "", question: question, transcript: "")
                    let answer = try await CodexClient().answer(executable: CodexClient.discover(), prompt: prompt, image: png, model: model, effort: effort)
                    let seconds = Date().timeIntervalSince(start)
                    rows.append(["provider": "Codex", "model": model, "effort": effort, "case": name, "complete_s": seconds, "answer": answer]); try save()
                    print("Codex \(model)/\(effort) \(name): \(seconds)s"); fflush(stdout)
                } catch {
                    rows.append(["provider": "Codex", "model": model, "effort": effort, "case": name, "error": error.localizedDescription]); try save()
                    print("Codex \(model)/\(effort): \(error.localizedDescription)"); fflush(stdout)
                    break
                }
            }
        }
    }
}
