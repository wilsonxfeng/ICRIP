import Foundation
import CryptoKit

@MainActor public protocol StreamingAnswerGenerating: AnswerGenerating {
    var onPartial: ((String) -> Void)? { get set }
}

@MainActor protocol ConversationSocket: AnyObject {
    func send(_ text: String) async throws
    func receive() async throws -> String
    func close()
}

@MainActor private final class NativeConversationSocket: ConversationSocket {
    let task: URLSessionWebSocketTask
    init(url: URL, session: URLSession) { task = session.webSocketTask(with: url); task.resume() }
    func send(_ text: String) async throws { try await task.send(.string(text)) }
    func receive() async throws -> String {
        switch try await task.receive() {
        case .string(let value): return value
        case .data(let data): return String(decoding: data, as: UTF8.self)
        @unknown default: throw ICRIPError.message("Unsupported conversation event.")
        }
    }
    func close() { task.cancel(with: .normalClosure, reason: nil) }
}

/// Private, text-only agent. Apple Speech stays local; this client never sends audio.
@MainActor public final class ElevenLabsClient: StreamingAnswerGenerating {
    public var maxTokens = 700
    public var responseTimeout: UInt64 = 12
    public var systemPrompt = Prompt.conversationSystem
    public var onPartial: ((String) -> Void)?
    private let defaults: UserDefaults
    private let api: (URLRequest) async throws -> (Data, HTTPURLResponse)
    private let socketFactory: (URL) -> any ConversationSocket
    private var socket: (any ConversationSocket)?
    private var ready = false
    private var connectionKey = ""
    private var revision = UUID()
    private var connecting: Task<Void, Error>?
    private var reader: Task<Void, Never>?
    private var deadline: Task<Void, Never>?
    private var idle: Task<Void, Never>?
    private var pending: CheckedContinuation<String, Error>?
    private var activeRequest: UUID?
    private var buffer = ""
    private var responseID: String?
    private var turns = 0
    private var sentProfile: [String: String]?

    public convenience init(defaults: UserDefaults = .standard) {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.timeoutIntervalForRequest = 8
        let session = URLSession(configuration: configuration)
        self.init(defaults: defaults, api: { request in
            let (data, response) = try await session.data(for: request)
            guard let response = response as? HTTPURLResponse else { throw ICRIPError.message("Invalid ElevenLabs response.") }
            return (data, response)
        }, socketFactory: { NativeConversationSocket(url: $0, session: session) })
    }

    init(defaults: UserDefaults, api: @escaping (URLRequest) async throws -> (Data, HTTPURLResponse),
         socketFactory: @escaping (URL) -> any ConversationSocket) {
        self.defaults = defaults; self.api = api; self.socketFactory = socketFactory
    }

    public func warm(environmentFile: String, model: String, effort: String) async throws {
        try await ensureConnected(path: environmentFile, model: model, effort: effort)
        scheduleIdle()
    }

    public func answer(executable: String, prompt: String, image: Data?, model: String, effort: String) async throws -> String {
        guard activeRequest == nil else { throw ICRIPError.message("A conversation answer is already running.") }
        let id = UUID(); activeRequest = id
        defer { if activeRequest == id { activeRequest = nil; scheduleIdle() } }
        return try await withTaskCancellationHandler {
            do {
                try await ensureConnected(path: executable, model: model, effort: effort)
                try Task.checkCancellation()
                guard activeRequest == id, let socket else { throw CancellationError() }
                idle?.cancel(); buffer = ""; responseID = nil; turns += 1
                let outgoing = sessionPrompt(prompt)
                return try await withCheckedThrowingContinuation { continuation in
                    pending = continuation
                    let timeout = responseTimeout
                    deadline = Task { [weak self] in
                        do { try await Task.sleep(nanoseconds: timeout * 1_000_000_000) } catch { return }
                        guard let self, self.activeRequest == id else { return }
                        self.fail(ICRIPError.message("ElevenLabs took too long. Try again; check your connection if this persists."))
                    }
                    Task { [weak self] in
                        do {
                            try await socket.send(Self.json(["type": "user_message", "text": outgoing.text]))
                            if self?.activeRequest == id { self?.sentProfile = outgoing.profile }
                        }
                        catch { if self?.activeRequest == id { self?.fail(Self.connectionError(error)) } }
                    }
                }
            } catch {
                if activeRequest == id { disconnect() }
                throw Self.connectionError(error)
            }
        } onCancel: {
            Task { @MainActor [weak self] in
                if self?.activeRequest == id { self?.cancel() }
            }
        }
    }

    public func cancel() {
        activeRequest = nil
        fail(CancellationError())
    }

    private func sessionPrompt(_ prompt: String) -> (text: String, profile: [String: String]?) {
        guard var fields = try? JSONSerialization.jsonObject(with: Data(prompt.utf8)) as? [String: String],
              let context = fields["personal_context"], let resume = fields["resume_text"],
              fields["question"] != nil, fields["recent_transcript"] != nil else {
            return (prompt, nil)
        }
        let profile = ["personal_context": context, "resume_text": resume]
        if profile == sentProfile {
            fields.removeValue(forKey: "personal_context")
            fields.removeValue(forKey: "resume_text")
        }
        return (Self.json(fields), profile)
    }

    private func ensureConnected(path: String, model: String, effort: String) async throws {
        // Protected/network-backed files can block open(). Keep that off the UI thread.
        let key = try await Task.detached { try EnvironmentFile.key(path: path) }.value
        try Task.checkCancellation()
        let fingerprint = SHA256.hash(data: Data((key + model + effort + systemPrompt + String(maxTokens)).utf8))
            .map { String(format: "%02x", $0) }.joined()
        if connectionKey != fingerprint {
            disconnect(); connectionKey = fingerprint
        }
        idle?.cancel()
        if ready { return }
        if let connecting { try await connecting.value; return }
        let token = revision
        let task = Task { [weak self] in
            guard let self else { throw CancellationError() }
            let cacheKey = "elevenAgent." + fingerprint
            var agent = defaults.string(forKey: cacheKey)
            if agent == nil {
                let created = try await request("/v1/convai/agents/create", key: key, body: Self.agentConfiguration(model: model, effort: effort, systemPrompt: systemPrompt, maxTokens: maxTokens))
                guard let identifier = created["agent_id"] as? String else { throw ICRIPError.message("ElevenLabs did not return an agent identifier.") }
                agent = identifier; defaults.set(identifier, forKey: cacheKey)
            }
            try Task.checkCancellation()
            guard revision == token else { throw CancellationError() }
            let signed: [String: Any]
            do { signed = try await request("/v1/convai/conversation/get-signed-url?agent_id=" + agent!, key: key) }
            catch APIError.status(404) {
                defaults.removeObject(forKey: cacheKey)
                throw ICRIPError.message("The ICRIP ElevenLabs agent was deleted. Try Suggest again to recreate it.")
            }
            guard let value = signed["signed_url"] as? String, let url = URL(string: value),
                  url.scheme == "wss", url.host == "api.elevenlabs.io" else {
                throw ICRIPError.message("ElevenLabs returned an invalid connection address.")
            }
            try Task.checkCancellation()
            guard revision == token else { throw CancellationError() }
            let connection = socketFactory(url); socket = connection
            let handshakeTimeout = Task {
                do { try await Task.sleep(nanoseconds: 8_000_000_000) } catch { return }
                connection.close()
            }
            defer { handshakeTimeout.cancel() }
            try await connection.send(Self.json(["type": "conversation_initiation_client_data"]))
            while true {
                let event = try Self.event(await connection.receive())
                if event["type"] as? String == "conversation_initiation_metadata" { break }
                try await pong(event, connection: connection)
                if event["type"] as? String == "client_error" { throw ICRIPError.message("ElevenLabs could not start the text conversation. Check agent access and usage limits.") }
            }
            try Task.checkCancellation()
            guard revision == token else { connection.close(); throw CancellationError() }
            ready = true
            turns = 0
            reader = Task { [weak self] in
                do {
                    while !Task.isCancelled {
                        let event = try Self.event(await connection.receive())
                        guard let self, self.revision == token else { return }
                        try await self.pong(event, connection: connection)
                        self.consume(event)
                    }
                } catch {
                    guard let self, self.revision == token else { return }
                    self.fail(Self.connectionError(error))
                }
            }
        }
        connecting = task
        do {
            try await task.value
            if revision == token { connecting = nil }
        } catch {
            if revision == token { disconnect() }
            throw Self.connectionError(error)
        }
    }

    private func consume(_ event: [String: Any]) {
        guard pending != nil else { return }
        switch event["type"] as? String {
        case "agent_chat_response_part":
            guard let part = event["text_response_part"] as? [String: Any] else { return }
            let id = part["response_id"] as? String
            if part["type"] as? String == "start" { responseID = id; buffer = "" }
            if part["type"] as? String == "delta", responseID == nil || responseID == id {
                responseID = id; buffer += part["text"] as? String ?? ""
                if !buffer.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { onPartial?(buffer) }
            }
        case "agent_response":
            guard let payload = event["agent_response_event"] as? [String: Any],
                  let text = payload["agent_response"] as? String,
                  !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
                fail(ICRIPError.message("ElevenLabs returned an empty answer.")); return
            }
            // A committed response must belong to the stream currently displayed.
            if let id = payload["response_id"] as? String, let responseID, id != responseID { return }
            deadline?.cancel(); deadline = nil
            let continuation = pending; pending = nil
            continuation?.resume(returning: text)
        case "client_error", "guardrail_triggered":
            fail(ICRIPError.message("ElevenLabs could not answer. Check model access, API key permissions, and usage limits."))
        default: break
        }
    }

    private func pong(_ event: [String: Any], connection: any ConversationSocket) async throws {
        if event["type"] as? String == "ping", let payload = event["ping_event"] as? [String: Any], let id = payload["event_id"] {
            try await connection.send(Self.json(["type": "pong", "event_id": id]))
        }
    }

    private func scheduleIdle() {
        idle?.cancel()
        guard ready, activeRequest == nil else { return }
        // Bound accumulated provider history so a long meeting does not grow slower.
        if turns >= 8 { disconnect(); return }
        idle = Task { [weak self] in
            do { try await Task.sleep(nanoseconds: 45_000_000_000) } catch { return }
            if self?.activeRequest == nil { self?.disconnect() }
        }
    }

    private func fail(_ error: Error) {
        let continuation = pending; pending = nil
        disconnect()
        continuation?.resume(throwing: error)
    }

    private func disconnect() {
        revision = UUID(); ready = false
        sentProfile = nil
        connecting?.cancel(); connecting = nil
        reader?.cancel(); reader = nil
        deadline?.cancel(); deadline = nil
        idle?.cancel(); idle = nil
        socket?.close(); socket = nil
    }

    private enum APIError: Error { case status(Int) }
    private func request(_ path: String, key: String, body: [String: Any]? = nil) async throws -> [String: Any] {
        var request = URLRequest(url: URL(string: "https://api.elevenlabs.io" + path)!)
        request.setValue(key, forHTTPHeaderField: "xi-api-key")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        if let body { request.httpMethod = "POST"; request.httpBody = Data(Self.json(body).utf8) }
        let (data, response) = try await api(request)
        guard (200..<300).contains(response.statusCode) else { throw APIError.status(response.statusCode) }
        return try Self.event(String(decoding: data, as: UTF8.self))
    }

    static func agentConfiguration(model: String, effort: String, systemPrompt: String = Prompt.conversationSystem, maxTokens: Int = 700) -> [String: Any] {
        ["name": "ICRIP Conversation · " + model + " / " + effort,
         "conversation_config": [
            "agent": ["first_message": "", "prompt": ["prompt": systemPrompt,
                "llm": model, "reasoning_effort": effort, "max_tokens": maxTokens, "temperature": 0.2,
                "backup_llm_config": ["preference": "disabled"]]],
            "conversation": ["text_only": true, "max_duration_seconds": 1800,
                             "client_events": ["agent_response", "agent_chat_response_part"]],
            "turn": ["turn_timeout": 120]],
         "platform_settings": ["auth": ["enable_auth": true],
            "privacy": ["record_voice": false, "retention_days": 1, "delete_audio": true, "delete_transcript_and_pii": true]]]
    }

    private static func json(_ value: [String: Any]) -> String {
        String(decoding: try! JSONSerialization.data(withJSONObject: value, options: [.sortedKeys]), as: UTF8.self)
    }
    private static func event(_ text: String) throws -> [String: Any] {
        guard let object = try JSONSerialization.jsonObject(with: Data(text.utf8)) as? [String: Any] else {
            throw ICRIPError.message("Invalid ElevenLabs event.")
        }
        return object
    }
    private static func connectionError(_ error: Error) -> Error {
        if error is CancellationError || error is ICRIPError { return error }
        if case APIError.status(let code) = error {
            return ICRIPError.message("ElevenLabs HTTP \(code). Check the API key, Agents permissions, model access, and credit balance in your ElevenLabs account.")
        }
        // URLSession errors can contain a signed URL. Never surface it or the key.
        return ICRIPError.message("ElevenLabs connection failed. Check your network and try Suggest again.")
    }
}
