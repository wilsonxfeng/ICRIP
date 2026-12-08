import Foundation

/// Reads only the requested value. No shell evaluation, expansion, logging, or bundling.
public enum EnvironmentFile {
    public static func value(_ name: String, in contents: String) -> String? {
        for line in contents.components(separatedBy: .newlines) {
            var line = line.trimmingCharacters(in: .whitespaces)
            if line.hasPrefix("export ") { line = String(line.dropFirst(7)) }
            guard !line.hasPrefix("#"), let split = line.firstIndex(of: "="),
                  line[..<split].trimmingCharacters(in: .whitespaces) == name else { continue }
            var value = String(line[line.index(after: split)...]).trimmingCharacters(in: .whitespaces)
            if let quote = value.first, quote == "\"" || quote == "'",
               value.count >= 2, value.last == quote {
                value = String(value.dropFirst().dropLast())
            } else if let comment = value.range(of: " #") {
                value = String(value[..<comment.lowerBound]).trimmingCharacters(in: .whitespaces)
            }
            return value.isEmpty ? nil : value
        }
        return nil
    }

    public static func key(path: String) throws -> String {
        let expanded = (path as NSString).expandingTildeInPath
        guard let contents = try? String(contentsOfFile: expanded, encoding: .utf8),
              let key = value("ELEVENLABS_API_KEY", in: contents) else {
            throw ICRIPError.message("Set ELEVENLABS_API_KEY in the environment file selected in Settings → Connection.")
        }
        return key
    }

    public static func discover() -> String {
        if let path = Bundle.main.object(forInfoDictionaryKey: "ICRIPEnvironmentFile") as? String { return path }
        return FileManager.default.currentDirectoryPath + "/.env.local"
    }
}
