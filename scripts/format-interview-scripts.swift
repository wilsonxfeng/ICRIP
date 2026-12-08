import Foundation
import ICRIPCore
@main struct FormatScripts {
 static func main() throws {
  let base = URL(fileURLWithPath: FileManager.default.currentDirectoryPath).appendingPathComponent("docs/interview-stress")
  var rows = try String(contentsOf: base.appendingPathComponent("answers.jsonl"), encoding: .utf8).split(separator: "\n").map { try JSONSerialization.jsonObject(with: Data($0.utf8)) as! [String: Any] }
  for i in rows.indices {
   let raw = rows[i]["answer"] as! String
   rows[i]["provider_answer"] = raw
   rows[i]["answer"] = SpokenScriptLayout.format(raw, delivery: (rows[i]["delivery"] as? String).flatMap(SpokenDelivery.init(rawValue:)))
  }
  rows.sort { ($0["id"] as! String) < ($1["id"] as! String) }
  try JSONSerialization.data(withJSONObject: rows, options: [.prettyPrinted, .sortedKeys]).write(to: base.appendingPathComponent("answers.json"))
 }
}
