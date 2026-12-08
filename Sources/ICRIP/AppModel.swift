import AppKit
import SwiftUI
import ICRIPCore

enum ConversationProvider: String, CaseIterable { case elevenLabs = "ElevenLabs", codex = "Codex" }

@MainActor final class AppModel: ObservableObject {
    @Published var mode: AnswerMode { didSet { defaults.set(mode.rawValue, forKey: "answerTemplate"); invalidateAnswers(); prepareSources() } }
    @Published var systemPrompts: [String: String] { didSet { defaults.set(systemPrompts, forKey: "systemPrompts"); invalidateAnswers() } }
    @Published var spokenDelivery: SpokenDelivery {
        didSet {
            defaults.set(spokenDelivery.rawValue, forKey: "spokenDelivery")
            guard spokenDelivery != oldValue else { return }
            let asked = conversationQuestion
            let latestSpeech = conversationLatestSpeech
            let direct = directAskActive && conversationIsDirect
            let speech = direct ? directTurn.latest : transcript
            cancelConversation()
            if mode.isSpoken { cancelCoding(); requestID = UUID(); busy = false }
            completedTips = ""; conversationTips = ""
            if !asked.isEmpty { generateConversation(asked: asked, speech: speech, direct: direct, latestSpeech: latestSpeech) }
            else { conversationStatus = "Ready for spoken questions" }
        }
    }
    var systemPrompt: String {
        get { systemPrompts[mode.rawValue] ?? Prompt.template(for: mode) }
        set { systemPrompts[mode.rawValue] = newValue }
    }
    func resetSystemPrompt() { systemPrompts.removeValue(forKey: mode.rawValue) }
    private func customPrompt(for template: AnswerMode) -> String { systemPrompts[template.rawValue] ?? "" }
    @Published var referenceSettings: [String: ReferenceContext] {
        didSet {
            if let data = try? JSONEncoder().encode(referenceSettings) { defaults.set(data, forKey: "referenceSettings") }
            invalidateAnswers(); prepareSources()
        }
    }
    private func prepareSources() {
        guard references.characterCount > ReferenceIndex.fullTextThreshold else { return }
        _ = ScreenText.prepare()
        let documents = references.documents
        Task { await referenceSearch.prepare(documents: documents) }
    }
    var references: ReferenceContext {
        get { referenceSettings[mode.rawValue] ?? ReferenceContext(sourceOnly: mode.isCourse, includePersonalContext: !mode.isCourse) }
        set { referenceSettings[mode.rawValue] = newValue }
    }
    func addReference(title: String, text: String) {
        var updated = references
        updated.documents.append(ReferenceDocument(title: title, text: text))
        references = updated
    }
    func updateReference(id: UUID, title: String? = nil, text: String? = nil) {
        var updated = references
        guard let index = updated.documents.firstIndex(where: { $0.id == id }) else { return }
        if let title { updated.documents[index].title = title }
        if let text { updated.documents[index].text = text }
        references = updated
    }
    func removeReference(id: UUID) {
        var updated = references
        updated.documents.removeAll { $0.id == id }
        references = updated
    }
    private func invalidateAnswers() {
        stopDirectAsk(resumeAutomatic: false)
        cancelCoding(); requestID = UUID(); busy = false
        cancelConversation(); completedTips = ""; conversationTips = ""; conversationQuestion = ""
        answer = ""; currentProblem = ""; lastScreenText = ""
        error = nil; conversationError = nil; performanceDetails = ""
        spokenQuestionHistory = []
        automaticTurn.reset(to: transcript)
        automaticQuestionContext.reset(to: transcript)
        conversationStatus = "Ready for spoken questions"
        status = "Ready when you are"
    }
    @Published var question = ""
    @Published var answer = "" { didSet { contentChanged?() } }
    @Published var conversationTips = "" { didSet { contentChanged?() } }
    @Published var conversationBusy = false
    @Published var conversationStatus = "Ready for spoken questions"
    @Published var conversationQuestion = "" { didSet { contentChanged?() } }
    @Published var conversationError: String?
    @Published var transcript = ""
    @Published var status = "Ready when you are"
    @Published var error: String?
    @Published var busy = false
    @Published var listening = false
    @Published var audioStarting = false
    @Published var authStatus = "Checking Codex…"
    @Published var authBusy = false
    @Published var clickThrough = false
    @Published var source: AudioSource = .system
    @Published var automatic = true { didSet { if !automatic { suggestionTask?.cancel() } } }
    @Published private(set) var directAskActive = false
    @Published private(set) var directAskStarting = false
    @Published var directQuestion = ""
    @Published private(set) var directAskError: String?
    @Published private(set) var directAskStatus = "Click to speak · ⌘⇧D"
    @Published var answerPause: Double {
        didSet { defaults.set(answerPause, forKey: "answerPause") }
    }
    @Published var context: String { didSet { defaults.set(context, forKey: "context") } }
    @Published var resume: String { didSet { defaults.set(resume, forKey: "resume") } }
    @Published var language: String { didSet { defaults.set(language, forKey: "language") } }
    @Published var codexPath: String { didSet { defaults.set(codexPath, forKey: "codexPath") } }
    @Published var fastMode: Bool { didSet { defaults.set(fastMode, forKey: "fastMode") } }
    @Published var codingModel: String { didSet { defaults.set(codingModel, forKey: "codingModel") } }
    @Published var conversationModel: String { didSet { defaults.set(conversationModel, forKey: "conversationModel") } }
    @Published var codingEffort: String { didSet { defaults.set(codingEffort, forKey: "codingEffort") } }
    @Published var conversationEffort: String { didSet { defaults.set(conversationEffort, forKey: "conversationEffort") } }
    @Published var conversationProvider: ConversationProvider {
        didSet { defaults.set(conversationProvider.rawValue, forKey: "conversationProvider"); cancelConversation() }
    }
    @Published var environmentFile: String { didSet { defaults.set(environmentFile, forKey: "environmentFile") } }
    @Published var autoWidth: Bool { didSet { defaults.set(autoWidth, forKey: "autoWidth"); contentChanged?() } }
    @Published var opacity: Double { didSet { defaults.set(opacity, forKey: "opacity"); appearanceChanged?() } }
    @Published var brightness: Double { didSet { defaults.set(brightness, forKey: "brightness") } }
    @Published var fontSize: Double { didSet { defaults.set(fontSize, forKey: "fontSize"); contentChanged?() } }
    var contentChanged: (() -> Void)?
    var appearanceChanged: (() -> Void)?
    var toggleOverlay: (() -> Void)?
    var showSettings: (() -> Void)?
    var toggleClickThrough: (() -> Void)?
    let scrolling = KeyboardScrolling()
    var anyBusy: Bool { busy || conversationBusy }
    private let defaults: UserDefaults
    private let codex: any AnswerGenerating
    private let conversationCodex: any AnswerGenerating
    private let codingElevenLabs: ElevenLabsClient
    private let elevenLabs: ElevenLabsClient
    private let authentication = CodexClient()
    private let audio: any AudioCapturing
    private let directAudio: any AudioCapturing
    private var requestTask: Task<Void, Never>?
    private var conversationTask: Task<Void, Never>?
    private var audioTask: Task<Void, Never>?
    private var suggestionTask: Task<Void, Never>?
    private var warmTask: Task<Void, Never>?
    private var directAudioTask: Task<Void, Never>?
    private var conversationDrain: Task<Void, Never>?
    private var codingDrain: Task<Void, Never>?
    private var audioGeneration = UUID()
    private var directGeneration = UUID()
    private var directUsesMainMicrophone = false
    private var directTurn = SpeechTurnBuffer()
    private var automaticTurn = SpeechTurnBuffer()
    private var automaticQuestionContext = SpokenQuestionContext()
    private var conversationLatestSpeech = ""
    private var lastDirectSubmitted = ""
    private var conversationIsDirect = false
    private var updatingDirectSpeech = false
    private var spokenQuestionHistory = [String]()
    private var directAnswerSubmitting = false
    private var gate = SuggestionGate()
    private var requestID = UUID()
    private var conversationID = UUID()
    private var lastScreenText = ""
    private let referenceSearch = ReferenceSearch()
    private let screenshot: () async throws -> Data
    @Published var performanceDetails = ""
    private var currentProblem = ""
    private var completedTips = ""
    private var warmID = UUID()

    init(defaults: UserDefaults = .standard, codingClient: (any AnswerGenerating)? = nil,
         conversationClient: (any AnswerGenerating)? = nil, screenshot: (() async throws -> Data)? = nil,
         audio: (any AudioCapturing)? = nil, directAudio: (any AudioCapturing)? = nil) {
        Self.migrateModelDefaults(defaults)
        Self.migrateGovernancePrompt(defaults)
        self.defaults = defaults
        self.audio = audio ?? AudioService()
        self.directAudio = directAudio ?? AudioService()
        answerPause = 2.5
        self.screenshot = screenshot ?? { try await CaptureService.screenshot() }
        mode = defaults.string(forKey: "answerTemplate").flatMap(AnswerMode.init(rawValue:)) ?? .coding
        systemPrompts = defaults.dictionary(forKey: "systemPrompts") as? [String: String] ?? [:]
        spokenDelivery = defaults.string(forKey: "spokenDelivery").flatMap(SpokenDelivery.init(rawValue:)) ?? .hybrid
        referenceSettings = defaults.data(forKey: "referenceSettings").flatMap { try? JSONDecoder().decode([String: ReferenceContext].self, from: $0) } ?? [:]
        let codingBackup = ElevenLabsClient(defaults: defaults)
        let conversationBackup = ElevenLabsClient(defaults: defaults)
        codingBackup.maxTokens = 4000
        codingBackup.responseTimeout = 90
        conversationBackup.responseTimeout = 45
        codingElevenLabs = codingBackup
        elevenLabs = conversationBackup
        codex = codingClient ?? RateLimitFallbackClient(primary: CodexClient(), fallback: codingBackup)
        conversationCodex = conversationClient ?? RateLimitFallbackClient(primary: CodexClient(), fallback: conversationBackup)
        context = defaults.string(forKey: "context") ?? ""
        resume = defaults.string(forKey: "resume") ?? ""
        language = defaults.string(forKey: "language") ?? "Python"
        codexPath = defaults.string(forKey: "codexPath") ?? CodexClient.discover()
        fastMode = defaults.object(forKey: "fastMode") as? Bool ?? true
        codingModel = defaults.string(forKey: "codingModel") ?? "gpt-5.6-sol"
        conversationModel = defaults.string(forKey: "conversationModel") ?? "gpt-5.6-sol"
        codingEffort = defaults.string(forKey: "codingEffort") ?? "medium"
        conversationEffort = defaults.string(forKey: "conversationEffort") ?? "low"
        let selectedEnvironmentFile = defaults.string(forKey: "environmentFile") ?? EnvironmentFile.discover()
        environmentFile = selectedEnvironmentFile
        conversationProvider = conversationClient != nil ? .codex :
            defaults.string(forKey: "conversationProvider").flatMap(ConversationProvider.init(rawValue:)) ?? .codex
        autoWidth = defaults.object(forKey: "autoWidth") as? Bool ?? true
        opacity = defaults.object(forKey: "opacity") as? Double ?? 0.94
        brightness = defaults.object(forKey: "brightness") as? Double ?? 0.72
        fontSize = defaults.object(forKey: "fontSize") as? Double ?? 14
        self.audio.onTranscript = { [weak self] text in self?.received(text) }
        self.audio.onSpeechActivity = { [weak self] in
            guard let self else { return }
            if !(self.directAskActive && self.directUsesMainMicrophone) { self.scheduleAutomaticAnswer() }
        }
        self.audio.onRecovery = { [weak self] in self?.status = "Reconnecting speech recognition · audio remains on" }
        self.audio.onError = { [weak self] message in
            self?.listening = false; self?.audioStarting = false
            if self?.directAskActive != true || self?.directUsesMainMicrophone == true { self?.cancelConversation() }
            self?.error = message
            if self?.directUsesMainMicrophone == true { self?.directAudioFailed(message) }
        }
        self.directAudio.onTranscript = { [weak self] text in self?.receivedDirect(text) }
        self.directAudio.onSpeechActivity = { }
        self.directAudio.onRecovery = { [weak self] in self?.directAskStatus = "Reconnecting speech recognition · microphone remains on" }
        self.directAudio.onError = { [weak self] message in self?.directAudioFailed(message) }
        prepareSources()
    }

    private static func migrateGovernancePrompt(_ defaults: UserDefaults) {
        var prompts = defaults.dictionary(forKey: "systemPrompts") as? [String: String] ?? [:]
        let key = AnswerMode.digitalExtremes.rawValue
        guard let old = prompts[key],
              old.trimmingCharacters(in: .whitespacesAndNewlines).hasPrefix("You help a co-op student answer a Digital Extremes Web Developer interview aloud.") else { return }
        if defaults.string(forKey: "legacyDigitalExtremesPrompt") == nil {
            defaults.set(old, forKey: "legacyDigitalExtremesPrompt")
        }
        prompts.removeValue(forKey: key)
        defaults.set(prompts, forKey: "systemPrompts")
    }

    private static func migrateModelDefaults(_ defaults: UserDefaults) {
        guard !defaults.bool(forKey: "modelDefaults040") else { return }
        let shipped = ["gpt-5.6-terra", "gpt-5.6-luna", "gpt-6-luna", "gpt-6.1-sol"]
        for key in ["codingModel", "conversationModel"] {
            if let value = defaults.string(forKey: key), shipped.contains(value) {
                defaults.set("gpt-5.6-sol", forKey: key)
            }
        }
        // Use Codex for the new default; ElevenLabs remains an explicit opt-in.
        defaults.set(ConversationProvider.codex.rawValue, forKey: "conversationProvider")
        defaults.set(true, forKey: "modelDefaults040")
    }

    func checkAuth(login: Bool = false) {
        guard !authBusy else { return }
        authBusy = true
        authStatus = login ? "Complete sign-in in your browser…" : "Checking Codex…"
        Task {
            defer { authBusy = false }
            do { authStatus = try await authentication.auth(executable: codexPath, login: login) }
            catch { authStatus = error.localizedDescription }
        }
    }

    func solve(capture: Bool = false, conversation: Bool = false) {
        if directAskActive { submitDirectAsk(); return }
        if conversation || (!capture && mode.isSpoken) { suggest(useTypedQuestion: !conversation); return }
        guard !busy else { return }
        if !capture && question.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && transcript.isEmpty {
            error = "Type a question, capture your screen, or start audio first."; return
        }
        if let message = references.validationMessage { error = message; return }
        busy = true; error = nil
        let started = Date()
        status = capture ? "Capturing display under your pointer…" : "Thinking with Codex…"
        let id = UUID(); requestID = id
        let selectedMode = mode
        let savedReferences = references
        let asked = question; let speech = transcript; let personal = context; let savedResume = resume
        let previous = capture ? "" : answer; let selectedLanguage = language
        let selectedPrompt = customPrompt(for: selectedMode)
        let delivery = spokenDelivery
        let path = codexPath
        let selectedModel = selectedMode.usesCodingModel ? codingModel : conversationModel
        let effort = selectedMode.usesCodingModel ? codingEffort : conversationEffort
        if let client = codex as? CodexClient { client.serviceTier = fastMode ? "fast" : nil }
        if let client = codex as? RateLimitFallbackClient {
            client.serviceTier = fastMode ? "fast" : nil
            client.fallbackExecutable = environmentFile
            codingElevenLabs.systemPrompt = Prompt.resolvedSystem(mode: selectedMode, custom: selectedPrompt, references: savedReferences, delivery: delivery)
            client.onFallback = { [weak self] in self?.status = "Codex rate-limited · answering with ElevenLabs · GPT-6.1 Sol…" }
        }
        currentProblem = question
        let draining = codingDrain
        requestTask = Task {
            defer { if requestID == id { busy = false; requestTask = nil } }
            do {
                await draining?.value
                try Task.checkCancellation()
                let captureStart = Date()
                let image = capture ? try await screenshot() : nil
                let captureSeconds = Date().timeIntervalSince(captureStart)
                try Task.checkCancellation()
                let lookupStart = Date()
                if let image {
                    lastScreenText = ""
                    currentProblem = ""
                    status = "Reading screen text locally…"
                    await ScreenText.prepare().value
                    try Task.checkCancellation()
                    let recognized = try await Task.detached { try ScreenText.read(image) }.value
                    try Task.checkCancellation()
                    guard requestID == id else { throw CancellationError() }
                    guard !recognized.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
                        throw ICRIPError.message("No readable text found on screen. Capture a clearer question or type it. Diagrams and images cannot be read in text-only capture mode.")
                    }
                    lastScreenText = recognized
                    currentProblem = recognized
                }
                try Task.checkCancellation()
                status = "Finding relevant source passages…"
                let query = asked + "\n" + lastScreenText + "\n" + String(speech.suffix(2400))
                let selection = try await referenceSearch.select(query: query, context: savedReferences)
                try Task.checkCancellation()
                let lookupSeconds = Date().timeIntervalSince(lookupStart)
                let imageQuestion = asked + (lastScreenText.isEmpty ? "" : "\nScreen text extracted locally with OCR (may contain recognition errors; ask for clarification if incomplete):\n" + lastScreenText)
                let prompt = Prompt.make(mode: selectedMode, language: selectedLanguage, context: personal,
                    question: imageQuestion, transcript: speech, previousAnswer: previous, resume: savedResume,
                    systemPrompt: selectedPrompt, references: selection.context, delivery: delivery)
                status = selection.isPartial ? "Answering with \(selection.passageCount) source passages…" : "Thinking with Codex…"
                let modelStart = Date()
                let text = try await codex.answer(executable: path, prompt: prompt, image: nil, model: selectedModel, effort: effort)
                try Task.checkCancellation()
                guard requestID == id else { return }
                if selectedMode.isJobInterview {
                    conversationQuestion = currentProblem
                    conversationTips = SpokenScriptLayout.format(text, delivery: delivery); completedTips = text
                    conversationStatus = "Screen question answered · \(selectedMode.displayName)"
                } else { answer = text }
                performanceDetails = String(format: "Capture %.2fs · OCR/search %.2fs · model %.2fs · %d of %d source characters sent", captureSeconds, lookupSeconds, Date().timeIntervalSince(modelStart), selection.sentCharacters, selection.totalCharacters)
                status = String(format: "%@ · %.1fs · %@", capture ? "Screen answer" : "Answer ready",
                                Date().timeIntervalSince(started), (codex as? RateLimitFallbackClient)?.usedFallback == true ? "ElevenLabs · GPT-6.1 Sol" : selectedModel)
            } catch is CancellationError { if requestID == id { status = "Cancelled" } }
            catch { if requestID == id { self.error = error.localizedDescription; status = "Couldn’t complete request" } }
        }
    }

    func suggest(useTypedQuestion: Bool = true) {
        if directAskActive { submitDirectAsk(); return }
        guard !conversationBusy else { return }
        let asked = useTypedQuestion ? question.trimmingCharacters(in: .whitespacesAndNewlines) : ""
        guard !asked.isEmpty || !transcript.isEmpty else {
                conversationError = "Start meeting audio or dictate a question in Direct Ask."; return
        }
        let spoken = asked.isEmpty ? automaticQuestionContext.prepare(speech: transcript) : ""
        guard !asked.isEmpty || !spoken.isEmpty else {
            conversationError = "Speak or type a new question first."; return
        }
        generateConversation(asked: asked.isEmpty ? spoken : asked,
                             speech: transcript, direct: false,
                             latestSpeech: asked.isEmpty ? automaticQuestionContext.latestSpeech : asked)
    }

    private func generateConversation(asked: String, speech: String, direct: Bool, latestSpeech: String = "") {
        if let message = references.validationMessage {
            conversationError = message
            if direct { directAskStatus = "Couldn’t answer · review your source settings" }
            return
        }
        if mode.isJobInterview {
            cancelCoding(); requestID = UUID(); busy = false
        }
        conversationQuestion = asked
        conversationLatestSpeech = latestSpeech.isEmpty ? asked : latestSpeech
        let id = UUID(); conversationID = id
        let started = Date()
        let previousTips = completedTips
        let questionHistory = spokenQuestionHistory.joined(separator: "\n\n")
        let latest = conversationLatestSpeech
        conversationBusy = true; conversationError = nil
        conversationTips = ""
        conversationIsDirect = direct
        let template = mode.spokenTemplate
        let delivery = spokenDelivery
        let selectedSystem = Prompt.resolvedSystem(mode: template, custom: customPrompt(for: template), references: references, delivery: delivery)
        let fast = conversationProvider == .elevenLabs
        elevenLabs.systemPrompt = selectedSystem
        conversationStatus = "Thinking · \(conversationProvider.rawValue) · \(conversationModel)"
        let savedReferences = references; let savedContext = context; let savedResume = resume
        let screenText = direct || template.isJobInterview ? "" : lastScreenText
        let code = !direct && !template.isJobInterview && references.includePersonalContext ? "Problem: \(currentProblem)\n\(answer)" : ""
        let selectedPrompt = customPrompt(for: template); let selectedLanguage = language
        let capturedQuestion = asked + (screenText.isEmpty ? "" : "\nScreen text extracted locally with OCR:\n" + screenText)
        let searchQuestion = asked + "\n" + screenText + "\n" + String(speech.suffix(template.transcriptLimit))
        let path = fast ? environmentFile : codexPath
        let client: any AnswerGenerating = fast ? elevenLabs : conversationCodex
        if let codexClient = client as? CodexClient { codexClient.serviceTier = fastMode ? "fast" : nil }
        if let fallback = client as? RateLimitFallbackClient {
            fallback.serviceTier = fastMode ? "fast" : nil
            fallback.fallbackExecutable = environmentFile
            fallback.onFallback = { [weak self] in self?.conversationStatus = "Codex rate-limited · answering with ElevenLabs · GPT-6.1 Sol…" }
        }
        let selectedModel = conversationModel; let effort = conversationEffort
        var firstLatency: TimeInterval?
        if fast {
            elevenLabs.onPartial = { [weak self] text in
                guard let self, self.conversationID == id else { return }
                if firstLatency == nil { firstLatency = Date().timeIntervalSince(started) }
                self.conversationTips = SpokenScriptLayout.format(text, delivery: delivery)
                self.conversationStatus = String(format: "First text %.1fs · streaming", firstLatency!)
            }
        }
        let draining = conversationDrain
        conversationTask = Task {
            defer {
                if conversationID == id {
                    conversationBusy = false; conversationTask = nil
                    if direct { directAnswerSubmitting = false }
                    if fast { elevenLabs.onPartial = nil }
                }
            }
            do {
                // Cancellation finishes releasing the provider before its replacement starts.
                await draining?.value
                try Task.checkCancellation()
                let selection = try await referenceSearch.select(query: searchQuestion, context: savedReferences)
                try Task.checkCancellation()
                let prompt = fast ? Prompt.fastConversation(context: savedContext, resume: savedResume, question: capturedQuestion,
                    transcript: speech, previousAnswer: previousTips, codingContext: code, references: selection.context, mode: template,
                    questionContext: questionHistory, delivery: delivery, latestSpeech: latest) :
                    Prompt.make(mode: template, language: selectedLanguage, context: savedContext, question: capturedQuestion,
                        transcript: speech, previousAnswer: previousTips, resume: savedResume, codingContext: code,
                        systemPrompt: selectedPrompt, references: selection.context, questionContext: questionHistory, delivery: delivery, latestSpeech: latest)
                let text = try await client.answer(executable: path, prompt: prompt, image: nil, model: selectedModel, effort: effort)
                try Task.checkCancellation()
                guard conversationID == id else { return }
                conversationTips = SpokenScriptLayout.format(text, delivery: delivery)
                completedTips = text
                if direct {
                    directTurn.commit(speech)
                    directAskStatus = "Answer ready · dictate another question or stop listening"
                } else {
                    automaticTurn.commit(speech)
                }
                spokenQuestionHistory = Array((spokenQuestionHistory + [asked]).suffix(3))
                conversationStatus = String(format: "Ready · %.1fs · %@", Date().timeIntervalSince(started), fast ? "ElevenLabs" : ((client as? RateLimitFallbackClient)?.usedFallback == true ? "ElevenLabs · GPT-6.1 Sol" : "Codex"))
                if fast && listening && automatic && !directAskActive {
                    // The client rotates after eight answers; warm the next session before speech ends.
                    Task { [weak self] in
                        await Task.yield()
                        self?.prepareConversation()
                    }
                }
            } catch is CancellationError {
                if conversationID == id { conversationStatus = "Cancelled" }
            } catch {
                guard conversationID == id else { return }
                conversationTips = ""
                conversationError = error.localizedDescription; conversationStatus = "Couldn’t update tips"
                if direct { directAskStatus = "Couldn’t answer · review the question and choose Answer to retry" }
            }
        }
    }

    func cancelConversation(cancelScheduled: Bool = true) {
        if conversationBusy { conversationTips = "" }
        conversationID = UUID(); conversationTask?.cancel()
        if let conversationTask { conversationDrain = conversationTask }
        conversationTask = nil
        conversationCodex.cancel(); elevenLabs.cancel(); elevenLabs.onPartial = nil
        warmID = UUID(); warmTask?.cancel(); warmTask = nil
        conversationBusy = false; conversationStatus = "Cancelled"
        directAnswerSubmitting = false
        if cancelScheduled { suggestionTask?.cancel() }
    }

    func prepareConversation() {
        guard conversationProvider == .elevenLabs, warmTask == nil, !conversationBusy else { return }
        guard references.validationMessage == nil else { return }
        elevenLabs.systemPrompt = Prompt.resolvedSystem(mode: mode.spokenTemplate, custom: customPrompt(for: mode.spokenTemplate), references: references, delivery: spokenDelivery)
        let file = environmentFile; let model = conversationModel; let effort = conversationEffort
        let id = UUID(); warmID = id
        if conversationTips.isEmpty { conversationStatus = "Preparing ElevenLabs connection…" }
        warmTask = Task {
            defer { if warmID == id { warmTask = nil } }
            do {
                try await elevenLabs.warm(environmentFile: file, model: model, effort: effort)
                if warmID == id && !conversationBusy {
                    conversationError = nil
                    if conversationTips.isEmpty { conversationStatus = "ElevenLabs ready for questions" }
                }
            }
            catch is CancellationError { }
            catch {
                if warmID == id && !conversationBusy {
                    conversationError = error.localizedDescription; conversationStatus = "Connection unavailable"
                }
            }
        }
    }
    func cancelCoding() {
        requestTask?.cancel()
        if let requestTask { codingDrain = requestTask }
        codex.cancel()
    }
    func cancel() { cancelCoding(); cancelConversation() }

    func toggleAudio() {
        guard !directAskActive || source != .microphone else {
            error = "Turn off Direct Ask before changing microphone listening."; return
        }
        if listening || audioStarting {
            audioGeneration = UUID()
            audioTask?.cancel(); listening = false; audioStarting = false
            suggestionTask?.cancel()
            cancelConversation()
            audioTask = Task { await audio.stop() }
            status = "Audio stopped"
            return
        }
        audioStarting = true; error = nil; transcript = ""; gate = SuggestionGate()
        automaticTurn.reset(); spokenQuestionHistory = []
        automaticQuestionContext.reset()
        prepareConversation()
        let selectedSource = source
        let id = UUID(); audioGeneration = id
        let draining = audioTask
        audioTask = Task {
            defer { if audioGeneration == id { audioStarting = false } }
            do {
                await draining?.value
                try Task.checkCancellation()
                try await audio.start(source: selectedSource)
                try Task.checkCancellation()
                guard audioGeneration == id else { return }
                listening = true; automatic = true
                status = "Listening · \(selectedSource.rawValue) · answers update automatically"
            } catch is CancellationError { }
            catch {
                guard audioGeneration == id else { return }
                self.error = error.localizedDescription; listening = false; cancelConversation()
            }
        }
    }

    func received(_ text: String) {
        let normalized = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard normalized != transcript else { return }
        transcript = normalized
        automaticTurn.update(normalized)
        if directAskActive {
            if directUsesMainMicrophone { receivedDirect(normalized) }
            return
        }
        guard automatic else { return }
        guard automaticQuestionContext.hasMeaningfulUpdate(speech: normalized) else {
            _ = automaticQuestionContext.prepare(speech: normalized)
            automaticTurn.commit(normalized)
            return
        }
        if conversationBusy { cancelConversation() }
        if !automaticTurn.pending.isEmpty { conversationTips = "" }
        scheduleAutomaticAnswer()
    }

    private func scheduleAutomaticAnswer() {
        guard automatic, !directAskActive, listening || audioStarting else { return }
        // Start connecting while the question is still being spoken.
        prepareConversation()
        suggestionTask?.cancel()
        let delay = UInt64(min(3, max(0.8, answerPause)) * 1_000_000_000)
        suggestionTask = Task {
            do { try await Task.sleep(nanoseconds: delay) } catch { return }
            guard !Task.isCancelled, automatic, !directAskActive, listening || audioStarting,
                  !automaticTurn.pending.isEmpty,
                  automaticQuestionContext.hasMeaningfulUpdate(speech: transcript),
                  gate.accept(transcript, minimumCharacters: automaticQuestionContext.question.isEmpty ? 16 : 1) else { return }
            // New speech supersedes an unfinished answer, so stale requests never queue.
            if conversationBusy { cancelConversation(cancelScheduled: false) }
            suggest(useTypedQuestion: false)
        }
    }

    func toggleDirectAsk() {
        if directAskActive { stopDirectAsk(); return }
        activateDirectAsk()
    }

    private func activateDirectAsk() {
        directAskActive = true; directAskError = nil
        cancelConversation(); cancelCoding(); requestID = UUID(); busy = false
        conversationQuestion = ""
        lastDirectSubmitted = ""; directAnswerSubmitting = false
        directUsesMainMicrophone = source == .microphone && (listening || audioStarting)
        directTurn.reset(to: directUsesMainMicrophone ? transcript : "")
        directQuestion = ""
        if directUsesMainMicrophone {
            directAskStatus = "Listening · review the transcription, then choose Answer"; return
        }
        directAskStarting = true; directAskStatus = "Starting microphone…"
        let id = UUID(); directGeneration = id
        let draining = directAudioTask
        directAudioTask = Task {
            defer { if directGeneration == id { directAskStarting = false } }
            do {
                await draining?.value
                try Task.checkCancellation()
                try await directAudio.start(source: .microphone)
                try Task.checkCancellation()
                guard directGeneration == id, directAskActive else { return }
                directAskStatus = "Listening · review the transcription, then choose Answer"
            } catch is CancellationError { }
            catch {
                guard directGeneration == id else { return }
                directAudioFailed(error.localizedDescription)
            }
        }
    }

    func stopDirectAsk(resumeAutomatic: Bool = true) {
        guard directAskActive || directAskStarting else { return }
        directAskActive = false; directAskStarting = false; directGeneration = UUID()
        directAudioTask?.cancel()
        if !directUsesMainMicrophone {
            let draining = directAudioTask
            directAudioTask = Task { await draining?.value; await directAudio.stop() }
        }
        directUsesMainMicrophone = false
        if conversationIsDirect { cancelConversation() }
        // Discard background speech captured during override, never replay it as a new ask.
        automaticTurn.reset(to: transcript); gate = SuggestionGate()
        automaticQuestionContext.reset(to: transcript)
        directAskStatus = "Click Direct Ask to dictate · ⌘⇧D"
        directAskError = nil
        if resumeAutomatic { conversationStatus = "Ready for spoken questions" }
    }

    private func directAudioFailed(_ message: String) {
        guard directAskActive else { return }
        directAskStarting = false; directAskError = message
        directAskStatus = "Microphone unavailable · check microphone and speech permissions, then retry"
        // Keep override active so a background answer cannot replace the user's request.
    }

    private func receivedDirect(_ text: String) {
        guard directAskActive, !directAnswerSubmitting else { return }
        let normalized = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard normalized != directTurn.latest else { return }
        directTurn.update(normalized)
        let pending = directTurn.pending
        guard !pending.isEmpty else { return }
        updatingDirectSpeech = true; directQuestion = pending; updatingDirectSpeech = false
        directAskStatus = "Listening · review the transcription, then choose Answer"
    }

    func submitDirectAsk() {
        let asked = directQuestion.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !asked.isEmpty else { directAskStatus = "Speak a question first"; return }
        if !directAskActive {
            activateDirectAsk()
            updatingDirectSpeech = true; directQuestion = asked; updatingDirectSpeech = false
        }
        cancelConversation(); cancelCoding(); requestID = UUID(); busy = false
        guard references.validationMessage == nil else {
            directAskStatus = "Couldn’t answer · review your source settings"
            return
        }
        directAnswerSubmitting = true
        lastDirectSubmitted = asked
        directAskStatus = "Answering your question…"
        // Only the direct microphone transcript is eligible; meeting speech cannot override it.
        generateConversation(asked: asked, speech: directTurn.latest, direct: true)
    }

    func clear() {
        guard !anyBusy && !listening && !audioStarting && !directAskActive else { error = "Stop audio and Direct Ask and cancel the current answer before clearing."; return }
        suggestionTask?.cancel(); question = ""; transcript = ""; answer = ""; error = nil; gate = SuggestionGate()
        elevenLabs.cancel(); warmID = UUID(); warmTask?.cancel(); warmTask = nil
        conversationTips = ""; conversationError = nil; conversationStatus = "Ready for spoken questions"
        conversationQuestion = ""
        completedTips = ""
        currentProblem = ""; lastScreenText = ""; performanceDetails = ""; status = "New session"
        automaticTurn.reset(); directTurn.reset(); spokenQuestionHistory = []
        automaticQuestionContext.reset(); conversationLatestSpeech = ""
        directQuestion = ""
    }

    func shutdown() {
        stopDirectAsk(resumeAutomatic: false)
        cancel(); authentication.cancel(); audioTask?.cancel()
        Task { await audio.stop() }
    }
}
