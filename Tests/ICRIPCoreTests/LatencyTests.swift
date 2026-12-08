import XCTest
import AppKit
@testable import ICRIPCore
@testable import ICRIP

final class LatencyTests: XCTestCase {
    @MainActor func testLiveCiTModelComparisonWhenEnabled() async throws {
        guard let path = ProcessInfo.processInfo.environment["ICRIP_CIT_BENCHMARK"] else { throw XCTSkip("CiT benchmark disabled.") }
        let fullText = try ReferenceImport.read(URL(fileURLWithPath: path))
        let references = ReferenceContext(documents: [.init(title: "CiT", text: fullText)], sourceOnly: true, includePersonalContext: false)
        XCTAssertNil(references.validationMessage)
        let startIndex = Date(); let index = ReferenceIndex(documents: references.documents)
        print("CiT index: \(Date().timeIntervalSince(startIndex))s, \(fullText.count) characters"); fflush(stdout)
        let cases = [
            ("grain", "According to CiT, which route did Athens protect to import grain?\nA. Baltic Sea\nB. Black Sea\nC. Atlantic Ocean\nD. Red Sea", "B"),
            ("historian", "Who is named as the historian of the long conflict between Athens and the coalition of Sparta, Corinth and Thebes?\nA. Herodotus\nB. Homer\nC. Thucydides\nD. Demosthenes", "C"),
            ("late-book", "Which theater does CiT say Lycurgus remodeled?\nA. Theater of Dionysus\nB. Theater of Epidaurus\nC. Theater of Marcellus\nD. Theater of Pompey", "A"),
            ("unsupported", "What was Walter R. Agard's favorite breakfast, according to CiT?\nA. Eggs\nB. Bread\nC. Oats\nD. Fruit", "UNSUPPORTED")
        ]
        var rows: [[String: Any]] = []
        let fastOnly = ProcessInfo.processInfo.environment["ICRIP_BENCHMARK_FAST_ONLY"] == "1"
        let configurations: [(String, String, String?)] = fastOnly ? [("gpt-5.6-sol", "low", "fast")] : [
            ("gpt-5.6-sol", "low", nil), ("gpt-5.6-terra", "low", nil),
            ("gpt-5.6-luna", "low", nil), ("gpt-5.6-sol", "none", nil),
            ("gpt-5.6-sol", "low", "fast")
        ]
        for (model, effort, tier) in configurations {
            for (name, question, expected) in cases {
                let image = try imageForQuestion(question)
                let lookupStart = Date()
                let readQuestion = try await Task.detached { try ScreenText.read(image) }.value
                let selection = try index.select(query: readQuestion, context: references)
                let lookupSeconds = Date().timeIntervalSince(lookupStart)
                let prompt = Prompt.make(mode: .coding, language: "Python", context: "", question: "Answer the question in the image.", transcript: "", references: selection.context)
                let client = CodexClient(serviceTier: tier)
                let started = Date()
                do {
                    let answer = try await client.answer(executable: CodexClient.discover(), prompt: prompt, image: image, model: model, effort: effort)
                    let seconds = Date().timeIntervalSince(started)
                    let normalized = answer.trimmingCharacters(in: .whitespacesAndNewlines).replacingOccurrences(of: "**", with: "")
                    let correct = expected == "UNSUPPORTED" ? answer.lowercased().contains("not supported") : normalized.hasPrefix(expected)
                    let cited = expected == "UNSUPPORTED" || answer.contains("S1") && answer.lowercased().contains("line")
                    rows.append(["case": name, "model": model, "effort": effort, "tier_requested": tier ?? "default", "seconds": seconds, "lookup_seconds": lookupSeconds, "source_characters": selection.sentCharacters, "full_source_characters": fullText.count, "pass": correct && cited, "answer": answer])
                    print("\(model)/\(effort)/\(tier ?? "default") \(name): \(String(format: "%.2f", seconds))s pass=\(correct && cited)"); fflush(stdout)
                } catch {
                    rows.append(["case": name, "model": model, "effort": effort, "tier_requested": tier ?? "default", "error": error.localizedDescription, "pass": false])
                    print("\(model)/\(effort): \(error.localizedDescription.suffix(220))"); fflush(stdout)
                }
                let output = try benchmarkOutput(fastOnly ? "cit-fast-validation.json" : "cit-latency-benchmark.json")
                try JSONSerialization.data(withJSONObject: rows, options: [.prettyPrinted, .sortedKeys]).write(to: output)
            }
        }
    }

    @MainActor func testLiveScreenshotPipelineWhenEnabled() async throws {
        guard let path = ProcessInfo.processInfo.environment["ICRIP_CIT_PIPELINE"] else { throw XCTSkip("Live screenshot pipeline check disabled.") }
        let source = try ReferenceImport.read(URL(fileURLWithPath: path))
        let image = try imageForQuestion("Which theater does CiT say Lycurgus remodeled?\nA. Theater of Dionysus\nB. Theater of Epidaurus\nC. Theater of Pompey")
        let suite = "icrip-live-pipeline-\(UUID())"; let defaults = UserDefaults(suiteName: suite)!
        defer { defaults.removePersistentDomain(forName: suite) }
        let app = AppModel(defaults: defaults, screenshot: { image })
        defer { app.shutdown() }
        app.mode = .coding
        app.references.sourceOnly = true
        app.references.includePersonalContext = false
        app.addReference(title: "CLAS201 CiT", text: source)
        app.solve(capture: true)
        for _ in 0..<900 where app.busy { try await Task.sleep(nanoseconds: 100_000_000) }
        XCTAssertFalse(app.busy)
        XCTAssertNil(app.error)
        XCTAssertTrue(app.answer.contains("Dionysus"), app.answer)
        XCTAssertTrue(app.answer.contains("S1"), app.answer)
        XCTAssertTrue(app.answer.lowercased().contains("line"), app.answer)
        print("Live screenshot pipeline: \(app.performanceDetails)"); fflush(stdout)
    }

    private func imageForQuestion(_ question: String) throws -> Data {
        let bitmap = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: 1300, pixelsHigh: 500, bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
        NSGraphicsContext.saveGraphicsState(); NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: bitmap)
        NSColor.white.setFill(); NSRect(x: 0, y: 0, width: 1300, height: 500).fill()
        (question as NSString).draw(in: NSRect(x: 30, y: 30, width: 1240, height: 440), withAttributes: [.font: NSFont.systemFont(ofSize: 30), .foregroundColor: NSColor.black])
        NSGraphicsContext.restoreGraphicsState()
        return try XCTUnwrap(bitmap.representation(using: .png, properties: [:]))
    }
}
