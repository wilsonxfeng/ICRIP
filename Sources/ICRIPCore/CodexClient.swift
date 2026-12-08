import Foundation

public enum ICRIPError: LocalizedError {
    case message(String)
    public var errorDescription: String? {
        switch self { case .message(let value): return value }
    }
}

/// All credentials stay with the official CLI. No shell interpolation or token reads.
@MainActor public protocol AnswerGenerating {
    func answer(executable: String, prompt: String, image: Data?, model: String, effort: String) async throws -> String
    func cancel()
}

@MainActor public final class CodexClient: AnswerGenerating {
    private var process: Process?
    public var serviceTier: String?
    public init(serviceTier: String? = nil) { self.serviceTier = serviceTier }

    public static func discover() -> String {
        let candidates = ["/opt/homebrew/bin/codex", "/usr/local/bin/codex",
                          NSHomeDirectory() + "/.npm-global/bin/codex"]
        return candidates.first { FileManager.default.isExecutableFile(atPath: $0) } ?? ""
    }

    public static func arguments(output: URL, image: URL?, model: String, effort: String = "medium", serviceTier: String? = nil) -> [String] {
        var args = ["exec", "--ignore-user-config", "--ephemeral", "--skip-git-repo-check",
                    "--sandbox", "read-only", "--color", "never",
                    "-c", "approval_policy=\"never\"", "-c", "web_search=\"disabled\"",
                    "-c", "features.shell_tool=false", "-c", "features.apps=false",
                    "-c", "features.plugins=false", "-c", "features.hooks=false",
                    "-c", "features.multi_agent=false", "-c", "features.browser_use=false",
                    "-c", "features.computer_use=false", "-c", "features.image_generation=false",
                    "-c", "features.memories=false", "-c", "features.skip_host_skill_discovery=true",
                    "-o", output.path]
        if !model.trimmingCharacters(in: .whitespaces).isEmpty { args += ["--model", model] }
        // JSON string encoding is also valid for this TOML basic-string value.
        let encodedEffort = String(decoding: try! JSONEncoder().encode(effort), as: UTF8.self)
        args += ["-c", "model_reasoning_effort=\(encodedEffort)"]
        if let serviceTier {
            let value = String(decoding: try! JSONEncoder().encode(serviceTier), as: UTF8.self)
            args += ["-c", "service_tier=\(value)"]
            if serviceTier == "fast" { args += ["-c", "features.fast_mode=true"] }
        }
        if let image { args += ["--image", image.path] }
        return args + ["-"]
    }

    public func answer(executable: String, prompt: String, image: Data?, model: String, effort: String = "medium") async throws -> String {
        let folder = try temporaryDirectory()
        defer { try? FileManager.default.removeItem(at: folder) }
        let output = folder.appendingPathComponent("answer.md")
        let imageURL = image == nil ? nil : folder.appendingPathComponent("screen.png")
        if let image, let imageURL { try image.write(to: imageURL, options: .atomic) }
        let result = try await run(executable: executable,
                                  arguments: Self.arguments(output: output, image: imageURL, model: model, effort: effort, serviceTier: serviceTier),
                                  input: prompt, directory: folder, timeout: 180)
        guard result.code == 0 else { throw ICRIPError.message("Codex failed: \(result.log.suffix(1800))") }
        guard let answer = try? String(contentsOf: output, encoding: .utf8), !answer.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            throw ICRIPError.message("Codex returned no answer. Check your sign-in, model access, and usage limits.")
        }
        return answer
    }

    public func auth(executable: String, login: Bool) async throws -> String {
        let folder = try temporaryDirectory()
        defer { try? FileManager.default.removeItem(at: folder) }
        let result = try await run(executable: executable, arguments: login ? ["login"] : ["login", "status"],
                                  input: "", directory: folder, timeout: login ? 300 : 15)
        guard result.code == 0 else { throw ICRIPError.message(result.log.isEmpty ? "Run codex login to connect." : result.log) }
        // Login status contains the auth method, never read the credential store.
        return login ? "Sign-in complete. Refresh status to verify." : result.log.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    public func cancel() { if let process, process.isRunning { process.terminate() } }

    private func temporaryDirectory() throws -> URL {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("icrip-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true,
                                               attributes: [.posixPermissions: 0o700])
        return url
    }

    private func run(executable: String, arguments: [String], input: String, directory: URL, timeout: TimeInterval) async throws -> (code: Int32, log: String) {
        guard process == nil else { throw ICRIPError.message("A Codex request is already running.") }
        guard FileManager.default.isExecutableFile(atPath: executable) else {
            throw ICRIPError.message("Codex CLI not found. Set its absolute path in Settings.")
        }
        let inputURL = directory.appendingPathComponent("input.txt")
        let logURL = directory.appendingPathComponent("process.log")
        try Data(input.utf8).write(to: inputURL)
        FileManager.default.createFile(atPath: logURL.path, contents: nil)
        let stdin = try FileHandle(forReadingFrom: inputURL)
        let log = try FileHandle(forWritingTo: logURL)
        defer { try? stdin.close(); try? log.close() }
        let child = Process()
        child.executableURL = URL(fileURLWithPath: executable)
        child.arguments = arguments
        child.currentDirectoryURL = directory
        // Finder doesn't inherit the shell's PATH. Preserve credential/config home and proxies.
        var environment = ProcessInfo.processInfo.environment
        environment["PATH"] = "/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin:" + (environment["PATH"] ?? "")
        child.environment = environment
        child.standardInput = stdin
        child.standardOutput = log
        child.standardError = log
        try child.run()
        process = child
        defer { process = nil }
        let deadline = Date().addingTimeInterval(timeout)
        do {
            while child.isRunning {
                try Task.checkCancellation()
                guard Date() < deadline else { throw ICRIPError.message("Codex timed out. Try again or select a faster model.") }
                try await Task.sleep(nanoseconds: 100_000_000)
            }
            try Task.checkCancellation()
        } catch {
            if child.isRunning { child.terminate() }
            // Allow the child to release temporary files before cleanup.
            for _ in 0..<20 where child.isRunning { try? await Task.sleep(nanoseconds: 50_000_000) }
            if child.isRunning { kill(child.processIdentifier, SIGKILL) }
            throw error
        }
        let text = (try? String(contentsOf: logURL, encoding: .utf8)) ?? ""
        return (child.terminationStatus, text)
    }
}
