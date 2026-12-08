import XCTest
@testable import ICRIPCore

final class RateLimitFallbackTests: XCTestCase {
    @MainActor func testRateLimitFallsBackWithSamePromptAndRetriesAfterCooldown() async throws {
        let primary = FallbackTestClient(error: ICRIPError.message("Codex failed: 429 Too Many Requests"))
        let backup = FallbackTestClient()
        var date = Date()
        let client = RateLimitFallbackClient(primary: primary, fallback: backup, now: { date })
        client.fallbackExecutable = "/private/runtime.env"
        let prompt = "Question and original source citations"
        _ = try await client.answer(executable: "codex", prompt: prompt, image: nil, model: "gpt-5.6-sol", effort: "medium")
        XCTAssertTrue(client.usedFallback)
        XCTAssertEqual(backup.prompts, [prompt])
        XCTAssertEqual(backup.model, "gpt-6.1-sol")
        XCTAssertEqual(backup.effort, "medium")
        XCTAssertEqual(backup.executable, "/private/runtime.env")
        _ = try await client.answer(executable: "codex", prompt: prompt, image: nil, model: "gpt-5.6-sol", effort: "low")
        XCTAssertEqual(primary.prompts.count, 1)
        date = date.addingTimeInterval(301)
        primary.error = nil
        _ = try await client.answer(executable: "codex", prompt: prompt, image: nil, model: "gpt-5.6-sol", effort: "low")
        XCTAssertEqual(primary.prompts.count, 2)
        XCTAssertEqual(backup.prompts.count, 2)
        XCTAssertFalse(client.usedFallback)
    }

    @MainActor func testCancellationAndUnrelatedErrorsDoNotFallBack() async throws {
        for error: Error in [CancellationError(), ICRIPError.message("Model unsupported")] {
            let primary = FallbackTestClient(error: error); let backup = FallbackTestClient()
            let client = RateLimitFallbackClient(primary: primary, fallback: backup)
            do {
                _ = try await client.answer(executable: "codex", prompt: "Question", image: nil, model: "model", effort: "low")
                XCTFail("Expected failure")
            } catch {}
            XCTAssertTrue(backup.prompts.isEmpty)
        }
    }

    @MainActor func testBothProvidersFailWithActionableError() async throws {
        let client = RateLimitFallbackClient(primary: FallbackTestClient(error: ICRIPError.message("usage limit reached")),
            fallback: FallbackTestClient(error: ICRIPError.message("ElevenLabs HTTP 401")))
        do {
            _ = try await client.answer(executable: "codex", prompt: "Question", image: nil, model: "model", effort: "low")
            XCTFail("Expected failure")
        } catch {
            XCTAssertTrue(error.localizedDescription.contains("Codex is rate-limited"))
            XCTAssertTrue(error.localizedDescription.contains("ElevenLabs HTTP 401"))
        }
    }

    @MainActor func testLiveGPT61FallbackWhenEnabled() async throws {
        guard let file = ProcessInfo.processInfo.environment["ICRIP_LIVE_FALLBACK"] else { throw XCTSkip("Live fallback check disabled") }
        let backup = ElevenLabsClient()
        backup.responseTimeout = 90
        backup.maxTokens = 4000
        backup.systemPrompt = Prompt.resolvedSystem(mode: .coding)
        defer { backup.cancel() }
        let client = RateLimitFallbackClient(primary: FallbackTestClient(error: ICRIPError.message("429 Too Many Requests")), fallback: backup)
        client.fallbackExecutable = file
        let prompt = Prompt.make(mode: .coding, language: "Python", context: "", question: "Screen text extracted locally with OCR: Write a Python function that returns the sum of a list of integers. Include time complexity.", transcript: "")
        let answer = try await client.answer(executable: "unused", prompt: prompt, image: nil, model: "gpt-5.6-sol", effort: "low")
        XCTAssertTrue(client.usedFallback)
        XCTAssertTrue(answer.contains("def "), answer)
        XCTAssertTrue(answer.contains("O(n)"), answer)
        print("GPT-6.1 Sol live fallback returned a Python solution and complexity.")
    }
}

@MainActor private final class FallbackTestClient: AnswerGenerating {
    var error: Error?
    var prompts: [String] = []
    var model = ""; var effort = ""; var executable = ""
    init(error: Error? = nil) { self.error = error }
    func answer(executable: String, prompt: String, image: Data?, model: String, effort: String) async throws -> String {
        prompts.append(prompt); self.model = model; self.effort = effort; self.executable = executable
        if let error { throw error }
        return "answer"
    }
    func cancel() {}
}
