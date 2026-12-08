import Foundation

/// Keeps the question being asked separate from the transcript's delivery/answer boundaries.
/// These conservative language cues assemble likely continuations locally; the answer model
/// still resolves meaning using the full question, latest speech, and recent context.
public struct SpokenQuestionContext {
    public private(set) var question = ""
    public private(set) var latestSpeech = ""
    private var submitted = SpeechTurnBuffer()

    public init() {}

    public mutating func reset(to speech: String = "") {
        question = ""; latestSpeech = ""
        submitted.reset(to: speech)
    }

    public mutating func prepare(speech: String) -> String {
        submitted.update(speech)
        let addition = submitted.pending
        guard !addition.isEmpty else { return question }
        latestSpeech = addition
        if !question.isEmpty && Self.continues(addition, after: question) {
            question = Self.bounded(question + " " + addition)
        } else {
            question = Self.bounded(addition)
        }
        // Remember submitted speech even if its draft is canceled or fails. A later
        // continuation must retain its setup, including after the rolling window drops it.
        submitted.commit(speech)
        return question
    }

    private static func continues(_ addition: String, after previous: String) -> Bool {
        let text = normalized(addition)
        let prior = normalized(previous)
        if matches(text, #"^(?:(?:ok|okay|great|thanks|thank you)\s+)*(?:new question|next question|another question|different (?:question|topic)|moving on|let s (?:move on|switch|talk about)|switching (?:gears|topics)|on (?:a different|another) (?:note|topic)|separately|unrelated)\b"#) { return false }

        // A setup sentence or an unfinished clause stays attached to what follows.
        // Punctuation alone is not reliable in partial on-device recognition results.
        if !matches(prior, #"\b(?:how|what|why|when|where|who|which|can you|could you|would you|tell|describe|explain|walk me)\b"#)
            || matches(prior, #"\b(?:a|an|the|to|for|with|about|and|or|how|what|why|would|could|can|did|your|you|us|me)$"#) { return true }

        let core = text.replacingOccurrences(of: #"^(?:(?:and|also|so|then|but)\s+)+"#, with: "", options: .regularExpression)
        // A definition or a newly specified personal story is self-contained, even
        // when introduced with "and" or followed by another subquestion containing "it".
        if matches(core, #"^(?:what (?:is|are) (?!your (?:approach|role|contribution)|the (?:result|outcome|reason)|it\b|that\b|this\b)|(?:define|explain) (?!it\b|that\b|this\b|those\b|the (?:approach|result|decision|issue|solution)\b)|(?:(?:(?:can|could|would) you )?tell (?:me|us) about|describe|give (?:me|us) an example of) (?:a |an |another |your (?!approach|role|contribution)))"#) { return false }

        // Resolve referential follow-ups against the setup before asking the user
        // which project, incident, or approach they meant.
        if matches(core, #"\b(?:it|its|that|this|those|these|they|them|their|the same)\b|\b(?:the|your) (?:project|issue|bug|problem|challenge|approach|role|contribution|result|outcome|decision|solution|experience)\b"#)
            || matches(core, #"^(?:why|how so|what happened next|what did you learn|tell (?:me|us) more|can you elaborate|could you elaborate)\b"#) { return true }
        return core != text // Added constraints/subquestions introduced with "and", "also", etc.
    }

    private static func normalized(_ text: String) -> String {
        text.lowercased().split(whereSeparator: { $0.isWhitespace || $0.isPunctuation }).joined(separator: " ")
    }

    private static func matches(_ text: String, _ pattern: String) -> Bool {
        text.range(of: pattern, options: .regularExpression) != nil
    }

    private static func bounded(_ text: String) -> String {
        guard text.count > 12000 else { return text }
        // Preserve the scenario as well as the newest constraints for a very long turn.
        return String(text.prefix(6000)) + "\n[Middle of long question omitted]\n" + String(text.suffix(5900))
    }
}
