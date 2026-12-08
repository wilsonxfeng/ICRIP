import AppKit
import AVFoundation
import Speech
import ICRIPCore

enum AudioSource: String, CaseIterable { case system = "Meeting audio", microphone = "Microphone" }

@MainActor protocol AudioCapturing: AnyObject {
    var onTranscript: ((String) -> Void)? { get set }
    var onError: ((String) -> Void)? { get set }
    var onSpeechActivity: (() -> Void)? { get set }
    var onRecovery: (() -> Void)? { get set }
    func start(source: AudioSource) async throws
    func stop() async
}

enum SpeechActivity {
    static func detected(in buffer: AVAudioPCMBuffer) -> Bool {
        guard buffer.frameLength > 0, let samples = buffer.floatChannelData?[0] else { return false }
        let step = max(1, Int(buffer.frameLength) / 256)
        var energy: Float = 0; var count: Float = 0
        for index in stride(from: 0, to: Int(buffer.frameLength), by: step) {
            let value = samples[index * buffer.stride]
            energy += value * value; count += 1
        }
        return energy / max(1, count) > 0.000225 // RMS > 0.015; transcription still determines words.
    }
}

/// Serializes realtime audio appends against recognition-request rotation.
private final class AudioSink {
    private let lock = NSLock()
    private var request: SFSpeechAudioBufferRecognitionRequest?
    var onActivity: (() -> Void)?
    private var lastActivity = Date.distantPast
    func set(_ value: SFSpeechAudioBufferRecognitionRequest?) {
        lock.lock(); defer { lock.unlock() }
        request = value
    }
    func append(_ buffer: AVAudioPCMBuffer) {
        lock.lock(); defer { lock.unlock() }
        request?.append(buffer)
        if Date().timeIntervalSince(lastActivity) >= 0.15, SpeechActivity.detected(in: buffer) {
            lastActivity = Date(); onActivity?()
        }
    }
}

@MainActor final class AudioService: AudioCapturing {
    var onTranscript: ((String) -> Void)?
    var onError: ((String) -> Void)?
    var onSpeechActivity: (() -> Void)?
    var onRecovery: (() -> Void)?
    private let sink = AudioSink()
    // Stored as AnyObject so the app can still offer Microphone on macOS 14.0/14.1.
    private var systemTap: AnyObject?
    private var engine: AVAudioEngine?
    private var recognizer: SFSpeechRecognizer?
    private var recognition: SFSpeechRecognitionTask?
    private var request: SFSpeechAudioBufferRecognitionRequest?
    private var rotation: Task<Void, Never>?
    private var committed = ""
    private var partial = ""
    private var active = false
    private var generation = UUID()
    private var recognitionID = UUID()
    private var recovery: Task<Void, Never>?
    private var consecutiveFailures = 0
    private var recognitionStarted = Date()
    private var lastSpeech = Date.distantPast

    init() {
        sink.onActivity = { [weak self] in
            Task { @MainActor in
                guard let self, self.active else { return }
                self.lastSpeech = Date()
                self.onSpeechActivity?()
            }
        }
    }

    func start(source: AudioSource) async throws {
        await stop()
        let token = UUID()
        generation = token
        let permission = await withCheckedContinuation { continuation in
            SFSpeechRecognizer.requestAuthorization { continuation.resume(returning: $0) }
        }
        try Task.checkCancellation()
        guard generation == token else { throw CancellationError() }
        guard permission == .authorized else { throw ICRIPError.message("Allow Speech Recognition for ICRIP in System Settings.") }
        guard let recognizer = SFSpeechRecognizer(locale: Locale(identifier: "en-US")),
              recognizer.isAvailable, recognizer.supportsOnDeviceRecognition else {
            throw ICRIPError.message("On-device English speech recognition is unavailable. Enable or download English dictation in macOS Settings, then restart Direct Ask.")
        }
        self.recognizer = recognizer
        committed = ""; partial = ""; active = true; consecutiveFailures = 0
        lastSpeech = .distantPast
        beginRecognition()
        do {
            if source == .microphone {
                let allowed = await AVCaptureDevice.requestAccess(for: .audio)
                try Task.checkCancellation()
                guard generation == token else { throw CancellationError() }
                guard allowed else { throw ICRIPError.message("Allow Microphone access for ICRIP in System Settings.") }
                let engine = AVAudioEngine()
                // A recording tap is shared input. Never set device hog mode, default input,
                // hardware mute/volume, voice processing, or another app's audio session.
                let input = engine.inputNode
                let format = input.outputFormat(forBus: 0)
                guard format.sampleRate > 0 else { throw ICRIPError.message("No microphone is available.") }
                let sink = self.sink
                input.installTap(onBus: 0, bufferSize: 1024, format: format) { buffer, _ in sink.append(buffer) }
                self.engine = engine
                engine.prepare()
                try engine.start()
            } else {
                guard #available(macOS 14.2, *) else {
                    throw ICRIPError.message("Audio-only Meeting input requires macOS 14.2 or later. Use Microphone input on this version of macOS.")
                }
                let tap = SystemAudioTap()
                systemTap = tap
                let sink = self.sink
                try tap.start { buffer in sink.append(buffer) }
                try Task.checkCancellation()
            }
            rotation = Task { [weak self] in
                while !Task.isCancelled {
                    do { try await Task.sleep(nanoseconds: 5_000_000_000) } catch { return }
                    guard let self else { return }
                    let age = Date().timeIntervalSince(self.recognitionStarted)
                    if age >= 55 || (age >= 40 && Date().timeIntervalSince(self.lastSpeech) >= 0.8) { self.rotate() }
                }
            }
        } catch { if generation == token { await stop() }; throw error }
    }

    func stop() async {
        active = false; generation = UUID(); recognitionID = UUID()
        rotation?.cancel(); rotation = nil
        recovery?.cancel(); recovery = nil
        sink.set(nil)
        request?.endAudio(); request = nil
        recognition?.cancel(); recognition = nil
        if let engine { engine.stop(); engine.inputNode.removeTap(onBus: 0) }
        engine = nil
        if #available(macOS 14.2, *), let tap = systemTap as? SystemAudioTap { tap.stop() }
        systemTap = nil
    }

    private func fail(_ message: String) async {
        guard active else { return }
        await stop()
        onError?(message)
    }

    private func rotate() {
        guard active else { return }
        recovery?.cancel(); recovery = nil
        if !partial.isEmpty { committed = String((committed + " " + partial).suffix(12000)); partial = "" }
        recognitionID = UUID()
        sink.set(nil); request?.endAudio(); recognition?.cancel()
        beginRecognition()
    }

    private func beginRecognition() {
        recognitionStarted = Date()
        let request = SFSpeechAudioBufferRecognitionRequest()
        request.shouldReportPartialResults = true
        request.taskHint = .dictation
        request.requiresOnDeviceRecognition = true
        request.addsPunctuation = true
        self.request = request
        sink.set(request)
        let id = UUID(); recognitionID = id
        recognition = recognizer?.recognitionTask(with: request) { [weak self] result, error in
            Task { @MainActor in
                guard let self, self.active, self.recognitionID == id else { return }
                if let result {
                    self.partial = result.bestTranscription.formattedString
                    if !self.partial.isEmpty { self.consecutiveFailures = 0 }
                    self.onTranscript?(String((self.committed + " " + self.partial).suffix(12000)))
                    if result.isFinal { self.rotate(); return }
                }
                if let error {
                    // Recognition services can end a request on silence or a temporary failure.
                    // Restart recognition, preserving words and the existing audio input.
                    let noSpeech = (error as NSError).code == 1110
                    if !noSpeech { self.consecutiveFailures += 1 }
                    guard SFSpeechRecognizer.authorizationStatus() == .authorized,
                          self.consecutiveFailures <= 3 else {
                        await self.fail("Speech recognition stopped: \(error.localizedDescription). Turn Direct Ask off and on to retry.")
                        return
                    }
                    self.recognitionID = UUID()
                    self.sink.set(nil)
                    self.request?.endAudio(); self.recognition?.cancel()
                    self.onRecovery?()
                    self.recovery?.cancel()
                    let token = self.generation
                    self.recovery = Task { [weak self] in
                        do { try await Task.sleep(nanoseconds: 300_000_000) } catch { return }
                        guard let self, self.active, self.generation == token else { return }
                        self.rotate()
                    }
                }
            }
        }
    }
}
