import XCTest
import Foundation
import Combine
import CryptoKit
@testable import ICRIP
@testable import ICRIPCore

/// Opt-in live benchmark. Exercises AppModel's real prompt/provider pipeline with fake
/// audio input only. It does not record a mic/screen or modify the installed preferences.
final class InterviewStressTests: XCTestCase {
    @MainActor func testLiveInterviewStressWhenExplicitlyEnabled() async throws {
        guard let root = ProcessInfo.processInfo.environment["ICRIP_STRESS_ROOT"] else {
            throw XCTSkip("Set ICRIP_STRESS_ROOT to run the live 220-generation interview benchmark.")
        }
        let env = ProcessInfo.processInfo.environment
        let base = URL(fileURLWithPath: root).appendingPathComponent(env["ICRIP_STRESS_OUTPUT"] ?? "docs/interview-stress")
        let delivery = env["ICRIP_STRESS_DELIVERY"].flatMap(SpokenDelivery.init(rawValue:)) ?? .hybrid
        let questions = try JSONDecoder().decode([StressQuestion].self, from: Data(contentsOf: base.appendingPathComponent("questions.json")))
        let source = UserDefaults(suiteName: "co.icrip.desktop")!
        let suite = "icrip-live-stress-" + UUID().uuidString
        let settings = UserDefaults(suiteName: suite)!
        let baselineValues = source.dictionaryRepresentation()
        for key in ["context", "resume", "language", "codexPath", "fastMode", "codingModel", "conversationModel", "codingEffort", "conversationEffort", "environmentFile", "conversationProvider", "systemPrompts", "referenceSettings", "answerPause", "modelDefaults040"] {
            if let value = baselineValues[key] { settings.set(value, forKey: key) }
        }
        for (key, value) in baselineValues where key.hasPrefix("elevenAgent.") { settings.set(value, forKey: key) }
        let updatedSuite = suite + "-updated"
        let updated = UserDefaults(suiteName: updatedSuite)!
        for (key, value) in settings.dictionaryRepresentation() { updated.set(value, forKey: key) }
        let update = """
        CURRENT USER CLARIFICATION (October 28, 2026): I have very little hands-on PHP/Laravel
        experience and cannot currently explain it confidently. Do not turn the application's
        PHP/Laravel bullets into claims of independent implementation or expertise.
        A real RZ Artistry difficulty: two people could try to book the same appointment time
        nearly simultaneously. I added explicit database checks to verify that the time was
        still available instead of trusting availability displayed around 45 seconds earlier.
        Do not invent an actual double-booking incident, customer complaint, lost payment,
        metric, observed outcome, or automatic test. It is not yet confirmed whether the
        availability check and booking write were in one atomic Convex mutation/transaction.
        """
        if env["ICRIP_STRESS_OUTPUT"] == nil {
            updated.set((settings.string(forKey: "context") ?? "") + "\n\n" + update, forKey: "context")
        }
        defer { settings.removePersistentDomain(forName: suite); updated.removePersistentDomain(forName: updatedSuite) }
        let manifest: [String: Any] = [
            "date": "2026-10-28", "questions": questions.count, "parallel_sessions": 4,
            "provider": source.string(forKey: "conversationProvider") ?? "Codex",
            "model": source.string(forKey: "conversationModel") ?? "gpt-5.6-sol",
            "effort": source.string(forKey: "conversationEffort") ?? "low",
            "context_characters": (source.string(forKey: "context") ?? "").count,
            "resume_characters": (source.string(forKey: "resume") ?? "").count,
            "actual_audio_tested": false, "pipeline": "AppModel.suggest / automatic received / Direct Ask with fake audio",
            "app_version": "0.7.0", "delivery": delivery.rawValue,
            "system_prompt": Prompt.resolvedSystem(mode: .digitalExtremes, delivery: delivery),
            "candidate_profile": DigitalExtremesProfile.candidate, "profile_sha256": SHA256.hash(data: Data(((source.string(forKey: "context") ?? "") + (source.string(forKey: "resume") ?? "") + Prompt.resolvedSystem(mode: .digitalExtremes)).utf8)).map { String(format: "%02x", $0) }.joined()
        ]
        try JSONSerialization.data(withJSONObject: manifest, options: [.prettyPrinted, .sortedKeys]).write(to: base.appendingPathComponent("manifest.json"))
        let destination = base.appendingPathComponent("answers.jsonl")
        if !FileManager.default.fileExists(atPath: destination.path) { FileManager.default.createFile(atPath: destination.path, contents: nil) }
        let file = try FileHandle(forWritingTo: destination); try file.seekToEnd()
        defer { try? file.close() }
        let previous = (try? String(contentsOf: destination)) ?? ""
        let completed = Set(previous.split(separator: "\n").compactMap { line in
            (try? JSONSerialization.jsonObject(with: Data(line.utf8)) as? [String: Any])?["id"] as? String
        })
        let grouped = Dictionary(grouping: questions, by: \.group)
        let groups = grouped.keys.sorted().map { grouped[$0]! }
        func qDelivery(_ question: StressQuestion) -> SpokenDelivery { question.delivery.flatMap(SpokenDelivery.init(rawValue:)) ?? delivery }
        var next = 0; var total = completed.count
        await withTaskGroup(of: Void.self) { tasks in
            func enqueue(_ group: [StressQuestion]) {
                tasks.addTask { @MainActor in
                    let audio = StressAudio(); let direct = StressAudio()
                    let app = AppModel(defaults: group[0].kind == "updated-context" ? updated : settings,
                                       audio: audio, directAudio: direct)
                    app.mode = .digitalExtremes
                    app.spokenDelivery = qDelivery(group[0])
                    var cumulative = ""
                    defer { app.shutdown() }
                    for q in group {
                        if q.channel == "auto" { cumulative += (cumulative.isEmpty ? "" : " ") + q.question }
                        if completed.contains(q.id) { continue }
                        let observer = StressObserver(app)
                        let start = Date()
                        if q.channel == "auto" {
                            app.listening = true; app.automatic = true
                            app.received(String(cumulative.suffix(12000)))
                        } else if q.channel == "direct" {
                            if !app.directAskActive { app.toggleDirectAsk() }
                            app.directQuestion = q.question
                            app.submitDirectAsk()
                        } else {
                            app.question = q.question
                            app.suggest()
                        }
                        let deadline = Date().addingTimeInterval(90)
                        while observer.started == nil && Date() < deadline {
                            if app.conversationError != nil { break }
                            try? await Task.sleep(nanoseconds: 10_000_000)
                        }
                        while app.conversationBusy && Date() < deadline { try? await Task.sleep(nanoseconds: 10_000_000) }
                        let timedOut = Date() >= deadline
                        if timedOut { app.cancelConversation() }
                        var row: [String: Any] = [
                            "id": q.id, "group": q.group, "category": q.category, "kind": q.kind,
                            "channel": q.channel, "question": q.question, "delivery": qDelivery(q).rawValue,
                            "displayed_question": app.conversationQuestion,
                            "transcript": q.channel == "auto" ? String(cumulative.suffix(12000)) : "",
                            "answer": app.conversationTips, "status": app.conversationStatus,
                            "error": app.conversationError ?? (timedOut ? "Benchmark 90s deadline" : ""),
                            "full_seconds": Date().timeIntervalSince(start),
                            "first_text_seconds": observer.firstText.map { $0.timeIntervalSince(start) } ?? NSNull(),
                            "generation_seconds": observer.started.map { Date().timeIntervalSince($0) } ?? NSNull(),
                            "word_count": app.conversationTips.split(whereSeparator: \.isWhitespace).count,
                            "timestamp": ISO8601DateFormatter().string(from: Date())
                        ]
                        if let baseline = q.baseline_id { row["baseline_id"] = baseline }
                        if let repeatOf = q.repeat_of { row["repeat_of"] = repeatOf }
                        if let probe = q.probe { row["probe"] = probe }
                        do {
                            var bytes = try JSONSerialization.data(withJSONObject: row, options: [.sortedKeys]); bytes.append(10)
                            try file.write(contentsOf: bytes); try file.synchronize()
                            total += 1
                            print("STRESS \(total)/\(questions.count) \(q.id) \(String(format: "%.2f", Date().timeIntervalSince(start)))s \(row["word_count"]!) words \(app.conversationError == nil ? "completed" : "ERROR")")
                            fflush(stdout)
                        } catch { XCTFail("Could not persist response: \(error)") }
                        observer.cancel()
                    }
                }
            }
            while next < min(4, groups.count) { enqueue(groups[next]); next += 1 }
            while await tasks.next() != nil {
                if next < groups.count { enqueue(groups[next]); next += 1 }
            }
        }
        XCTAssertEqual(total, questions.count)
        // A provider failure is evidence to analyze, not something to hide by re-running.
    }
}

private struct StressQuestion: Decodable, Sendable {
    let id: String; let group: String; let category: String; let question: String
    let channel: String; let kind: String
    let repeat_of: String?; let baseline_id: String?; let probe: String?; let delivery: String?
}
@MainActor private final class StressObserver {
    var started: Date?; var firstText: Date?
    private var observers = Set<AnyCancellable>()
    init(_ app: AppModel) {
        app.$conversationBusy.dropFirst().sink { [weak self] busy in if busy && self?.started == nil { self?.started = Date() } }.store(in: &observers)
        app.$conversationTips.dropFirst().sink { [weak self] text in if !text.isEmpty && self?.firstText == nil { self?.firstText = Date() } }.store(in: &observers)
    }
    func cancel() { observers.removeAll() }
}
@MainActor private final class StressAudio: AudioCapturing {
    var onTranscript: ((String) -> Void)?
    var onError: ((String) -> Void)?
    var onSpeechActivity: (() -> Void)?
    var onRecovery: (() -> Void)?
    func start(source: AudioSource) async throws {}
    func stop() async {}
}
