import XCTest
import AVFoundation
@testable import ICRIPCore
@testable import ICRIP

final class InterviewModeTests: XCTestCase {
    func testSpokenLayoutPreservesFactsMarkdownAndNaturalSentenceBoundaries() {
        let raw = "I worked on RZ Artistry. The slot looked open 45 seconds earlier.\n\n- **Current check:** The server checks availability and creates the hold together.\n\nA repeated payment event must be safe. That is idempotent handling."
        let formatted = SpokenScriptLayout.format(raw)
        XCTAssertTrue(formatted.contains("RZ Artistry.\nThe slot"))
        XCTAssertTrue(formatted.contains("safe.\nThat is"))
        XCTAssertTrue(formatted.contains("\n\n- **Current check:**"))
        XCTAssertEqual(formatted.split(whereSeparator: \.isWhitespace), raw.split(whereSeparator: \.isWhitespace))
        XCTAssertEqual(SpokenScriptLayout.format(formatted), formatted)
        let code = "```js\nlet a = 1; // Leave this. And this.\n```"
        XCTAssertEqual(SpokenScriptLayout.format(code), code)
        let paragraph = "I start with the user.\n\nAt RZ Artistry, availability could change. The server must check before writing."
        let hybrid = SpokenScriptLayout.format(paragraph, delivery: .hybrid)
        XCTAssertTrue(hybrid.contains("- At **RZ Artistry**"))
        XCTAssertTrue(hybrid.contains("The server must check before writing."))
        XCTAssertEqual(hybrid.replacingOccurrences(of: "**", with: "").replacingOccurrences(of: "- ", with: "").split(whereSeparator: \.isWhitespace), paragraph.split(whereSeparator: \.isWhitespace))
    }
    @MainActor func testDeliverySwitchReanswersWholeQuestionAndPersistsWithoutChangingProfile() async throws {
        let fixture = InterviewFixture(); defer { fixture.cleanup() }
        fixture.defaults.set("Original notes", forKey: "context")
        let client = InterviewClient()
        let app = fixture.app(client: client)
        defer { app.shutdown() }
        XCTAssertEqual(app.spokenDelivery, .hybrid)
        app.question = "Explain booking conflicts and how you would test simultaneous requests."
        app.suggest()
        try await waitUntil { client.prompts.count == 1 }
        XCTAssertTrue(client.prompts[0].contains("DELIVERY: HYBRID"))
        client.finish("Old hybrid answer")
        try await waitUntil { !app.conversationBusy }
        app.spokenDelivery = .full
        XCTAssertEqual(app.conversationTips, "")
        try await waitUntil { client.prompts.count == 2 }
        let data = try payload(client.prompts[1])
        XCTAssertEqual(data["question"], app.question)
        XCTAssertEqual(data["answer_delivery"], "Full script")
        XCTAssertEqual(data["previous_answer_for_followup"], "")
        XCTAssertTrue(client.prompts[1].contains("DELIVERY: FULL SCRIPT"))
        client.finish("A new full script")
        try await waitUntil { !app.conversationBusy }
        XCTAssertEqual(app.conversationTips, "A new full script")
        XCTAssertEqual(fixture.defaults.string(forKey: "context"), "Original notes")
        let restored = fixture.app(client: InterviewClient())
        defer { restored.shutdown() }
        XCTAssertEqual(restored.spokenDelivery, .full)
    }

    func testSpokenDeliveryPolicyReachesBothProviderFormatsButNotCoding() throws {
        for style in SpokenDelivery.allCases {
            let system = Prompt.resolvedSystem(mode: .digitalExtremes, custom: "CUSTOM", delivery: style)
            let codex = Prompt.make(mode: .digitalExtremes, language: "", context: "", question: "What is middleware?", transcript: "", systemPrompt: "CUSTOM", delivery: style)
            let fast = Prompt.fastConversation(context: "", resume: "", question: "What is middleware?", transcript: "", previousAnswer: "", codingContext: "", mode: .digitalExtremes, delivery: style)
            XCTAssertTrue(codex.hasPrefix(system))
            XCTAssertEqual(try payload(fast)["answer_delivery"], style.rawValue)
            XCTAssertTrue(system.contains(style.instructions))
            XCTAssertTrue(system.contains(DigitalExtremesProfile.rolePolicy))
            XCTAssertTrue(system.contains("never output\ncode, pseudocode"))
            XCTAssertFalse(Prompt.resolvedSystem(mode: .coding, delivery: style).contains("SPOKEN DELIVERY POLICY"))
        }
        let personal = DigitalExtremesProfile.candidate
        XCTAssertTrue(personal.contains("missing session\n  links and inconsistent timestamps"))
        XCTAssertTrue(personal.contains("141 automated tests"))
        XCTAssertTrue(personal.contains("200+ patients"))
        XCTAssertFalse(personal.contains("PHP/Laravel"))
    }

    func testJobProfileIsIsolatedAndRespectsPersonalContextSetting() throws {
        let prompt = Prompt.make(mode: .digitalExtremes, language: "Python", context: "Saved notes",
                                 question: "Tell me about a project", transcript: "", resume: "Saved resume",
                                 codingContext: "Old code")
        let data = try payload(prompt)
        XCTAssertTrue(data["candidate_profile"]!.contains("RZ Artistry"))
        XCTAssertTrue(data["candidate_profile"]!.contains("942,000+"))
        XCTAssertTrue(data["job_context"]!.contains("Purolator Inc"))
        XCTAssertTrue(data["job_context"]!.contains("Ataccama DQ&C/RDM"))
        XCTAssertFalse(data["job_context"]!.contains("Laravel"))
        XCTAssertEqual(data["personal_context"], "", "Older global notes must not contaminate this variant")
        XCTAssertEqual(data["resume_text"], "")
        XCTAssertFalse(prompt.contains("Saved resume"))
        XCTAssertEqual(data["current_coding_solution"], "")
        XCTAssertTrue(prompt.contains("Never output\ncode, pseudocode"))
        XCTAssertTrue(prompt.contains(DigitalExtremesProfile.rolePolicy))
        XCTAssertTrue(prompt.contains(DigitalExtremesProfile.experiencePolicy))
        let fast = try payload(Prompt.fastConversation(context: "Old web resume facts", resume: "Old application",
            question: "AI inventory?", transcript: "", previousAnswer: "", codingContext: "", mode: .digitalExtremes))
        XCTAssertEqual(fast["candidate_profile"], data["candidate_profile"])
        XCTAssertEqual(fast["personal_context"], "")
        XCTAssertEqual(fast["resume_text"], "")
        let other = try payload(Prompt.make(mode: .technical, language: "Python", context: "", question: "REST?", transcript: ""))
        XCTAssertNil(other["candidate_profile"]); XCTAssertNil(other["job_context"])
        let privateProfile = try payload(Prompt.make(mode: .digitalExtremes, language: "", context: "Private",
            question: "REST?", transcript: "", resume: "Private resume", references: ReferenceContext(includePersonalContext: false)))
        XCTAssertEqual(privateProfile["candidate_profile"], "")
        XCTAssertEqual(privateProfile["personal_context"], "")
        XCTAssertEqual(privateProfile["resume_text"], "")
        XCTAssertNotNil(privateProfile["job_context"])
        XCTAssertFalse(Prompt.resolvedSystem(mode: .digitalExtremes, custom: "CUSTOM", references: ReferenceContext(includePersonalContext: false)).contains(DigitalExtremesProfile.experiencePolicy))
        XCTAssertFalse(privateProfile["job_context"]!.contains("Wilson Feng"))
    }

    @MainActor func testLegacyWebPromptMigrationPreservesOtherSettingsAndLaterEdits() {
        let fixture = InterviewFixture(); defer { fixture.cleanup() }
        let old = "You help a co-op student answer a Digital Extremes Web Developer interview aloud.\nOld web rules"
        fixture.defaults.set([AnswerMode.digitalExtremes.rawValue: old, AnswerMode.math.rawValue: "Keep math"], forKey: "systemPrompts")
        fixture.defaults.set(AnswerMode.digitalExtremes.rawValue, forKey: "answerTemplate")
        fixture.defaults.set("Keep my original notes", forKey: "context")
        fixture.defaults.set("Keep my original resume", forKey: "resume")
        let app = fixture.app(client: InterviewClient()); defer { app.shutdown() }
        XCTAssertEqual(app.mode.displayName, "Purolator Governance")
        XCTAssertEqual(app.mode.rawValue, "Digital Extremes")
        XCTAssertEqual(app.systemPrompt, DigitalExtremesProfile.instructions)
        XCTAssertEqual(fixture.defaults.string(forKey: "legacyDigitalExtremesPrompt"), old)
        XCTAssertEqual(app.systemPrompts[AnswerMode.math.rawValue], "Keep math")
        XCTAssertEqual(app.context, "Keep my original notes")
        XCTAssertEqual(app.resume, "Keep my original resume")
        app.systemPrompt = "My new governance speaking style"
        let restored = fixture.app(client: InterviewClient()); defer { restored.shutdown() }
        XCTAssertEqual(restored.systemPrompt, "My new governance speaking style")
        XCTAssertEqual(fixture.defaults.string(forKey: "legacyDigitalExtremesPrompt"), old)
    }

    func testTurnBufferKeepsSetupAcrossRevisionsAndRollingWindows() {
        var turn = SpeechTurnBuffer()
        turn.update("We maintain a local booking site. How would you")
        turn.update("We maintain a local booking site. How would you fix it on mobile and check payments?")
        XCTAssertTrue(turn.pending.hasPrefix("We maintain a local booking site."))
        turn.commit(turn.latest)
        turn.update("We maintain a local booking site. How would you fix it on mobile and check payments? And what about slow connections?")
        XCTAssertEqual(turn.pending, "And what about slow connections?")
        turn.reset(to: "An older question. We need localization readiness.")
        turn.update("We need localization readiness. How would you test long labels?")
        XCTAssertEqual(turn.pending, "How would you test long labels?")
        turn.reset(to: "Tell me about RZ Artistry")
        turn.update("Tell me about RZ artistry. What did you maintain?")
        XCTAssertEqual(turn.pending, "What did you maintain?")
    }

    @MainActor func testLongQuestionAndContinuationRetainAllDetailsWithoutOldDrafts() async throws {
        let fixture = InterviewFixture(); defer { fixture.cleanup() }
        let client = InterviewClient()
        let app = fixture.app(client: client)
        defer { app.shutdown() }
        app.listening = true; app.automatic = true; app.answerPause = 0.8
        let setup = "Our marketing team needs translated booking pages for customers on slow mobile connections. " + String(repeating: "There are service descriptions and long labels to consider. ", count: 48)
        app.received(setup)
        try await Task.sleep(nanoseconds: 400_000_000) // A natural pause inside a ~30-second question.
        XCTAssertTrue(client.prompts.isEmpty)
        let complete = setup + "How would you build and maintain this, and how would you test payments?"
        app.received(complete)
        try await waitUntil { client.prompts.count == 1 }
        var data = try payload(client.prompts[0])
        XCTAssertEqual(data["question"], complete)
        XCTAssertEqual(data["recent_transcript"], complete)
        XCTAssertEqual(app.conversationQuestion, complete, "The display must not truncate to a final 160-character fragment")
        client.finish("First complete answer")
        try await waitUntil { !app.conversationBusy }
        app.received(complete + " Also, the owner updates prices every week, so how would that affect your approach?")
        XCTAssertEqual(app.conversationTips, "", "Old response artifacts clear as the question continues")
        try await waitUntil { client.prompts.count == 2 }
        data = try payload(client.prompts[1])
        XCTAssertTrue(data["recent_transcript"]!.contains("translated booking pages"))
        XCTAssertTrue(data["recent_transcript"]!.contains("test payments"))
        XCTAssertEqual(data["recent_question_context"], complete)
        XCTAssertTrue(data["question"]!.contains("owner updates prices"))
        client.finish("One revised answer covering localization, payments, and owner updates")
        try await waitUntil { !app.conversationBusy }
        XCTAssertEqual(app.conversationTips, "One revised answer covering localization, payments, and owner updates")
        XCTAssertFalse(app.conversationTips.contains("First complete answer"))
    }

    @MainActor func testSpeechActivityDelaysAnswerUntilActualPause() async throws {
        let fixture = InterviewFixture(); defer { fixture.cleanup() }
        let client = InterviewClient(); let audio = InterviewAudio()
        let app = fixture.app(client: client, audio: audio)
        defer { app.shutdown() }
        app.listening = true; app.automatic = true; app.answerPause = 0.8
        app.received("What would you do for a responsive booking page")
        try await Task.sleep(nanoseconds: 500_000_000)
        audio.onSpeechActivity?() // Voice continues even before recognition has new words.
        try await Task.sleep(nanoseconds: 500_000_000)
        XCTAssertTrue(client.prompts.isEmpty)
        try await waitUntil { client.prompts.count == 1 }
        client.finish("Answer after voice stopped")
    }

    @MainActor func testSlowMultipartQuestionStaysPrimaryAfterEachDraftCompletes() async throws {
        let fixture = InterviewFixture(); defer { fixture.cleanup() }
        let client = InterviewClient(); let app = fixture.app(client: client)
        defer { app.shutdown() }
        app.listening = true; app.answerPause = 0.8
        let parts = [
            "A big part of this role involves maintaining existing websites.",
            "Can you tell us about a time you had to fix a bug or improve an existing web page?",
            "How did you approach it?"
        ]
        var speech = ""
        for (index, part) in parts.enumerated() {
            speech += (speech.isEmpty ? "" : " ") + part
            app.received(speech)
            try await waitUntil { client.prompts.count == index + 1 }
            let data = try payload(client.prompts[index])
            XCTAssertEqual(data["question"], speech, "An answer completing between clauses must not discard the setup")
            XCTAssertEqual(data["latest_speech"], part)
            XCTAssertEqual(app.conversationQuestion, speech)
            client.finish("Draft \(index)")
            try await waitUntil { !app.conversationBusy }
        }
        let newQuestion = "And what is a REST API?"
        app.received(speech + " " + newQuestion)
        try await waitUntil { client.prompts.count == 4 }
        XCTAssertEqual(try payload(client.prompts[3])["question"], newQuestion)
        XCTAssertEqual(app.conversationQuestion, newQuestion)
        client.finish("REST explanation")
    }

    @MainActor func testCanceledDraftRetainsSetupWhenTranscriptWindowDropsIt() async throws {
        let fixture = InterviewFixture(); defer { fixture.cleanup() }
        let client = InterviewClient(); client.delayCancellation = true
        let app = fixture.app(client: client)
        defer { app.shutdown() }
        app.listening = true; app.answerPause = 0.8
        let original = "Can you tell us about a time you had to fix a bug or improve an existing web page?"
        app.received(original)
        try await waitUntil { client.prompts.count == 1 }
        app.received("How did you approach it?")
        try await waitUntil { client.prompts.count == 2 }
        let data = try payload(client.prompts[1])
        XCTAssertEqual(data["question"], original + " How did you approach it?")
        XCTAssertEqual(data["recent_transcript"], "How did you approach it?")
        XCTAssertEqual(data["latest_speech"], "How did you approach it?")
        XCTAssertEqual(client.maxConcurrent, 1)
        client.finish("A single answer about improving the existing page and the approach")
        try await waitUntil { !app.conversationBusy }
        XCTAssertFalse(app.conversationTips.contains("STALE"))
        app.spokenDelivery = .full
        try await waitUntil { client.prompts.count == 3 }
        XCTAssertEqual(try payload(client.prompts[2])["question"], data["question"])
        XCTAssertEqual(try payload(client.prompts[2])["latest_speech"], data["latest_speech"])
        client.finish("Full script for the entire question")
    }

    @MainActor func testDirectAskPreemptsBothLanesAndRestoresAutoWithoutReplayingMeeting() async throws {
        let fixture = InterviewFixture(); defer { fixture.cleanup() }
        let client = InterviewClient(); client.delayCancellation = true
        let coding = InterviewClient(); let mic = InterviewAudio()
        let app = fixture.app(client: client, coding: coding, direct: mic)
        defer { app.shutdown() }
        app.listening = true; app.automatic = true; app.answerPause = 0.8
        app.received("How do you maintain a production website?")
        try await waitUntil { client.prompts.count == 1 }
        app.toggleDirectAsk()
        try await waitUntil { mic.starts.count == 1 }
        XCTAssertTrue(app.automatic, "Override must preserve the user's Auto preference")
        mic.onTranscript?("Use RZ Artistry and explain the owner feedback")
        app.submitDirectAsk()
        app.received("Unrelated meeting speech while direct request is active")
        try await waitUntil { client.prompts.count == 2 }
        XCTAssertEqual(client.maxConcurrent, 1, "Replacement must wait for canceled provider cleanup")
        let data = try payload(client.prompts[1])
        XCTAssertEqual(data["question"], "Use RZ Artistry and explain the owner feedback")
        XCTAssertFalse(data["recent_transcript"]!.contains("Unrelated meeting"))
        XCTAssertFalse(app.conversationTips.contains("STALE"))
        client.finish("A grounded RZ Artistry answer")
        try await waitUntil { !app.conversationBusy }
        XCTAssertEqual(app.conversationTips, "A grounded RZ Artistry answer")
        app.stopDirectAsk()
        try await Task.sleep(nanoseconds: 900_000_000)
        XCTAssertEqual(client.prompts.count, 2, "Speech heard during override must not replay")
        app.received("Unrelated meeting speech while direct request is active How would you check mobile layouts?")
        try await waitUntil { client.prompts.count == 3 }
        XCTAssertEqual(try payload(client.prompts[2])["question"], "How would you check mobile layouts?")
        client.finish("New automatic answer")

        // A separate in-flight coding request must also yield to Direct Ask.
        app.automatic = false; app.mode = .coding; app.question = "Build a form"; app.solve()
        try await waitUntil { coding.prompts.count == 1 }
        app.toggleDirectAsk()
        XCTAssertFalse(app.busy); XCTAssertGreaterThan(coding.cancellations, 0)
    }

    @MainActor func testDirectAskReusesExistingMicrophoneAndDoesNotStopIt() async throws {
        let fixture = InterviewFixture(); defer { fixture.cleanup() }
        let client = InterviewClient(); let audio = InterviewAudio(); let direct = InterviewAudio()
        let app = fixture.app(client: client, audio: audio, direct: direct)
        defer { app.shutdown() }
        app.source = .microphone
        app.toggleAudio()
        try await waitUntil { app.listening }
        audio.onTranscript?("Earlier microphone conversation")
        app.toggleDirectAsk()
        XCTAssertTrue(direct.starts.isEmpty, "Do not open another microphone engine")
        audio.onTranscript?("Earlier microphone conversation Please explain API validation")
        app.submitDirectAsk()
        try await waitUntil { client.prompts.count == 1 }
        XCTAssertEqual(try payload(client.prompts[0])["question"], "Please explain API validation")
        client.finish("A direct technical explanation")
        try await waitUntil { !app.conversationBusy }
        app.stopDirectAsk()
        XCTAssertTrue(app.listening)
        XCTAssertEqual(audio.stops, 0, "Stopping Direct Ask must leave the existing mic listener alone")
    }

    @MainActor func testMicFailureKeepsPriorityAndAllowsTypedQuestion() async throws {
        let fixture = InterviewFixture(); defer { fixture.cleanup() }
        let client = InterviewClient(); let mic = InterviewAudio()
        mic.startError = ICRIPError.message("Microphone access denied")
        let app = fixture.app(client: client, direct: mic)
        defer { app.shutdown() }
        app.toggleDirectAsk()
        try await waitUntil { app.directAskError != nil }
        XCTAssertTrue(app.directAskActive)
        app.directQuestion = "How do you approach debugging a form?"
        app.submitDirectAsk()
        try await waitUntil { client.prompts.count == 1 }
        client.finish("A useful typed answer")
        try await waitUntil { !app.conversationBusy }
        XCTAssertEqual(app.conversationTips, "A useful typed answer")
        app.stopDirectAsk()
        XCTAssertFalse(app.directAskActive)
    }

    @MainActor func testModeSwitchStopsDirectAskAndDoesNotOverwriteSavedProfile() async throws {
        let fixture = InterviewFixture(); defer { fixture.cleanup() }
        fixture.defaults.set("Keep my context", forKey: "context")
        fixture.defaults.set("Keep my resume", forKey: "resume")
        let app = fixture.app(client: InterviewClient())
        defer { app.shutdown() }
        app.toggleDirectAsk(); app.mode = .math
        XCTAssertFalse(app.directAskActive)
        XCTAssertEqual(app.context, "Keep my context")
        XCTAssertEqual(app.resume, "Keep my resume")
    }

    func testActivityDetectsSpeechButNotQuietBuffers() throws {
        let format = try XCTUnwrap(AVAudioFormat(standardFormatWithSampleRate: 48000, channels: 1))
        let buffer = try XCTUnwrap(AVAudioPCMBuffer(pcmFormat: format, frameCapacity: 1024))
        buffer.frameLength = 1024
        let samples = try XCTUnwrap(buffer.floatChannelData)[0]
        for index in 0..<1024 { samples[index] = 0.001 }
        XCTAssertFalse(SpeechActivity.detected(in: buffer))
        for index in 0..<1024 { samples[index] = 0.1 }
        XCTAssertTrue(SpeechActivity.detected(in: buffer))
    }

    private func payload(_ prompt: String) throws -> [String: String] {
        let line = try XCTUnwrap(prompt.split(separator: "\n").last)
        return try XCTUnwrap(JSONSerialization.jsonObject(with: Data(line.utf8)) as? [String: String])
    }

    @MainActor private func waitUntil(_ condition: () -> Bool) async throws {
        for _ in 0..<200 {
            if condition() { return }
            try await Task.sleep(nanoseconds: 10_000_000)
        }
        XCTFail("Timed out waiting for test state")
        throw ICRIPError.message("Test state did not arrive")
    }
}

@MainActor private struct InterviewFixture {
    let suite = "icrip-interview-test-" + UUID().uuidString
    let defaults: UserDefaults
    init() { defaults = UserDefaults(suiteName: suite)! }
    func app(client: InterviewClient, coding: InterviewClient? = nil,
             audio: InterviewAudio? = nil, direct: InterviewAudio? = nil) -> AppModel {
        let app = AppModel(defaults: defaults, codingClient: coding ?? InterviewClient(), conversationClient: client,
                           audio: audio ?? InterviewAudio(), directAudio: direct ?? InterviewAudio())
        app.mode = .digitalExtremes
        return app
    }
    func cleanup() { defaults.removePersistentDomain(forName: suite) }
}

@MainActor private final class InterviewAudio: AudioCapturing {
    var onTranscript: ((String) -> Void)?
    var onError: ((String) -> Void)?
    var onSpeechActivity: (() -> Void)?
    var onRecovery: (() -> Void)?
    var starts = [AudioSource](); var stops = 0
    var startError: Error?
    func start(source: AudioSource) async throws {
        starts.append(source)
        if let startError { throw startError }
    }
    func stop() async { stops += 1 }
}

@MainActor private final class InterviewClient: AnswerGenerating {
    var prompts = [String](); var cancellations = 0
    var concurrent = 0; var maxConcurrent = 0
    var delayCancellation = false
    private var pending: CheckedContinuation<String, Error>?
    func answer(executable: String, prompt: String, image: Data?, model: String, effort: String) async throws -> String {
        prompts.append(prompt); concurrent += 1; maxConcurrent = max(maxConcurrent, concurrent)
        defer { concurrent -= 1 }
        return try await withCheckedThrowingContinuation { pending = $0 }
    }
    func finish(_ text: String) { let saved = pending; pending = nil; saved?.resume(returning: text) }
    func cancel() {
        guard let saved = pending else { return }
        pending = nil; cancellations += 1
        if delayCancellation {
            Task {
                try? await Task.sleep(nanoseconds: 100_000_000)
                saved.resume(returning: "STALE canceled provider output")
            }
        } else { saved.resume(throwing: CancellationError()) }
    }
}
