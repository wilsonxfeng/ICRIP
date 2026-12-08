import SwiftUI
import AppKit
import UniformTypeIdentifiers
import ICRIPCore

struct ReferenceSettingsView: View {
    @ObservedObject var app: AppModel
    @State private var selectedID: UUID?
    @State private var importBusy = false
    @State private var importError: String?

    private var selectedDocument: ReferenceDocument? {
        app.references.documents.first { $0.id == selectedID } ?? app.references.documents.first
    }
    var body: some View {
        Form {
            Section("Sources for this template") {
                Picker("Template", selection: $app.mode) {
                    ForEach(AnswerMode.allCases, id: \.self) { Text($0.rawValue).tag($0) }
                }
                Text("Add role descriptions, project notes, technical documentation, or other interview reference material. Each template keeps its own sources and settings.").font(.caption).foregroundStyle(.secondary)
                Toggle("Use only these sources", isOn: Binding(get: { app.references.sourceOnly }, set: { app.references.sourceOnly = $0 }))
                Text(app.references.sourceOnly ? "Answers must cite supplied evidence. If the evidence is missing or conflicting, the answer should say so." : "Sources take priority. Any added general knowledge must be labeled separately.").font(.caption).foregroundStyle(.secondary)
                Toggle("Include personal context and résumé", isOn: Binding(get: { app.references.includePersonalContext }, set: { app.references.includePersonalContext = $0 }))
            }
            Section("Reference material") {
                HStack {
                    Button("Add source") {
                        let title = "Source \(app.references.documents.count + 1)"
                        app.addReference(title: title, text: "")
                        selectedID = app.references.documents.last?.id
                    }
                    Button(importBusy ? "Importing…" : "Import PDF or text…") { importFile() }.disabled(importBusy)
                    Spacer()
                    if let document = selectedDocument {
                        Button("Remove") {
                            app.removeReference(id: document.id)
                            selectedID = app.references.documents.first?.id
                        }
                    }
                }
                if !app.references.documents.isEmpty {
                    Picker("Source", selection: Binding(get: { selectedDocument?.id ?? UUID() }, set: { selectedID = $0 })) {
                        ForEach(Array(app.references.documents.enumerated()), id: \.element.id) { index, document in
                            Text("S\(index + 1) · \(document.title)").tag(document.id)
                        }
                    }
                }
                if let document = selectedDocument {
                    TextField("Title / citation label", text: Binding(get: {
                        app.references.documents.first { $0.id == document.id }?.title ?? ""
                    }, set: { app.updateReference(id: document.id, title: $0) }))
                    if document.text.count > ReferenceIndex.fullTextThreshold {
                        Text("Long source · searched locally for each question. Reimport the file to replace it.").font(.caption).foregroundStyle(.secondary)
                        Text(String(document.text.prefix(800)) + "…").font(.system(size: 11)).lineLimit(6).textSelection(.enabled)
                    } else {
                    TextEditor(text: Binding(get: {
                        app.references.documents.first { $0.id == document.id }?.text ?? ""
                    }, set: { app.updateReference(id: document.id, text: $0) }))
                        .font(.system(size: 12)).frame(height: 150)
                        .accessibilityLabel("Source text")
                        .overlay(RoundedRectangle(cornerRadius: 6).stroke(.quaternary))
                    }
                } else {
                    Text("No sources yet. Choose Add source or import a PDF, .txt, or .md file. Start with your own role description, project notes, or résumé excerpt. Use titles and section headings to make citations easier to check.").font(.caption).foregroundStyle(.secondary)
                }
                Text("\(app.references.characterCount.formatted()) / 5,000,000 characters · \(app.references.documents.count) sources · saved automatically").font(.caption2).foregroundStyle(.secondary)
                if let message = app.references.validationMessage {
                    Text(message).font(.caption).foregroundStyle(.orange)
                }
                if let importError { Text(importError).font(.caption).foregroundStyle(.orange).textSelection(.enabled) }
                Text("PDF text is extracted on this Mac. Scanned pages need an OCR transcript. Long sources stay on this Mac; matching passages and their line numbers are sent with the question. The whole source remains searchable. Check citations against the original; source-only instructions cannot guarantee a model never makes a mistake.").font(.caption).foregroundStyle(.secondary)
            }
        }.formStyle(.grouped)
        .onChange(of: app.mode) { _, _ in selectedID = nil; importError = nil }
    }

    private func importFile() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.pdf, .plainText, UTType(filenameExtension: "md") ?? .plainText]
        panel.allowsMultipleSelection = false
        panel.canChooseDirectories = false
        guard panel.runModal() == .OK, let url = panel.url else { return }
        importBusy = true; importError = nil
        let template = app.mode
        Task { @MainActor in
            defer { importBusy = false }
            do {
                let text = try await Task.detached { try ReferenceImport.read(url) }.value
                guard app.mode == template else {
                    importError = "The template changed during import. Select the intended template and import again."
                    return
                }
                guard app.references.characterCount + url.lastPathComponent.count + text.count <= ReferenceContext.characterLimit else {
                    importError = "These sources would exceed 5,000,000 characters. Remove material or import a shorter excerpt."
                    return
                }
                app.addReference(title: url.lastPathComponent, text: text)
                selectedID = app.references.documents.last?.id
            } catch { importError = error.localizedDescription }
        }
    }
}
