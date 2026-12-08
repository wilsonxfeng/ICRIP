import Foundation
import ICRIPCore
@main struct Probe {
 @MainActor static func main() async throws {
  let d=UserDefaults(suiteName: "co.icrip.desktop")!
  var rows=[[String:Any]]()
  let path=d.string(forKey:"environmentFile") ?? EnvironmentFile.discover()
  for provider in ["ElevenLabs","Codex"] {
   for style in SpokenDelivery.allCases {
    let c=ElevenLabsClient();c.responseTimeout=45
    let system=Prompt.resolvedSystem(mode:.digitalExtremes,delivery:style)
    c.systemPrompt=system
    let question="Tell me about the RZ Artistry project and your role."
    let prompt=provider=="ElevenLabs" ? Prompt.fastConversation(context:"",resume:"",question:question,transcript:"",previousAnswer:"",codingContext:"",mode:.digitalExtremes,delivery:style) : Prompt.make(mode:.digitalExtremes,language:"",context:"",question:question,transcript:"",delivery:style)
    do {
    let answer: String
    if provider=="ElevenLabs" {answer=try await c.answer(executable:path,prompt:prompt,image:nil,model:"gpt-5.6-sol",effort:"low")} else {answer=try await CodexClient(serviceTier:"fast").answer(executable:CodexClient.discover(),prompt:prompt,image:nil,model:"gpt-5.6-sol",effort:"low")}
    c.cancel()
    rows.append(["provider":provider,"delivery":style.rawValue,"answer":answer]); print(provider,style.rawValue,answer);fflush(stdout)
    try JSONSerialization.data(withJSONObject:rows,options:.prettyPrinted).write(to:URL(fileURLWithPath:"docs/interview-stress/delivery-probe.json"))
    } catch { rows.append(["provider":provider,"delivery":style.rawValue,"error":error.localizedDescription]); print(provider,style.rawValue,"ERROR",error.localizedDescription);fflush(stdout) }
   }
  }
 }
}
