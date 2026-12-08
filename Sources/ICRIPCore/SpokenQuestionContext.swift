import Foundation

/// Keeps the question being asked separate from the transcript's delivery/answer boundaries.
/// These conservative language cues assemble likely continuations locally; the answer model
/// still resolves meaning using the full question, latest speech, and recent context.
public struct SpokenQuestionContext {
    public private(set) var question = ""
    public private(set) var latestSpeech = ""
    private var submitted = SpeechTurnBuffer()
    private var lastPrepared: Date?

    public init() {}

    public mutating func reset(to speech: String = "") {
        question = ""; latestSpeech = ""; lastPrepared = nil
        submitted.reset(to: speech)
    }

    /// Check only speech added since the most recent submitted question, including
    /// while its answer is still streaming. Short ASR noise is not a new question.
    public func hasMeaningfulUpdate(speech: String) -> Bool {
        var pending = submitted
        pending.update(speech)
        return Self.contributes(pending.pending, after: question)
    }

    public mutating func prepare(speech: String, now: Date = Date()) -> String {
        submitted.update(speech)
        let addition = submitted.pending
        guard !addition.isEmpty else { return question }
        guard Self.contributes(addition, after: question) else {
            // Consume ignored speech without changing the last meaningful question or
            // its latest clause. It must not reappear in the next follow-up.
            submitted.commit(speech)
            return question
        }
        latestSpeech = addition
        let elapsed = lastPrepared.map { now.timeIntervalSince($0) } ?? 0
        lastPrepared = now
        let explicitFollowup = Self.matches(Self.normalized(addition), #"^(?:(?:and|also|so)\s+)*(?:why|how so|what happened next|what did you learn|tell (?:me|us) more|(?:can|could) you elaborate|how did you approach it|what was the result)\b"#)
        if !question.isEmpty && Self.continues(addition, after: question) && (elapsed < 18 || explicitFollowup) {
            question = Self.bounded(question + " " + addition)
        } else {
            question = Self.bounded(addition)
        }
        // Remember submitted speech even if its draft is canceled or fails. A later
        // continuation must retain its setup, including after the rolling window drops it.
        submitted.commit(speech)
        return question
    }

    private static let acknowledgments: Set<String> = [
        "um", "uh", "uhh", "umm", "erm", "er", "ah", "hmm", "hm", "mm", "mhm",
        "mmhmm", "huh", "huhh", "ha", "haha", "hahaha", "okay", "ok", "yeah", "yes", "yep", "yup", "no", "nope",
        "right", "alright", "sure", "great", "good", "thanks", "thank", "you", "well", "like",
        "so", "and", "also", "but", "oh", "then", "all", "much", "that", "makes", "sense", "i", "see", "got", "it",
        "sounds", "fair", "enough", "cough", "coughing", "sigh", "laugh", "laughing",
        "laughter", "noise", "inaudible", "unintelligible"
    ]

    private static let shortTopics: Set<String> = [
        "api", "apis", "rest", "sql", "python", "javascript", "typescript", "react", "php",
        "laravel", "html", "css", "git", "docker", "linux", "agile", "sdlc", "testing",
        "tests", "security", "privacy", "accessibility", "performance", "concurrency",
        "validation", "authentication", "authorization", "databases", "indexes", "joins",
        "payments", "booking", "mobile", "deployment", "rollback", "sharepoint", "copilot",
        "metadata", "governance", "ataccama", "fhir", "hl7", "lineage", "ownership",
        "catalog", "dictionary", "tradeoffs", "tradeoff", "complexity", "latency", "scalability",
        "cost", "monitoring", "logs", "errors", "ci", "cd", "cloud", "aws"
    ]

    private static func contributes(_ addition: String, after previous: String) -> Bool {
        let text = normalized(addition)
        let words = text.split(separator: " ").map(String.init)
        guard words.contains(where: { $0.rangeOfCharacter(from: .alphanumerics) != nil }),
              !words.allSatisfy({ acknowledgments.contains($0) }) else { return false }
        // Preserve initial setups and longer clauses. This deliberately conservative
        // local filter is for brief noises/fragments, not general intent recognition.
        if previous.isEmpty || words.count >= 3 { return true }
        if matches(text, #"^(?:(?:and|also|so|then|but|okay|ok|well|please)\s+)*(?:why|how|what|when|where|who|which|can|could|would|should|do|does|did|is|are|have|has|tell|explain|describe|define|compare|elaborate|clarify|continue|repeat|expand|example|examples)\b"#)
            || matches(text, #"^(?:actually|instead|rather|not)\s+\S|^(?:the|your) (?:result|approach|role|contribution)|^(?:for example|go on|carry on|more detail|more examples)\b"#) { return true }
        if words.contains(where: { shortTopics.contains($0) }) { return true }
        if ["power apps", "power automate", "power bi", "next js", "error handling", "trade offs"].contains(text) { return true }
        let priorTopics = Set(normalized(previous).split(separator: " ").map(String.init).filter { $0.count > 3 && !acknowledgments.contains($0) })
        return words.contains(where: { priorTopics.contains($0) })
    }

    private static func continues(_ addition: String, after previous: String) -> Bool {
        let text = normalized(addition)
        let prior = normalized(previous)
        if matches(text, #"^(?:(?:ok|okay|great|thanks|thank you)\s+)*(?:new question|next question|another question|different (?:question|topic)|moving on|let s (?:move on|switch|talk about)|switching (?:gears|topics)|on (?:a different|another) (?:note|topic)|separately|unrelated)\b"#) { return false }

        // A setup sentence stays attached to what follows.
        // Punctuation alone is not reliable in partial on-device recognition results.
        if !matches(prior, #"\b(?:how|what|why|when|where|who|which|can you|could you|would you|tell|describe|explain|walk me)\b"#) { return true }

        if matches(text, #"^(?:where (?:are|is|did|do)|how (?:big|large|many|much)|what (?:kind|type) of|do you have any questions|(?:can|could) you tell (?:us|me) about (?:the|a) time)\b"#) { return false }

        let core = text.replacingOccurrences(of: #"^(?:(?:and|also|so|then|but)\s+)+"#, with: "", options: .regularExpression)
        // A definition or a newly specified personal story is self-contained, even
        // when introduced with "and" or followed by another subquestion containing "it".
        if matches(core, #"^(?:what (?:is|are) (?!your (?:approach|role|contribution)|the (?:result|outcome|reason)|it\b|that\b|this\b)|(?:define|explain) (?!it\b|that\b|this\b|those\b|the (?:approach|result|decision|issue|solution)\b)|(?:(?:(?:can|could|would) you )?tell (?:me|us) about|describe|give (?:me|us) an example of) (?:a |an |another |your (?!approach|role|contribution)))"#) { return false }

        // Do not mistake a completed "Why?" follow-up for an unfinished clause when
        // the next utterance explicitly asks a self-contained question.
        if matches(prior, #"\b(?:a|an|the|to|for|with|about|and|or|how|what|why|would|could|can|did|your|you|us|me)$"#) { return true }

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
