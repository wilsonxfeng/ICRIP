import Foundation

/// Keeps text requests working while the Codex account is throttled.
@MainActor public final class RateLimitFallbackClient: AnswerGenerating {
    private let primary: any AnswerGenerating
    private let fallback: any AnswerGenerating
    private let now: () -> Date
    private var retryAfter: Date?
    public var serviceTier: String? {
        get { (primary as? CodexClient)?.serviceTier }
        set { (primary as? CodexClient)?.serviceTier = newValue }
    }
    public var fallbackExecutable = ""
    public var fallbackModel = "gpt-6.1-sol"
    public var onFallback: (() -> Void)?
    public private(set) var usedFallback = false

    public init(primary: any AnswerGenerating, fallback: any AnswerGenerating, now: @escaping () -> Date = Date.init) {
        self.primary = primary; self.fallback = fallback; self.now = now
    }

    public static func isRateLimit(_ error: Error) -> Bool {
        let message = error.localizedDescription.lowercased()
        return message.contains("429") || message.contains("too many requests") ||
            message.contains("rate limit") || message.contains("rate_limit") ||
            message.contains("usage limit")
    }

    public func answer(executable: String, prompt: String, image: Data?, model: String, effort: String) async throws -> String {
        usedFallback = false
        if retryAfter == nil || now() >= retryAfter! {
            do {
                return try await primary.answer(executable: executable, prompt: prompt, image: image, model: model, effort: effort)
            } catch is CancellationError { throw CancellationError() }
            catch {
                try Task.checkCancellation()
                guard Self.isRateLimit(error) else { throw error }
                retryAfter = now().addingTimeInterval(300)
            }
        }
        try Task.checkCancellation()
        usedFallback = true
        onFallback?()
        do {
            return try await fallback.answer(executable: fallbackExecutable, prompt: prompt, image: nil, model: fallbackModel, effort: effort)
        } catch is CancellationError { throw CancellationError() }
        catch {
            throw ICRIPError.message("Codex is rate-limited. ElevenLabs fallback also failed: \(error.localizedDescription)")
        }
    }

    public func cancel() { primary.cancel(); fallback.cancel() }
}
