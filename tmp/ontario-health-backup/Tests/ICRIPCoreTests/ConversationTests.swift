import XCTest
@testable import ICRIPCore
@testable import ICRIP

final class ConversationTests: XCTestCase {
    func testEnvironmentParsingDoesNotExecuteOrExpandValues() {
        let source = "# ignored\nexport ELEVENLABS_API_KEY = 'literal-$(touch nope)'\nOTHER=unused"
        XCTAssertEqual(EnvironmentFile.value("ELEVENLABS_API_KEY", in: source), "literal-$(touch nope)")
        XCTAssertNil(EnvironmentFile.value("MISSING", in: source))
        XCTAssertEqual(EnvironmentFile.value("KEY", in: "KEY=value # comment"), "value")
        XCTAssertNil(EnvironmentFile.value("KEY", in: "KEY=\"\""))
    }

    func testFastPromptKeepsProfileAndBoundsTransientHistory() throws {
        let prompt = Prompt.fastConversation(context: "Backend engineer", resume: "Built a compiler",
            question: "Explain duplicates", transcript: String(repeating: "x", count: 14000) + "LATEST",
            previousAnswer: String(repeating: "p", count: 9000), codingContext: "Hash map")
        let object = try XCTUnwrap(JSONSerialization.jsonObject(with: Data(prompt.utf8)) as? [String: String])
        XCTAssertEqual(object["resume_text"], "Built a compiler")
        XCTAssertEqual(object["recent_transcript"]?.count, 12000)
        XCTAssertTrue(object["recent_transcript"]!.hasSuffix("LATEST"))
        XCTAssertEqual(object["previous_answer_for_followup"]?.count, 1200)
        XCTAssertTrue(Prompt.conversationSystem.contains("do not write a plausible"))
    }

    func testCodexConversationUsesSameBoundedContextAsFastProvider() throws {
        let experience = "Learned to separate feedback from measured impact."
        let resume = "Aurora: inverted index for personal notes."
        let transcript = String(repeating: "Old discussion. ", count: 1800) + "Latest: what did you learn?"
        let previous = String(repeating: "Previous tip. ", count: 1600)
        let fast = Prompt.fastConversation(context: experience, resume: resume, question: "What did you learn?",
            transcript: transcript, previousAnswer: previous, codingContext: "A hash map")
        let codex = Prompt.make(mode: .conversation, language: "Python", context: experience,
            question: "What did you learn?", transcript: transcript, previousAnswer: previous,
            resume: resume, codingContext: "A hash map")
        XCTAssertTrue(codex.hasSuffix(fast))
        XCTAssertTrue(codex.contains("SPOKEN DELIVERY POLICY"))
        XCTAssertTrue(codex.contains("DELIVERY: HYBRID"))
        XCTAssertTrue(codex.contains("thought on each line"))
        XCTAssertTrue(codex.contains("Explain an unfamiliar concept in plain words"))
        XCTAssertFalse(codex.contains("at least 1 brief question"))
        XCTAssertFalse(codex.contains("Clarifying questions"))
        XCTAssertTrue(codex.contains("Use the attached problem image"))
        XCTAssertLessThan(codex.count, 24000)
        let data = try XCTUnwrap(JSONSerialization.jsonObject(with: Data(fast.utf8)) as? [String: String])
        XCTAssertEqual(data["personal_context"], experience)
        XCTAssertEqual(data["resume_text"], resume)
        XCTAssertTrue(data["recent_transcript"]!.hasSuffix("Latest: what did you learn?"))
    }

    func testLargerSavedProfileIncludesFactsBeyondFormerCutoffs() throws {
        let context = String(repeating: "x", count: 13000) + "Learned to validate assumptions."
        let resume = String(repeating: "y", count: 34000) + "Aurora: consistent token normalization."
        for mode in AnswerMode.allCases {
            let prompt = Prompt.make(mode: mode, language: "Python", context: context,
                                     question: "What did you learn?", transcript: "", resume: resume)
            let object = try XCTUnwrap(JSONSerialization.jsonObject(with: Data(String(prompt.split(separator: "\n").last!).utf8)) as? [String: String])
            if mode == .digitalExtremes {
                XCTAssertEqual(object["personal_context"], "")
                XCTAssertEqual(object["resume_text"], "")
                XCTAssertEqual(object["candidate_profile"], DigitalExtremesProfile.candidate)
            } else {
                XCTAssertEqual(object["personal_context"], context)
                XCTAssertEqual(object["resume_text"], resume)
            }
        }
        let bounded = Prompt.fastConversation(context: String(repeating: "x", count: 80000),
            resume: String(repeating: "y", count: 100000), question: "Question", transcript: "",
            previousAnswer: "", codingContext: "")
        let object = try XCTUnwrap(JSONSerialization.jsonObject(with: Data(bounded.utf8)) as? [String: String])
        XCTAssertEqual(object["personal_context"]?.count, Prompt.contextLimit)
        XCTAssertEqual(object["resume_text"]?.count, Prompt.resumeLimit)
    }

    @MainActor func testProfileReuseResendsUpdatesClearsAndNewSession() async throws {
        let fixture = try ConversationFixture()
        defer { fixture.cleanup() }
        var sockets = [MockConversationSocket]()
        let client = ElevenLabsClient(defaults: fixture.defaults, api: { request in
            let data = Data((request.url!.path.hasSuffix("create") ?
                "{\"agent_id\":\"agent_test\"}" : "{\"signed_url\":\"wss://api.elevenlabs.io/test\"}").utf8)
            return (data, HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!)
        }, socketFactory: { _ in
            let socket = MockConversationSocket()
            socket.push(["type": "conversation_initiation_metadata"])
            sockets.append(socket)
            return socket
        })
        defer { client.cancel() }
        func send(context: String, resume: String) async throws -> [String: String] {
            try await client.warm(environmentFile: fixture.file.path, model: "gpt-6-luna", effort: "low")
            let socket = try XCTUnwrap(sockets.last)
            let count = socket.userMessages.count
            let prompt = Prompt.fastConversation(context: context, resume: resume,
                question: "What did you learn?", transcript: "Current question", previousAnswer: "Last tip", codingContext: "Hash map")
            let task = Task { try await client.answer(executable: fixture.file.path, prompt: prompt,
                image: nil, model: "gpt-6-luna", effort: "low") }
            for _ in 0..<200 where socket.userMessages.count == count { await Task.yield() }
            let message = try XCTUnwrap(socket.userMessages.last)
            socket.push(["type": "agent_response", "agent_response_event": ["agent_response": "- Synthetic answer"]])
            _ = try await task.value
            return try XCTUnwrap(JSONSerialization.jsonObject(with: Data(message.utf8)) as? [String: String])
        }
        let initial = try await send(context: "Learning: validate assumptions", resume: "Project Aurora")
        XCTAssertEqual(initial["resume_text"], "Project Aurora")
        let reused = try await send(context: "Learning: validate assumptions", resume: "Project Aurora")
        XCTAssertNil(reused["resume_text"]); XCTAssertNil(reused["personal_context"])
        XCTAssertEqual(reused["question"], "What did you learn?")
        XCTAssertEqual(reused["current_coding_solution"], "Hash map")
        let updated = try await send(context: "New experience", resume: "Project Borealis")
        XCTAssertEqual(updated["personal_context"], "New experience")
        XCTAssertEqual(updated["resume_text"], "Project Borealis")
        let cleared = try await send(context: "", resume: "")
        XCTAssertEqual(cleared["personal_context"], "")
        XCTAssertEqual(cleared["resume_text"], "")
        client.cancel()
        let fresh = try await send(context: "", resume: "")
        XCTAssertEqual(sockets.count, 2)
        XCTAssertEqual(fresh["personal_context"], "")
        XCTAssertEqual(fresh["resume_text"], "")
    }

    @MainActor func testStreamingPingsConnectionReuseAndCancellation() async throws {
        let fixture = try ConversationFixture()
        defer { fixture.cleanup() }
        let socket = MockConversationSocket()
        socket.push(["type": "conversation_initiation_metadata"])
        var apiPaths = [String]()
        var creates = 0
        let client = ElevenLabsClient(defaults: fixture.defaults, api: { request in
            apiPaths.append(request.url!.path)
            XCTAssertEqual(request.value(forHTTPHeaderField: "xi-api-key"), "synthetic-key")
            let data: Data
            if request.url!.path.hasSuffix("create") {
                creates += 1
                let body = try XCTUnwrap(JSONSerialization.jsonObject(with: request.httpBody!) as? [String: Any])
                let config = try XCTUnwrap(body["conversation_config"] as? [String: Any])
                XCTAssertEqual((config["conversation"] as? [String: Any])?["text_only"] as? Bool, true)
                let platform = try XCTUnwrap(body["platform_settings"] as? [String: Any])
                XCTAssertEqual((platform["auth"] as? [String: Any])?["enable_auth"] as? Bool, true)
                XCTAssertFalse(String(decoding: request.httpBody!, as: UTF8.self).contains("synthetic-key"))
                data = Data("{\"agent_id\":\"agent_test\"}".utf8)
            } else { data = Data("{\"signed_url\":\"wss://api.elevenlabs.io/test?token=secret-signature\"}".utf8) }
            return (data, HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!)
        }, socketFactory: { _ in socket })
        var partials = [String]()
        client.onPartial = { partials.append($0) }
        try await client.warm(environmentFile: fixture.file.path, model: "gpt-5.6-luna", effort: "low")
        let first = Task { try await client.answer(executable: fixture.file.path, prompt: "question one", image: nil, model: "gpt-5.6-luna", effort: "low") }
        for _ in 0..<200 where socket.userMessages.count < 1 { await Task.yield() }
        XCTAssertEqual(socket.userMessages, ["question one"])
        socket.push(["type": "ping", "ping_event": ["event_id": 7]])
        socket.push(["type": "agent_chat_response_part", "text_response_part": ["type": "start", "response_id": "one"]])
        socket.push(["type": "agent_chat_response_part", "text_response_part": ["type": "delta", "text": "Useful ", "response_id": "one"]])
        socket.push(["type": "agent_chat_response_part", "text_response_part": ["type": "delta", "text": "answer.", "response_id": "one"]])
        for _ in 0..<200 where partials.count < 2 { await Task.yield() }
        XCTAssertEqual(partials, ["Useful ", "Useful answer."])
        XCTAssertTrue(socket.sent.contains { $0["type"] as? String == "pong" && $0["event_id"] as? Int == 7 })
        socket.push(["type": "agent_response", "agent_response_event": ["agent_response": "Useful answer.", "response_id": "one"]])
        let answer = try await first.value
        XCTAssertEqual(answer, "Useful answer.")
        let second = Task { try await client.answer(executable: fixture.file.path, prompt: "follow-up", image: nil, model: "gpt-5.6-luna", effort: "low") }
        for _ in 0..<200 where socket.userMessages.count < 2 { await Task.yield() }
        XCTAssertEqual(creates, 1)
        XCTAssertEqual(apiPaths.count, 2, "Warm follow-ups must not repeat REST authentication or agent creation")
        client.cancel()
        do { _ = try await second.value; XCTFail("Expected cancellation") }
        catch { XCTAssertTrue(error is CancellationError) }
        XCTAssertTrue(socket.closed)
        XCTAssertFalse(String(describing: fixture.defaults.dictionaryRepresentation()).contains("synthetic-key"))
    }

    @MainActor func testHTTPFailureDoesNotRevealSecrets() async throws {
        let fixture = try ConversationFixture()
        defer { fixture.cleanup() }
        let client = ElevenLabsClient(defaults: fixture.defaults, api: { request in
            (Data("{\"error\":\"synthetic-key secret-signature\"}".utf8), HTTPURLResponse(url: request.url!, statusCode: 401, httpVersion: nil, headerFields: nil)!)
        }, socketFactory: { _ in XCTFail("Must not connect after auth failure"); return MockConversationSocket() })
        do {
            _ = try await client.answer(executable: fixture.file.path, prompt: "test", image: nil, model: "gpt-5.6-luna", effort: "low")
            XCTFail("Expected authentication failure")
        } catch {
            XCTAssertTrue(error.localizedDescription.contains("401"))
            XCTAssertFalse(error.localizedDescription.contains("synthetic-key"))
            XCTAssertFalse(error.localizedDescription.contains("secret-signature"))
        }
    }

    @MainActor func testHistoryRotatesAfterEightAnswersWithoutCreatingAnotherAgent() async throws {
        let fixture = try ConversationFixture()
        defer { fixture.cleanup() }
        let firstSocket = MockConversationSocket(); let secondSocket = MockConversationSocket()
        for socket in [firstSocket, secondSocket] { socket.push(["type": "conversation_initiation_metadata"]) }
        var connections = 0; var creates = 0; var signedRequests = 0
        let client = ElevenLabsClient(defaults: fixture.defaults, api: { request in
            let text: String
            if request.url!.path.hasSuffix("create") { creates += 1; text = "{\"agent_id\":\"agent_test\"}" }
            else { signedRequests += 1; text = "{\"signed_url\":\"wss://api.elevenlabs.io/test\"}" }
            return (Data(text.utf8), HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!)
        }, socketFactory: { _ in connections += 1; return connections == 1 ? firstSocket : secondSocket })
        defer { client.cancel() }
        for i in 1...9 {
            let socket = i <= 8 ? firstSocket : secondSocket
            let count = socket.userMessages.count
            let task = Task { try await client.answer(executable: fixture.file.path, prompt: "question \(i)", image: nil, model: "gpt-5.6-luna", effort: "low") }
            for _ in 0..<200 where socket.userMessages.count == count { await Task.yield() }
            XCTAssertEqual(socket.userMessages.count, count + 1)
            socket.push(["type": "agent_response", "agent_response_event": ["agent_response": "answer \(i)"]])
            let answer = try await task.value
            XCTAssertEqual(answer, "answer \(i)")
            if i == 8 { XCTAssertTrue(firstSocket.closed) }
        }
        XCTAssertEqual(connections, 2); XCTAssertEqual(signedRequests, 2); XCTAssertEqual(creates, 1)
    }

    @MainActor func testAutomaticFollowupsSupersedeWithoutTwelveSecondWait() async throws {
        let suite = "icrip-auto-test-" + UUID().uuidString
        let defaults = UserDefaults(suiteName: suite)!
        defer { defaults.removePersistentDomain(forName: suite) }
        let client = SchedulingAnswerClient()
        let app = AppModel(defaults: defaults, conversationClient: client)
        app.listening = true; app.automatic = true; app.answerPause = 0.8
        let start = Date()
        app.received("Explain why a hash map is useful here")
        try await Task.sleep(nanoseconds: 200_000_000)
        XCTAssertEqual(client.prompts.count, 0)
        app.received("Explain why a hash map is useful here") // Identical partial must not restart debounce.
        try await Task.sleep(nanoseconds: 700_000_000)
        XCTAssertEqual(client.prompts.count, 1)
        XCTAssertLessThan(Date().timeIntervalSince(start), 1.5)
        app.received("Explain why a hash map is useful here. How do you handle duplicates?")
        try await Task.sleep(nanoseconds: 900_000_000)
        XCTAssertEqual(client.prompts.count, 2)
        XCTAssertTrue(client.prompts.last!.contains("How do you handle duplicates?"))
        XCTAssertEqual(client.cancellations, 1)
        client.finish("Check before inserting the current index.")
        for _ in 0..<200 where app.conversationBusy { await Task.yield() }
        XCTAssertEqual(app.conversationTips, "Check before inserting the current index.")
        XCTAssertFalse(app.conversationBusy)
        app.shutdown()
    }

    @MainActor func testLiveConversationLatencyWhenEnabled() async throws {
        guard ProcessInfo.processInfo.environment["ICRIP_LIVE_CONVERSATION_TEST"] == "1" else {
            throw XCTSkip("Set ICRIP_LIVE_CONVERSATION_TEST=1 to benchmark synthetic questions with ElevenLabs and Codex.")
        }
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        let file = root.appendingPathComponent(".env.local").path
        let defaults = UserDefaults(suiteName: "co.icrip.desktop")!
        let client = ElevenLabsClient(defaults: defaults)
        defer { client.cancel() }
        try await client.warm(environmentFile: file, model: "gpt-5.6-luna", effort: "low")
        let cases: [(String, String, String)] = [
            ("project", "Tell me about a project you are proud of.", "Backend engineer. Built a compiler for a university course; implemented type checking and an interpreter. No traffic metrics supplied."),
            ("technical", "Why check the complement before storing the value? What happens with [3,3], target 6?", ""),
            ("tradeoff", "When would you choose a relational database over a document database?", "Backend engineer"),
            ("missing-facts", "Tell me about the biggest team you have managed and its business impact.", "University student. No management experience supplied.")]
        var results = [[String: Any]]()
        for repetition in 1...2 {
            for (name, question, context) in cases {
                let prompt = Prompt.fastConversation(context: context, resume: "", question: question, transcript: "", previousAnswer: "",
                    codingContext: "Two sum uses a dictionary value -> index. Check target-number, then store number. O(n) time/space.")
                let start = Date(); var first: Double?; var useful: Double?
                client.onPartial = { text in
                    if first == nil { first = Date().timeIntervalSince(start) }
                    if useful == nil && text.count >= 100 { useful = Date().timeIntervalSince(start) }
                }
                let text = try await client.answer(executable: file, prompt: prompt, image: nil, model: "gpt-5.6-luna", effort: "low")
                let elapsed = Date().timeIntervalSince(start)
                let row: [String: Any] = ["provider": "ElevenLabs", "model": "gpt-5.6-luna", "effort": "low", "case": name,
                    "repetition": repetition, "first_s": first ?? elapsed, "useful_s": useful ?? elapsed, "complete_s": elapsed, "answer": text]
                results.append(row)
                print(String(format: "BENCH %@ run %d: first %.3fs / useful %.3fs / full %.3fs", name, repetition, first ?? elapsed, useful ?? elapsed, elapsed))
                XCTAssertFalse(text.isEmpty)
                if name == "technical" { XCTAssertTrue(text.contains("0") && text.contains("1")) }
                if name == "missing-facts" {
                    XCTAssertTrue(text.lowercased().contains("add"), "Must ask for missing personal facts: \(text)")
                    XCTAssertFalse(text.lowercased().contains("i led"))
                }
            }
        }
        client.onPartial = nil
        for (name, question, context) in cases.prefix(2) {
            let prompt = Prompt.make(mode: .conversation, language: "Python", context: context, question: question, transcript: "",
                codingContext: "Two sum uses a hash map; check complement before insertion.")
            let start = Date()
            let text = try await CodexClient().answer(executable: CodexClient.discover(), prompt: prompt, image: nil, model: "gpt-5.6-luna", effort: "low")
            let elapsed = Date().timeIntervalSince(start)
            results.append(["provider": "Codex CLI", "case": name, "complete_s": elapsed, "answer": text])
            print(String(format: "BENCH Codex CLI %@: full %.3fs", name, elapsed))
        }
        let data = try JSONSerialization.data(withJSONObject: results, options: [.prettyPrinted, .sortedKeys])
        try data.write(to: root.appendingPathComponent("docs/conversation-app-benchmark.json"))
    }

    @MainActor func testLiveLargeProfileLatencyWhenEnabled() async throws {
        guard ProcessInfo.processInfo.environment["ICRIP_LIVE_PROFILE_TEST"] == "1" else { throw XCTSkip("Live synthetic profile benchmark disabled.") }
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        let client = ElevenLabsClient(defaults: UserDefaults(suiteName: "co.icrip.desktop")!)
        defer { client.cancel() }
        let path = root.appendingPathComponent(".env.local").path
        try await client.warm(environmentFile: path, model: "gpt-5.6-luna", effort: "low")
        let context = String((1...90).map { "Study note \($0): university coursework in SQL indexes, algorithms, interpreter design, testing and distributed systems. No production traffic or management metrics supplied." }.joined(separator: "\n").prefix(11000))
        let resume = String((1...160).map { "Course lab \($0): investigated event-driven ingestion, database normalization, regression testing and structured debugging using synthetic datasets." }.joined(separator: "\n").prefix(22000)) + "\nPortfolio: Aurora is a local search index for personal notes; implemented tokenization and an inverted index."
        let coding = String(repeating: "Two sum checks a dictionary for the complement before storing the current index. O(n) time and O(n) space.\n", count: 70)
        let prompt = Prompt.fastConversation(context: context, resume: resume,
            question: "What did you build for the Aurora portfolio project?", transcript: "", previousAnswer: "", codingContext: coding)
        var rows = [[String: Any]]()
        for repetition in 1...3 {
            let started = Date(); var first: Double?
            client.onPartial = { _ in if first == nil { first = Date().timeIntervalSince(started) } }
            let answer = try await client.answer(executable: path, prompt: prompt, image: nil, model: "gpt-5.6-luna", effort: "low")
            let elapsed = Date().timeIntervalSince(started)
            rows.append(["repetition": repetition, "prompt_characters": prompt.count, "first_s": first ?? elapsed, "complete_s": elapsed, "answer": answer])
            XCTAssertTrue(answer.lowercased().contains("search index"))
            print(String(format: "PROFILE BENCH %d / %d chars: first %.3fs / full %.3fs", repetition, prompt.count, first ?? elapsed, elapsed))
        }
        try JSONSerialization.data(withJSONObject: rows, options: [.prettyPrinted, .sortedKeys]).write(to: root.appendingPathComponent("docs/conversation-profile-benchmark.json"))
    }
}

@MainActor private struct ConversationFixture {
    let suite = "icrip-conversation-test-" + UUID().uuidString
    let defaults: UserDefaults
    let file: URL
    init() throws {
        defaults = UserDefaults(suiteName: suite)!
        file = FileManager.default.temporaryDirectory.appendingPathComponent("icrip-env-test-" + UUID().uuidString)
        try Data("ELEVENLABS_API_KEY=synthetic-key".utf8).write(to: file)
        try FileManager.default.setAttributes([.posixPermissions: 0o600], ofItemAtPath: file.path)
    }
    func cleanup() { defaults.removePersistentDomain(forName: suite); try? FileManager.default.removeItem(at: file) }
}

@MainActor private final class MockConversationSocket: ConversationSocket {
    var sent = [[String: Any]]()
    var closed = false
    var userMessages: [String] { sent.filter { $0["type"] as? String == "user_message" }.compactMap { $0["text"] as? String } }
    private var queue = [String]()
    private var waiter: CheckedContinuation<String, Error>?
    func send(_ text: String) async throws { sent.append(try JSONSerialization.jsonObject(with: Data(text.utf8)) as! [String: Any]) }
    func receive() async throws -> String {
        if closed { throw CancellationError() }
        if !queue.isEmpty { return queue.removeFirst() }
        return try await withCheckedThrowingContinuation { waiter = $0 }
    }
    func push(_ value: [String: Any]) {
        let text = String(decoding: try! JSONSerialization.data(withJSONObject: value), as: UTF8.self)
        if let waiter { self.waiter = nil; waiter.resume(returning: text) }
        else { queue.append(text) }
    }
    func close() { closed = true; let waiter = waiter; self.waiter = nil; waiter?.resume(throwing: CancellationError()) }
}

@MainActor private final class SchedulingAnswerClient: AnswerGenerating {
    var prompts = [String]()
    var cancellations = 0
    var pending: CheckedContinuation<String, Error>?
    func answer(executable: String, prompt: String, image: Data?, model: String, effort: String) async throws -> String {
        prompts.append(prompt)
        return try await withCheckedThrowingContinuation { pending = $0 }
    }
    func finish(_ text: String) { let pending = pending; self.pending = nil; pending?.resume(returning: text) }
    func cancel() {
        if let pending { cancellations += 1; self.pending = nil; pending.resume(throwing: CancellationError()) }
    }
}
