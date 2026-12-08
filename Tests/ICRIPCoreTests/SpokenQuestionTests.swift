import XCTest
@testable import ICRIPCore

final class SpokenQuestionTests: XCTestCase {
    private let setup = "A big part of this role involves maintaining existing websites."
    private let example = "Can you tell us about a time you had to fix a bug or improve an existing web page?"
    private let approach = "How did you approach it?"

    func testNoiseAndAcknowledgmentsKeepQuestionAndDoNotLeakIntoFollowup() {
        var context = SpokenQuestionContext()
        let original = "How would you test an appointment API?"
        _ = context.prepare(speech: original)
        for noise in ["Um.", "hmm", "okay thank you", "that makes sense", "[cough]", "zqxvpl", "blargh?", "..."] {
            XCTAssertFalse(context.hasMeaningfulUpdate(speech: noise), noise)
            XCTAssertEqual(context.prepare(speech: noise), original)
            XCTAssertEqual(context.latestSpeech, original)
        }
        XCTAssertTrue(context.hasMeaningfulUpdate(speech: "Why?"))
        XCTAssertEqual(context.prepare(speech: "Why?"), original + " Why?")
        XCTAssertEqual(context.latestSpeech, "Why?")
        XCTAssertFalse(context.question.contains("zqxvpl"))
        for next in ["How would you test it?", "And payments?", "SQL?", "Actually, Python.", "What is a REST API?"] {
            XCTAssertTrue(context.hasMeaningfulUpdate(speech: next), next)
        }
        XCTAssertEqual(context.prepare(speech: "What is SQL?"), "What is SQL?")
    }

    func testConversationGapAndExplicitNewQuestions() {
        var context = SpokenQuestionContext()
        let now = Date()
        _ = context.prepare(speech: "What kind of database do you use?", now: now)
        XCTAssertEqual(context.prepare(speech: "Where are you hosted this application?", now: now.addingTimeInterval(35)), "Where are you hosted this application?")
        XCTAssertEqual(context.prepare(speech: "How big is the clinic?", now: now.addingTimeInterval(70)), "How big is the clinic?")
        XCTAssertEqual(context.prepare(speech: "Do you have any questions for us?", now: now.addingTimeInterval(100)), "Do you have any questions for us?")
        XCTAssertTrue(context.prepare(speech: "Why?", now: now.addingTimeInterval(130)).hasSuffix("for us? Why?"))
    }

    func testSlowMultipartQuestionKeepsSetupAcrossSubmittedDrafts() {
        var context = SpokenQuestionContext()
        XCTAssertEqual(context.prepare(speech: setup), setup)
        let firstPart = setup + " " + example
        XCTAssertEqual(context.prepare(speech: firstPart), firstPart)
        let whole = firstPart + " " + approach
        XCTAssertEqual(context.prepare(speech: whole), whole)
        XCTAssertEqual(context.latestSpeech, approach)
        XCTAssertEqual(context.prepare(speech: whole), whole, "Repeated recognition must not duplicate a clause")
    }

    func testWholeMultipartQuestionIsNeverReducedToLastSentence() {
        var context = SpokenQuestionContext()
        let whole = [setup, example, approach].joined(separator: " ")
        XCTAssertEqual(context.prepare(speech: whole), whole)
    }

    func testSeveralFollowupsKeepOriginalScenarioAfterTranscriptRollsAway() {
        var context = SpokenQuestionContext()
        let original = setup + " " + example
        _ = context.prepare(speech: original)
        // The original scenario is no longer in the transcript. Draft completion
        // and recognition-window rotation must not erase the question's referent.
        for followup in [approach, "What was the result?", "Why did you choose that solution?", "And how would you test it?"] {
            let question = context.prepare(speech: followup)
            XCTAssertTrue(question.hasPrefix(original))
            XCTAssertTrue(question.hasSuffix(followup))
            XCTAssertEqual(context.latestSpeech, followup)
        }
    }

    func testSelfContainedQuestionsStartNewTopicIncludingTheirOwnPronouns() {
        let questions = [
            "What is a REST API?",
            "And what is a REST API?",
            "What is REST and how does it differ from GraphQL?",
            "Can you tell us about a time you had a disagreement and how you resolved it?",
            "Explain SQL indexes and when you would use them.",
            "How do you handle accessibility in web forms?",
            "Let's move on. How would you test this new checkout design?",
            "Thanks. Next question: what motivates you?"
        ]
        for next in questions {
            var context = SpokenQuestionContext()
            let original = setup + " " + example
            _ = context.prepare(speech: original)
            XCTAssertEqual(context.prepare(speech: original + " " + next), next)
            XCTAssertEqual(context.latestSpeech, next)
        }
    }

    func testNewQuestionBecomesReferentOfItsOwnFollowup() {
        var context = SpokenQuestionContext()
        let original = setup + " " + example
        _ = context.prepare(speech: original)
        let newQuestion = "What is a REST API?"
        _ = context.prepare(speech: original + " " + newQuestion)
        let followup = "How would you test it?"
        XCTAssertEqual(context.prepare(speech: original + " " + newQuestion + " " + followup), newQuestion + " " + followup)
        XCTAssertFalse(context.question.contains("maintaining existing websites"))
    }

    func testIncompleteClauseAndRecognitionRevisionsStayTogether() {
        var context = SpokenQuestionContext()
        let partial = "Can you tell us about a time you had to"
        _ = context.prepare(speech: partial)
        let complete = partial + " fix a bug in an existing website?"
        XCTAssertEqual(context.prepare(speech: complete), complete)
        XCTAssertEqual(context.prepare(speech: complete + " how did you approach it"), complete + " how did you approach it")
    }

    func testResetDiscardsPreviousSessionAndBoundsPreserveBeginningAndEnd() {
        var context = SpokenQuestionContext()
        let original = setup + " " + example
        _ = context.prepare(speech: original)
        let long = "And how would you test it with " + String(repeating: "more constraints ", count: 1000) + "LATEST DETAIL?"
        let question = context.prepare(speech: long)
        XCTAssertLessThanOrEqual(question.count, 12000)
        XCTAssertTrue(question.hasPrefix(original))
        XCTAssertTrue(question.hasSuffix("LATEST DETAIL?"))
        context.reset(to: original)
        XCTAssertEqual(context.prepare(speech: original), "")
        XCTAssertEqual(context.prepare(speech: original + " What is SQL?"), "What is SQL?")
    }

    func testSharedPromptsKeepWholeQuestionAndIdentifyNewestSpeechInEverySpokenMode() throws {
        let whole = [setup, example, approach].joined(separator: " ")
        for mode in AnswerMode.allCases where mode.isSpoken {
            let fast = Prompt.fastConversation(context: "", resume: "", question: whole,
                transcript: approach, previousAnswer: "An early draft", codingContext: "", mode: mode, latestSpeech: approach)
            let codex = Prompt.make(mode: mode, language: "", context: "", question: whole,
                transcript: approach, previousAnswer: "An early draft", latestSpeech: approach)
            let data = try XCTUnwrap(JSONSerialization.jsonObject(with: Data(fast.utf8)) as? [String: String])
            XCTAssertEqual(data["question"], whole)
            XCTAssertEqual(data["latest_speech"], approach)
            XCTAssertTrue(codex.hasSuffix(fast))
            XCTAssertTrue(Prompt.resolvedSystem(mode: mode, custom: "A custom template").contains("SPOKEN QUESTION GROUPING"))
        }
        let long = whole + String(repeating: " More detail.", count: 350) + " Final subquestion?"
        let payload = Prompt.fastConversation(context: "", resume: "", question: long, transcript: "", previousAnswer: "", codingContext: "")
        let data = try XCTUnwrap(JSONSerialization.jsonObject(with: Data(payload.utf8)) as? [String: String])
        XCTAssertEqual(data["question"], long, "Other spoken modes must also retain questions beyond 4,000 characters")
    }
}
