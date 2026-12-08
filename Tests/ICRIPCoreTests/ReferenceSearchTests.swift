import XCTest
import AppKit
@testable import ICRIPCore
@testable import ICRIP

final class ReferenceSearchTests: XCTestCase {
    func testLargeLibraryRetrievalRetainsOriginalCitationIDsAndLines() throws {
        let filler = String(repeating: "Ordinary material about unrelated pottery and farming.\n", count: 4000)
        let source = ReferenceDocument(title: "CiT", text: filler + "Lycurgus remodeled the theater of Dionysus.\n" + filler)
        let context = ReferenceContext(documents: [.init(title: "Other reading", text: "Only bees."), source], sourceOnly: true, includePersonalContext: false)
        XCTAssertGreaterThan(context.characterCount, 120_000)
        XCTAssertNil(context.validationMessage)
        let selection = try ReferenceIndex(documents: context.documents).select(query: "Which theater did Lycurgus remodel?", context: context)
        XCTAssertTrue(selection.isPartial)
        XCTAssertLessThan(selection.sentCharacters, 20_000)
        XCTAssertEqual(selection.context.documents[1].id, source.id)
        XCTAssertTrue(selection.context.documents[1].text.contains("Lycurgus remodeled the theater of Dionysus."))
        XCTAssertTrue(selection.context.documents[1].text.contains("Lines"))
        let payload = try XCTUnwrap(JSONSerialization.jsonObject(with: Data(selection.context.encodedDocuments.utf8)) as? [[String: String]])
        XCTAssertEqual(payload[1]["source_id"], "S2")
        XCTAssertEqual(payload[1]["coverage"], "selected_passages")
        XCTAssertTrue(selection.context.documents[0].text.contains("No matching passages"))
        XCTAssertEqual(context.documents[1].text, source.text, "Retrieval must not modify saved source text")
    }

    func testShortSourcesRemainCompleteAndMissingQueryIsNeverSilentlyTruncated() throws {
        let context = ReferenceContext(documents: [.init(title: "Notes", text: "Full source text")])
        let selection = try ReferenceIndex(documents: context.documents).select(query: "", context: context)
        XCTAssertFalse(selection.isPartial)
        XCTAssertEqual(selection.context, context)
        let long = ReferenceContext(documents: [.init(title: "Notes", text: String(repeating: "ordinary text\n", count: 5000))])
        let index = ReferenceIndex(documents: long.documents)
        XCTAssertThrowsError(try index.select(query: "", context: long))
        XCTAssertThrowsError(try index.select(query: "zyxwvutsrq", context: long))
    }

    func testOriginalLineNumbersSurviveChunkingAndWindowsNewlines() throws {
        let text = (1...4000).map { $0 == 2400 ? "UNIQUEWORD evidence here" : "Filler line \($0)" }.joined(separator: "\r\n")
        let context = ReferenceContext(documents: [.init(title: "Book", text: text)])
        let selection = try ReferenceIndex(documents: context.documents).select(query: "UNIQUEWORD", context: context)
        let excerpt = selection.context.documents[0].text
        XCTAssertTrue(excerpt.contains("UNIQUEWORD evidence here"))
        let expression = try NSRegularExpression(pattern: "\\[Lines ([0-9]+)-([0-9]+)\\]")
        let range = NSRange(excerpt.startIndex..., in: excerpt)
        let ranges = expression.matches(in: excerpt, range: range).map { match in
            (Int((excerpt as NSString).substring(with: match.range(at: 1)))!, Int((excerpt as NSString).substring(with: match.range(at: 2)))!)
        }
        XCTAssertTrue(ranges.contains { $0.0 <= 2400 && $0.1 >= 2400 })
    }

    @MainActor func testScreenshotOCRSearchesLongSourceAndSendsOnlyText() async throws {
        let suite = "icrip-ocr-\(UUID())"; let defaults = UserDefaults(suiteName: suite)!
        defer { defaults.removePersistentDomain(forName: suite) }
        let bitmap = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: 1200, pixelsHigh: 300, bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
        NSGraphicsContext.saveGraphicsState(); NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: bitmap)
        NSColor.white.setFill(); NSRect(x: 0, y: 0, width: 1200, height: 300).fill()
        ("Which theater did Lycurgus remodel?\nA. Dionysus   B. Pompey" as NSString).draw(in: NSRect(x: 30, y: 30, width: 1140, height: 240), withAttributes: [.font: NSFont.systemFont(ofSize: 32), .foregroundColor: NSColor.black])
        NSGraphicsContext.restoreGraphicsState()
        let image = try XCTUnwrap(bitmap.representation(using: .png, properties: [:]))
        let client = ScreenshotRecordingClient()
        let app = AppModel(defaults: defaults, codingClient: client, screenshot: { image })
        app.mode = .systemDesign
        app.references.sourceOnly = true
        app.references.includePersonalContext = false
        app.addReference(title: "CiT", text: String(repeating: "Unrelated material about farming.\n", count: 7000) + "Lycurgus remodeled the theater of Dionysus.")
        app.solve(capture: true)
        for _ in 0..<4000 where app.busy { try await Task.sleep(nanoseconds: 5_000_000) }
        XCTAssertFalse(app.busy, "Local OCR did not finish within 20 seconds")
        XCTAssertNil(app.error)
        XCTAssertNil(client.image)
        XCTAssertTrue(client.prompt.contains("Which theater did Lycurgus remodel?"))
        XCTAssertTrue(client.prompt.contains("Lycurgus remodeled the theater of Dionysus."))
        XCTAssertTrue(client.prompt.contains("selected_passages"))
        XCTAssertLessThan(client.prompt.count, 25_000)
        XCTAssertTrue(app.performanceDetails.contains("source characters sent"))
        app.question = "Explain the answer"
        app.solve()
        for _ in 0..<4000 where app.busy { try await Task.sleep(nanoseconds: 5_000_000) }
        XCTAssertNil(app.error)
        XCTAssertNil(client.image)
        XCTAssertTrue(client.prompt.contains("Which theater did Lycurgus remodel?"))

        // OCR is required even when no reference library is configured.
        app.mode = .coding
        app.solve(capture: true)
        for _ in 0..<4000 where app.busy { try await Task.sleep(nanoseconds: 5_000_000) }
        XCTAssertNil(app.error)
        XCTAssertNil(client.image)
        XCTAssertTrue(client.prompt.contains("Which theater did Lycurgus remodel?"))

        NSGraphicsContext.saveGraphicsState(); NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: bitmap)
        NSColor.white.setFill(); NSRect(x: 0, y: 0, width: 1200, height: 300).fill()
        NSGraphicsContext.restoreGraphicsState()
        let blank = try XCTUnwrap(bitmap.representation(using: .png, properties: [:]))
        let blankClient = ScreenshotRecordingClient()
        let blankApp = AppModel(defaults: defaults, codingClient: blankClient, screenshot: { blank })
        blankApp.mode = .coding
        blankApp.solve(capture: true)
        for _ in 0..<4000 where blankApp.busy { try await Task.sleep(nanoseconds: 5_000_000) }
        XCTAssertTrue(blankApp.error?.contains("No readable text") == true)
        XCTAssertTrue(blankClient.prompt.isEmpty, "Blank captures must not make a model request")
    }
}

@MainActor private final class ScreenshotRecordingClient: AnswerGenerating {
    var prompt = ""; var image: Data?
    func answer(executable: String, prompt: String, image: Data?, model: String, effort: String) async throws -> String {
        self.prompt = prompt; self.image = image
        return "A. Dionysus [S1: CiT, lines 7001-7001]"
    }
    func cancel() {}
}
