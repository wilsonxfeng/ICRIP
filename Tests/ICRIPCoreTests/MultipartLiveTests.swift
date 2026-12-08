import XCTest
@testable import ICRIPCore
@testable import ICRIP

final class MultipartLiveTests: XCTestCase {
    @MainActor func testLiveHybridIsCompactWhileFullScriptRetainsDetailWhenEnabled() async throws {
        guard ProcessInfo.processInfo.environment["ICRIP_LIVE_HYBRID_TEST"] == "1" else {
            throw XCTSkip("Set ICRIP_LIVE_HYBRID_TEST=1 for the synthetic live delivery-length check.")
        }
        let suite = "icrip-live-hybrid-" + UUID().uuidString
        let defaults = UserDefaults(suiteName: suite)!
        defer { defaults.removePersistentDomain(forName: suite) }
        let app = AppModel(defaults: defaults, conversationClient: CodexClient(serviceTier: "fast"), audio: MultipartAudio(), directAudio: MultipartAudio())
        defer { app.shutdown() }
        app.mode = .digitalExtremes; app.automatic = false
        // Uses only the curated job profile, with no installed preferences/resume.
        app.question = "A big part of this role involves maintaining existing websites. Can you tell us about a time you had to fix a bug or improve an existing web page? How did you approach it?"
        var wordCounts = [SpokenDelivery: Int]()
        for delivery in [SpokenDelivery.hybrid, .full] {
            app.spokenDelivery = delivery
            if delivery == .hybrid { app.suggest() }
            let deadline = Date().addingTimeInterval(90)
            while app.conversationBusy && Date() < deadline { try await Task.sleep(nanoseconds: 100_000_000) }
            XCTAssertFalse(app.conversationBusy)
            XCTAssertNil(app.conversationError)
            let text = app.conversationTips
            let words = text.split(whereSeparator: \.isWhitespace).count
            wordCounts[delivery] = words
            XCTAssertGreaterThan(words, 0)
            XCTAssertTrue(text.lowercased().contains("rz artistry"), text)
            XCTAssertTrue(text.lowercased().contains("same") && (text.lowercased().contains("slot") || text.lowercased().contains("time")), text)
            if delivery == .hybrid {
                XCTAssertLessThanOrEqual(words, 80, text)
                let bullets = text.split(separator: "\n").filter { $0.hasPrefix("- ") }
                XCTAssertEqual(bullets.count, 4, text)
                let lines = text.split(separator: "\n")
                let actionIndex = try XCTUnwrap(lines.firstIndex { $0.contains("**Action") }, text)
                let steps = lines.dropFirst(actionIndex + 1).prefix { !$0.hasPrefix("- ") }.filter {
                    $0.trimmingCharacters(in: .whitespaces).hasPrefix("- ")
                }
                XCTAssertTrue((2...3).contains(steps.count), text)
                let stepWords = steps.map { $0.trimmingCharacters(in: .whitespaces).dropFirst(2).split(whereSeparator: \.isWhitespace).count }
                XCTAssertTrue(stepWords.allSatisfy { $0 <= 10 }, text)
                XCTAssertLessThanOrEqual(stepWords.reduce(0, +), 25, text)
                XCTAssertTrue(text.lowercased().contains("atomic"), "Compaction must retain the concurrency guarantee: \(text)")
                XCTAssertTrue(text.lowercased().contains("availability"), text)
                XCTAssertTrue(text.lowercased().contains("hold"), text)
            }
            print("DELIVERY \(delivery.rawValue): \(words) words\n\(text)\n")
        }
        XCTAssertGreaterThan(try XCTUnwrap(wordCounts[.full]), try XCTUnwrap(wordCounts[.hybrid]))
    }

    /// Uses synthetic experience through the actual app pipeline; never records audio,
    /// reads a resume, or modifies the installed app's preferences.
    @MainActor func testLiveMultipartAndNewTopicWhenExplicitlyEnabled() async throws {
        guard ProcessInfo.processInfo.environment["ICRIP_LIVE_MULTIPART_TEST"] == "1" else {
            throw XCTSkip("Set ICRIP_LIVE_MULTIPART_TEST=1 for the synthetic live question-continuity check.")
        }
        let suite = "icrip-live-multipart-" + UUID().uuidString
        let defaults = UserDefaults(suiteName: suite)!
        defer { defaults.removePersistentDomain(forName: suite) }
        let app = AppModel(defaults: defaults, conversationClient: CodexClient(serviceTier: "fast"), audio: MultipartAudio(), directAudio: MultipartAudio())
        defer { app.shutdown() }
        app.mode = .technical; app.automatic = false; app.spokenDelivery = .full
        app.context = "Synthetic practice profile: On the Northstar website, I fixed an existing contact form whose submit button was unusable on mobile. I reproduced the bug at a narrow viewport, inspected the CSS, corrected the overlapping element, and retested the form at mobile and desktop widths. After the fix the button was usable at both widths."
        let original = "A big part of this role involves maintaining existing websites. Can you tell us about a time you had to fix a bug or improve an existing web page?"
        let cases: [(String, String)] = [
            ("initial-example", original),
            ("slow-final-clause", original + " How did you approach it?"),
            ("referential-followup-after-transcript-rolls", "What was the result?"),
            ("self-contained-new-question", "And what is a REST API?"),
            ("new-question-with-its-own-pronoun", "What is REST and how does it differ from GraphQL?")
        ]
        for (name, speech) in cases {
            app.received(speech); app.suggest(useTypedQuestion: false)
            let deadline = Date().addingTimeInterval(90)
            while app.conversationBusy && Date() < deadline { try await Task.sleep(nanoseconds: 100_000_000) }
            XCTAssertFalse(app.conversationBusy, name)
            XCTAssertNil(app.conversationError, name)
            let answer = app.conversationTips.lowercased()
            XCTAssertFalse(answer.isEmpty, name)
            XCTAssertFalse(answer.contains("which project") || answer.contains("which challenge") || answer.contains("referring to"), name)
            if name == "slow-final-clause" {
                XCTAssertTrue(answer.contains("northstar"), app.conversationTips)
                XCTAssertTrue(answer.contains("css") || answer.contains("overlap"), app.conversationTips)
            }
            if name == "referential-followup-after-transcript-rolls" {
                XCTAssertTrue(answer.contains("button") || answer.contains("form"), app.conversationTips)
                XCTAssertTrue(answer.contains("mobile") || answer.contains("width"), app.conversationTips)
            }
            if name.hasPrefix("self-contained") || name.hasPrefix("new-question") {
                XCTAssertTrue(answer.contains("rest"), app.conversationTips)
                XCTAssertFalse(answer.contains("northstar") || answer.contains("submit button"), app.conversationTips)
            }
            print("MULTIPART \(name)\nQUESTION: \(app.conversationQuestion)\nANSWER: \(app.conversationTips)\n")
        }
    }
}

@MainActor private final class MultipartAudio: AudioCapturing {
    var onTranscript: ((String) -> Void)?
    var onError: ((String) -> Void)?
    var onSpeechActivity: (() -> Void)?
    var onRecovery: (() -> Void)?
    func start(source: AudioSource) async throws {}
    func stop() async {}
}
