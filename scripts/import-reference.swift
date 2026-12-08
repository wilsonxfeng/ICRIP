import Foundation

// Import one local reference without replacing unrelated templates or sources.
// Usage: swift scripts/import-reference.swift <file> <template> [preferences-domain]
let arguments = CommandLine.arguments
if arguments.count < 3 { fatalError("Provide a source file and template name.") }
let file = URL(fileURLWithPath: arguments[1])
let text = try String(contentsOf: file, encoding: .utf8)
guard !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty, text.count <= 5_000_000 else {
    fatalError("Source must contain readable text and be at most 5,000,000 characters.")
}
let defaults = UserDefaults(suiteName: arguments.count > 3 ? arguments[3] : "co.icrip.desktop")!
var settings = defaults.data(forKey: "referenceSettings").flatMap {
    (try? JSONSerialization.jsonObject(with: $0)) as? [String: [String: Any]]
} ?? [:]
var profile = settings[arguments[2]] ?? ["sourceOnly": true, "includePersonalContext": false]
var documents = profile["documents"] as? [[String: Any]] ?? []
if let index = documents.firstIndex(where: { $0["title"] as? String == file.lastPathComponent }) {
    documents[index]["text"] = text
} else {
    documents.append(["id": UUID().uuidString, "title": file.lastPathComponent, "text": text])
}
profile["documents"] = documents
settings[arguments[2]] = profile
let bytes = try JSONSerialization.data(withJSONObject: settings, options: [.sortedKeys])
defaults.set(bytes, forKey: "referenceSettings")
defaults.synchronize()
print("Imported \(text.count) characters into \(arguments[2]); preserved other sources and settings.")
