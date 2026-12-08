import SwiftUI
import AppKit
import AVFoundation
import Speech
import ICRIPCore

private let accent = Color(red: 0.58, green: 0.70, blue: 0.64)
private let surface = Color(red: 0.105, green: 0.115, blue: 0.12)

struct OverlayView: View {
    @ObservedObject var app: AppModel
    @State private var tab = "Answer"
    @State private var codingExpanded = true
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 10) {
                Image(systemName: "square.stack.3d.up").foregroundStyle(accent)
                Text("ICRIP").font(.system(size: 13, weight: .semibold, design: .rounded)).tracking(2)
                Text("/ ASSISTANT").font(.system(size: 9, weight: .medium)).tracking(1.5).foregroundStyle(.secondary)
                Spacer()
                Circle().fill(app.listening || app.directAskActive ? accent : Color.gray.opacity(0.4)).frame(width: 5, height: 5)
                Text(app.directAskActive ? "DIRECT ASK" : (app.listening ? "LISTENING" : "AUDIO OFF")).font(.system(size: 9, weight: .medium)).foregroundStyle(.secondary)
                Button { app.showSettings?() } label: { Image(systemName: "slider.horizontal.3") }.help("Settings · ⌘⇧,")
                Button { app.toggleOverlay?() } label: { Image(systemName: "minus") }.help("Hide · ⌘⇧'")
            }.buttonStyle(.plain).padding(18)
            Divider().opacity(0.35)
            HStack(spacing: 8) {
                Picker("Mode", selection: $app.mode) { ForEach(AnswerMode.allCases, id: \.self) { Text($0.displayName).tag($0) } }
                    .labelsHidden().frame(width: 190)
                Spacer()
                Button { app.solve(capture: true) } label: { Label("Capture", systemImage: "viewfinder") }
                    .disabled(app.busy).help("Capture and solve · ⌘⇧;")
                Button { app.toggleAudio() } label: { Image(systemName: app.listening || app.audioStarting ? "stop.circle" : "waveform") }
                    .disabled(app.directAskActive && app.source == .microphone)
                    .help("Start / stop audio · ⌘⇧L")
            }.controlSize(.small).padding(.horizontal, 18).padding(.vertical, 12)

            DirectAskView(app: app).padding(.horizontal, 18).padding(.bottom, 12)

            if app.mode == .digitalExtremes, let error = app.error {
                Text(error).font(.caption).foregroundStyle(Color(red: 0.8, green: 0.64, blue: 0.50))
                    .textSelection(.enabled).padding(.horizontal, 18).padding(.bottom, 8)
            }

            if app.mode.isSpoken || app.mode == .coding || app.mode == .systemDesign || app.listening || app.audioStarting || !app.conversationTips.isEmpty {
                ConversationTipsView(app: app)
                    .padding(.horizontal, 18).padding(.bottom, 12)
            }

            if app.mode != .digitalExtremes {
            HStack(spacing: 8) {
                Image(systemName: codingExpanded ? "chevron.down" : "chevron.right").foregroundStyle(accent)
                Text("SCREEN ANSWER").font(.system(size: 9, weight: .semibold)).tracking(1)
                Text(app.answer.isEmpty ? "No answer yet" : "Answer ready").font(.caption).foregroundStyle(.secondary)
                Spacer()
                if app.busy { ProgressView().controlSize(.mini); Button("Cancel") { app.cancelCoding() }.buttonStyle(.plain).font(.caption) }
                Button(codingExpanded ? "Hide" : "Show") { withAnimation(.easeInOut(duration: 0.18)) { codingExpanded.toggle() } }
                    .buttonStyle(.plain).font(.caption)
            }.padding(.horizontal, 18).padding(.vertical, 9)

            if codingExpanded {
                HStack(spacing: 16) {
                    ForEach(["Answer", "Transcript"], id: \.self) { item in
                        Button { tab = item } label: {
                            VStack(spacing: 6) {
                                Text(item).font(.system(size: 11, weight: tab == item ? .semibold : .regular))
                                Rectangle().fill(tab == item ? accent : .clear).frame(height: 2)
                            }.fixedSize(horizontal: true, vertical: false)
                        }.buttonStyle(.plain).foregroundStyle(tab == item ? Color.primary : Color.secondary)
                    }
                    Spacer()
                    if !app.answer.isEmpty && tab == "Answer" {
                        Button { NSPasteboard.general.clearContents(); NSPasteboard.general.setString(app.answer, forType: .string) } label: { Image(systemName: "doc.on.doc") }.buttonStyle(.plain).help("Copy answer")
                    }
                }.padding(.horizontal, 18)
                Divider().opacity(0.25)

                if let error = app.error {
                    HStack(alignment: .top) {
                        Image(systemName: "exclamationmark.circle")
                        Text(error).font(.system(size: 11)).textSelection(.enabled)
                        Spacer(minLength: 0)
                        Button { app.error = nil } label: { Image(systemName: "xmark") }.buttonStyle(.plain)
                    }.foregroundStyle(Color(red: 0.8, green: 0.64, blue: 0.50)).padding(10).background(.white.opacity(0.025))
                }

                KeyboardScrollView(scrolling: app.scrolling) {
                    VStack(alignment: .leading, spacing: 0) {
                        if tab == "Transcript" {
                            VStack(alignment: .leading, spacing: 12) {
                                Text("LIVE TRANSCRIPT").font(.system(size: 9, weight: .medium)).tracking(1.5).foregroundStyle(accent)
                                Text(app.transcript.isEmpty ? "Start meeting audio or microphone input. Transcription appears here as you speak." : app.transcript)
                                    .font(.system(size: app.fontSize)).foregroundStyle(.secondary).textSelection(.enabled)
                            }.frame(maxWidth: .infinity, alignment: .leading).padding(14)
                        } else if app.answer.isEmpty {
                            Text("Answers appear here after you capture a question. Choose a template above or edit its prompt in Settings.")
                                .font(.system(size: 12)).foregroundStyle(.secondary).padding(14)
                        } else {
                            MarkdownAnswer(text: app.answer, size: app.fontSize).padding(14)
                        }
                    }.frame(maxWidth: .infinity, alignment: .leading)
                }.frame(height: app.mode == .coding || app.mode == .systemDesign ? 150 : 280)
            }
            }

            Divider().opacity(0.25)
            HStack(alignment: .center, spacing: 12) {
                TextField("Ask a follow-up…", text: $app.question, axis: .vertical)
                    .textFieldStyle(.plain).lineLimit(1...3).font(.system(size: 12))
                    .onSubmit { app.solve() }
                Button { app.solve() } label: { Image(systemName: "arrow.up.circle.fill").font(.system(size: 23)).foregroundStyle(accent) }
                    .buttonStyle(.plain).disabled(app.busy)
            }.padding(16)
            HStack {
                Text(app.status).lineLimit(1)
                Spacer()
                Text(app.clickThrough ? "CLICK-THROUGH · ⌘⇧\\" : "⌘⌥↑↓ SCROLL").tracking(0.5)
            }.font(.system(size: 9)).foregroundStyle(.secondary).padding(.horizontal, 18).padding(.bottom, 12)
        }
        .foregroundStyle(Color(white: app.brightness))
        .background(surface)
        .clipShape(RoundedRectangle(cornerRadius: 14))
        .overlay(RoundedRectangle(cornerRadius: 14).stroke(.white.opacity(0.07), lineWidth: 1))
        .preferredColorScheme(.dark)
    }

    private func shortcut(_ name: String, _ keys: String) -> some View {
        HStack { Text(name).foregroundStyle(.secondary); Spacer(); Text(keys).font(.system(size: 11, design: .monospaced)) }.font(.system(size: 12))
    }
}

struct ConversationTipsView: View {
    @ObservedObject var app: AppModel
    @State private var contentHeight: CGFloat = 46
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 10) {
                Image(systemName: "text.bubble").foregroundStyle(accent)
                Text("CONVERSATION").font(.system(size: 9, weight: .semibold)).tracking(1)
                Spacer()
                if app.conversationBusy || (app.mode == .digitalExtremes && app.busy) {
                    ProgressView().controlSize(.mini)
                    Button("Cancel") { app.cancelConversation(); app.cancelCoding() }
                }
            }.buttonStyle(.plain).font(.caption)
            HStack(spacing: 8) {
                Text("Delivery").font(.caption).foregroundStyle(.secondary)
                Picker("Answer delivery", selection: $app.spokenDelivery) {
                    ForEach(SpokenDelivery.allCases, id: \.self) { Text($0.rawValue).tag($0) }
                }.labelsHidden().pickerStyle(.segmented).controlSize(.small)
                    .help(app.spokenDelivery.help)
            }
            KeyboardScrollView(scrolling: app.scrolling, conversation: true, onHeight: { height in
                contentHeight = height
                app.contentChanged?()
            }) {
                VStack(alignment: .leading, spacing: 8) {
                    if let error = app.conversationError {
                        Text(error).font(.caption).foregroundStyle(Color(red: 0.8, green: 0.64, blue: 0.50)).textSelection(.enabled)
                    }
                    if app.conversationTips.isEmpty {
                        Text(app.conversationBusy ? "Preparing the current answer…" : (app.mode == .digitalExtremes ? "Data & AI governance interview · no coding. Start Meeting audio to receive automatic answers, or dictate a question in Direct Ask above." : "Start audio to receive automatic answers. For a spoken one-off question, use Direct Ask above. Answers follow your selected template."))
                            .font(.system(size: 12)).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                    } else {
                        MarkdownAnswer(text: app.conversationTips, size: app.fontSize, spoken: true)
                    }
                }.frame(maxWidth: .infinity, alignment: .leading)
            // Conversation is the primary surface; let the panel grow to keep the answer visible.
            }.frame(height: min(500, max(220, contentHeight + 8)))
            HStack {
                Text(app.conversationStatus).lineLimit(1)
                Spacer()
                Text("⌘⌥⇧↑↓").help("Scroll conversation tips")
            }.font(.system(size: 9)).foregroundStyle(.secondary)
            VStack(alignment: .leading, spacing: 5) {
                Text("CURRENT QUESTION").font(.system(size: 9, weight: .semibold)).tracking(1).foregroundStyle(accent)
                ScrollView {
                    Text(app.conversationQuestion.isEmpty ? "The current question will appear here." : app.conversationQuestion)
                        .font(.system(size: 12)).foregroundStyle(app.conversationQuestion.isEmpty ? .secondary : .primary)
                        .fixedSize(horizontal: false, vertical: true).textSelection(.enabled)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }.frame(height: min(85, max(18, CGFloat((app.conversationQuestion.count / 65) + 1) * 17)))
            }.frame(maxWidth: .infinity, alignment: .leading).padding(.top, 4)
        }.padding(12).background(.white.opacity(0.025), in: RoundedRectangle(cornerRadius: 9))
    }
}

struct DirectAskView: View {
    @ObservedObject var app: AppModel
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                Button { app.toggleDirectAsk() } label: {
                    Label(app.directAskActive ? "Turn off Direct Ask" : "Direct Ask", systemImage: app.directAskActive ? "mic.fill" : "mic")
                        .font(.system(size: 11, weight: .semibold))
                }.buttonStyle(.plain).foregroundStyle(accent)
                    .help("Toggle microphone priority · ⌘⇧D")
                Spacer()
                if app.directAskStarting { ProgressView().controlSize(.mini) }
                Text("⌘⇧D").font(.system(size: 9)).foregroundStyle(.secondary)
            }
            ScrollView {
                Text(app.directQuestion.isEmpty ? (app.directAskActive ? "Your dictated question will appear here…" : "Click Direct Ask to start microphone dictation.") : app.directQuestion)
                    .font(.system(size: 12)).foregroundStyle(app.directQuestion.isEmpty ? .secondary : .primary)
                    .fixedSize(horizontal: false, vertical: true).textSelection(.enabled)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }.frame(minHeight: 42, maxHeight: 90)
            HStack(alignment: .top) {
                Text(app.directAskStatus).font(.system(size: 9)).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 6)
                Button("Answer") { app.submitDirectAsk() }.font(.caption)
                    .disabled(!app.directAskActive || app.directAskStarting || app.conversationBusy || app.directQuestion.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }
            if let error = app.directAskError {
                Text(error).font(.caption).foregroundStyle(Color(red: 0.8, green: 0.64, blue: 0.50)).textSelection(.enabled)
            }
            if app.directAskActive {
                Text("Dictation uses your microphone while your meeting app continues receiving it. Review the transcript, then choose Answer.")
                    .font(.system(size: 9)).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            }
        }.padding(12).background(accent.opacity(app.directAskActive ? 0.10 : 0.035), in: RoundedRectangle(cornerRadius: 9))
            .overlay(RoundedRectangle(cornerRadius: 9).stroke(accent.opacity(app.directAskActive ? 0.35 : 0.12)))
    }
}

struct MarkdownAnswer: View {
    let text: String
    let size: Double
    var spoken = false
    var body: some View {
        let blocks = text.components(separatedBy: "```")
        VStack(alignment: .leading, spacing: spoken ? 6 : 14) {
            ForEach(Array(blocks.enumerated()), id: \.offset) { index, block in
                if index % 2 == 1 {
                    let lines = block.components(separatedBy: "\n")
                    VStack(alignment: .leading, spacing: 10) {
                        Text(lines.first ?? "code").font(.system(size: 9, weight: .medium)).foregroundStyle(accent)
                        Text(lines.dropFirst().joined(separator: "\n").trimmingCharacters(in: .newlines))
                            .font(.system(size: size - 1, design: .monospaced)).textSelection(.enabled)
                            .fixedSize(horizontal: false, vertical: true).frame(maxWidth: .infinity, alignment: .leading)
                    }.padding(14).frame(maxWidth: .infinity, alignment: .leading).background(.black.opacity(0.16), in: RoundedRectangle(cornerRadius: 8))
                } else {
                    ForEach(Array(block.components(separatedBy: "\n").enumerated()), id: \.offset) { _, line in
                        let trimmed = line.trimmingCharacters(in: .whitespaces)
                        let indent = line.prefix(while: { $0 == " " || $0 == "\t" }).reduce(0) { $0 + ($1 == "\t" ? 4 : 1) }
                        if line.hasPrefix("#") {
                            Text(line.drop(while: { $0 == "#" || $0 == " " })).font(.system(size: size + 1, weight: .semibold)).padding(.top, 5)
                        } else if trimmed.hasPrefix("- ") || trimmed.hasPrefix("* ") {
                            HStack(alignment: .top, spacing: 8) {
                                Text("•").accessibilityHidden(true)
                                Text((try? AttributedString(markdown: String(trimmed.dropFirst(2)),
                                    options: .init(interpretedSyntax: .inlineOnlyPreservingWhitespace))) ?? AttributedString(String(trimmed.dropFirst(2))))
                                    .lineSpacing(4).textSelection(.enabled)
                            }.font(.system(size: size)).padding(.leading, CGFloat(min(3, (indent + 1) / 2)) * 14)
                        } else if !line.isEmpty {
                            Text((try? AttributedString(markdown: line,
                                options: .init(interpretedSyntax: .inlineOnlyPreservingWhitespace))) ?? AttributedString(line))
                                .font(.system(size: size)).lineSpacing(4).textSelection(.enabled)
                        } else if spoken {
                            Color.clear.frame(height: 4).accessibilityHidden(true)
                        }
                    }
                }
            }
        }.frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct SettingsView: View {
    @ObservedObject var app: AppModel
    @State private var checkingPermissions = false
    @State private var permissionStatus = ""
    var body: some View {
        TabView {
            Form {
                Section("Answer template") {
                    Picker("Template", selection: $app.mode) {
                        ForEach(AnswerMode.allCases, id: \.self) { Text($0.displayName).tag($0) }
                    }
                    Text("Choose a template for screen captures and typed questions. Coding and System design use Technical interview for automatic audio answers.").font(.caption).foregroundStyle(.secondary)
                    Picker("Spoken delivery", selection: $app.spokenDelivery) {
                        ForEach(SpokenDelivery.allCases, id: \.self) { Text($0.rawValue).tag($0) }
                    }
                    Text(app.spokenDelivery.help).font(.caption).foregroundStyle(.secondary)
                    Text("Project, experience and broad approach answers follow STAR: Situation, Task, Action, Result. Hybrid keeps each part brief, with 2–3 short Action bullets; Full script writes every word; Cues give minimal keyword reminders. Technical definitions stay direct.").font(.caption).foregroundStyle(.secondary)
                }
                Section("System prompt") {
                    TextEditor(text: Binding(get: { app.systemPrompt }, set: { app.systemPrompt = $0 }))
                        .font(.system(size: 12)).frame(height: 225)
                        .accessibilityLabel("System prompt")
                        .overlay(RoundedRectangle(cornerRadius: 6).stroke(.quaternary))
                    HStack {
                        Text("Saves automatically for this template.").font(.caption).foregroundStyle(.secondary)
                        Spacer()
                        Button("Restore template prompt") { app.resetSystemPrompt() }
                    }
                    Text("Add a course, topic, answer format, or speaking style here. Blank prompts use the template default. Screen and transcript content are always treated as question data, and tools stay disabled.").font(.caption).foregroundStyle(.secondary)
                }
                if app.mode == .digitalExtremes {
                    Section("Purolator application context") {
                        Text("Uses the supplied Data & AI Governance resume variant. Social Dojo leads for governance and AI inventories; RZ Artistry supports glossary and reconciliation questions; ReMotion and Hypixel support SQL and data flows. Answers stay spoken, with no code. This mode uses the curated profile below when personal context is enabled; saved About you text remains available to other modes.")
                            .font(.caption).foregroundStyle(.secondary)
                        DisclosureGroup("View job and candidate facts") {
                            ScrollView {
                                Text(DigitalExtremesProfile.role + "\n\n" + DigitalExtremesProfile.candidate)
                                    .font(.system(size: 11)).textSelection(.enabled).frame(maxWidth: .infinity, alignment: .leading)
                            }.frame(height: 160)
                        }
                    }
                }
            }.formStyle(.grouped).tabItem { Label("Prompts", systemImage: "text.alignleft") }
            ReferenceSettingsView(app: app).tabItem { Label("Sources", systemImage: "books.vertical") }
            Form {
                Section("Codex connection") {
                    TextField("CLI path", text: $app.codexPath)
                    Text(app.authStatus).font(.caption).textSelection(.enabled)
                    HStack {
                        Button("Sign in with ChatGPT") { app.checkAuth(login: true) }
                        Button("Refresh status") { app.checkAuth() }
                    }.disabled(app.authBusy)
                    Text("Uses the official Codex CLI and its saved login. Screenshots, questions, and context are sent to Codex when you request an answer.").font(.caption).foregroundStyle(.secondary)
                }
                Section("Answer models") {
                    Toggle("Request Codex Fast tier", isOn: $app.fastMode)
                    Text("Keeps the same model and reasoning effort. Fast service may consume your plan allowance or credits faster; availability depends on your account. Turn off to use the default tier.").font(.caption).foregroundStyle(.secondary)
                    if !app.performanceDetails.isEmpty { Text(app.performanceDetails).font(.caption).textSelection(.enabled) }
                    TextField("Coding model", text: $app.codingModel)
                    effortPicker("Coding effort", selection: $app.codingEffort)
                    Picker("Conversation provider", selection: $app.conversationProvider) {
                        ForEach(ConversationProvider.allCases, id: \.self) { Text($0.rawValue).tag($0) }
                    }
                    TextField("Other tasks model", text: $app.conversationModel)
                    effortPicker("Other tasks effort", selection: $app.conversationEffort)
                    if app.conversationProvider == .elevenLabs {
                        TextField("Environment file", text: $app.environmentFile)
                        Button("Prepare conversation connection") { app.prepareConversation() }
                        Text("Uses your selected model and template through a private ElevenLabs text agent. Model availability depends on ElevenLabs. Reads ELEVENLABS_API_KEY from this file; the key is never bundled. Questions, experience, resume, and the coding solution are sent to ElevenLabs and the selected model provider. Audio stays on this Mac. Coding uses Codex with automatic ElevenLabs / GPT-6.1 Sol fallback on rate limits.").font(.caption).foregroundStyle(.secondary)
                    } else {
                        Text("Default: gpt-5.6-sol / low for multiple choice, system design, and spoken answers through Codex.").font(.caption).foregroundStyle(.secondary)
                    }
                    Text("Coding default: gpt-5.6-sol / medium. Capture and typed questions automatically fall back to ElevenLabs / GPT-6.1 Sol when Codex is rate-limited; the conversation provider applies to automatic audio and Direct Ask answers.").font(.caption).foregroundStyle(.secondary)
                    Text("Independent requests keep tips available while coding is generating. The status shows request latency. Codex rate limits automatically use ElevenLabs / GPT-6.1 Sol, shown in the answer status. Other model errors remain visible.").font(.caption).foregroundStyle(.secondary)
                }
                Section("Coding") {
                    TextField("Coding language", text: $app.language)
                }
                Button("Clear current session") { app.clear() }.disabled(app.anyBusy || app.listening || app.audioStarting || app.directAskActive)
            }.formStyle(.grouped).tabItem { Label("Connection", systemImage: "person.crop.circle") }
            Form {
                Section("Experience & personal context") {
                    Text("Your role, projects, achievements, target job, and preferred speaking style. Add course readings and other references in Sources.").font(.caption).foregroundStyle(.secondary)
                    TextEditor(text: $app.context).frame(height: 130).font(.system(size: 12))
                        .accessibilityLabel("Experience and personal context")
                        .overlay(RoundedRectangle(cornerRadius: 6).stroke(.quaternary))
                    Text("\(app.context.count) characters · first 24,000 included per request").font(.caption2).foregroundStyle(.secondary)
                }
                Section("Resume text") {
                    TextEditor(text: $app.resume).frame(height: 180).font(.system(size: 12))
                        .accessibilityLabel("Resume text")
                        .overlay(RoundedRectangle(cornerRadius: 6).stroke(.quaternary))
                    Text("\(app.resume.count) characters · first 48,000 included per request").font(.caption2).foregroundStyle(.secondary)
                    Text("Both fields save automatically on this Mac. Sources → Include personal context and résumé controls whether they are sent for the selected template. This is off by default for course questions. Missing experience should never be invented.").font(.caption).foregroundStyle(.secondary)
                }
            }.formStyle(.grouped).tabItem { Label("About you", systemImage: "doc.text") }
            Form {
                Section("macOS permissions") {
                    HStack {
                        Button("Check permissions") { checkPermissions() }
                            .disabled(checkingPermissions)
                        Button("Open screen access settings") { CaptureService.openPrivacySettings() }
                    }
                    if !permissionStatus.isEmpty {
                        Text(permissionStatus).font(.caption).textSelection(.enabled)
                    }
                    Text("Checks screen access, speech, and microphone authorization. Does not take a screenshot, record audio, or send data. macOS may ask for screen access.").font(.caption).foregroundStyle(.secondary)
                }
                Section("Audio input") {
                    Picker("Source", selection: $app.source) { ForEach(AudioSource.allCases, id: \.self) { Text($0.rawValue).tag($0) } }
                        .disabled(app.listening || app.audioStarting || app.directAskActive)
                    Button(app.listening || app.audioStarting ? "Stop audio" : "Start audio") { app.toggleAudio() }
                        .disabled(app.directAskActive && app.source == .microphone)
                    Text("Meeting audio is transcribed on-device, and ICRIP automatically answers after a pause in speech. New speech updates the current question and replaces an unfinished answer. Direct Ask · ⌘⇧D starts microphone dictation; review the transcript and choose Answer. Your meeting app continues receiving microphone audio.").font(.caption).foregroundStyle(.secondary)
                    Text("Start audio only when you intend to capture the conversation. macOS permission and recording indicators remain visible.").font(.caption).foregroundStyle(.secondary)
                }
            }.formStyle(.grouped).tabItem { Label("Audio", systemImage: "waveform") }
            Form {
                Section("Overlay") {
                    Toggle("Automatically fit width to answers", isOn: $app.autoWidth)
                    Text("Fits within the current display. Longer code lines wrap at the screen edge.").font(.caption).foregroundStyle(.secondary)
                    Slider(value: $app.opacity, in: 0.35...1) { Text("Opacity") }
                    Slider(value: $app.brightness, in: 0.35...0.95) { Text("Text brightness") }
                    Slider(value: $app.fontSize, in: 11...20) { Text("Text size") }
                    Toggle("Pass clicks through overlay", isOn: Binding(get: { app.clickThrough }, set: { _ in app.toggleClickThrough?() }))
                    Text("Lower brightness can reduce emitted light. Reflections depend on your display, room, glasses, and camera; they cannot be prevented by software.").font(.caption).foregroundStyle(.secondary)
                }
                Section("Global shortcuts · US physical key positions") {
                    Text("⌘⇧'  Show / hide\n⌘⇧;  Capture & solve\n⌘⇧L  Audio on / off\n⌘⇧D  Direct Ask on / off\n⌘⇧\\  Click-through on / off\n⌘⇧Arrows  Move overlay\n⌘⌥↑/↓  Scroll answer / transcript\n⌘⌥⇧↑/↓  Scroll conversation tips\n⌘⇧,  Settings\n⌘⇧Esc  Stop requests and audio, hide")
                        .font(.system(size: 12, design: .monospaced)).lineSpacing(6)
                }
            }.formStyle(.grouped).tabItem { Label("Appearance", systemImage: "slider.horizontal.3") }
            Form {
                Section("Screen-share compatibility · unverified") {
                    Text("ICRIP requests legacy window exclusion. Modern ScreenCaptureKit recorders may still show it. No universal invisibility guarantee is possible with this MVP.")
                    Text("Interview Coder’s Zoom workaround: Settings → Share Screen → Advanced → Advanced capture with window filtering. This needs testing on your actual Zoom and macOS versions.")
                    Text("For each meeting provider, join from a second device and inspect the receiving feed. Check full-display sharing, window sharing, recordings, and opening Settings. Repeat after app or OS updates.")
                    Text("ICRIP has no Dock icon. It still appears in Activity Monitor as ICRIP. The menu bar item is intentional so you can recover controls and quit.")
                }.font(.system(size: 12))
            }.formStyle(.grouped).tabItem { Label("Visibility", systemImage: "rectangle.on.rectangle") }
        }.padding(12).frame(width: 610, height: 570).preferredColorScheme(.dark)
    }
    private func effortPicker(_ title: String, selection: Binding<String>) -> some View {
        Picker(title, selection: selection) {
            ForEach(["low", "medium", "high", "xhigh", "max"], id: \.self) { Text($0).tag($0) }
        }
    }
    private func checkPermissions() {
        checkingPermissions = true
        permissionStatus = "Checking macOS access…"
        Task { @MainActor in
            let screen: String
            do {
                let content = try await CaptureService.content()
                screen = "Screenshot access: allowed (\(content.displays.count) displays available)."
            } catch {
                screen = "Screenshot access: \(error.localizedDescription)"
            }
            let speech: String
            switch SFSpeechRecognizer.authorizationStatus() {
            case .authorized: speech = "allowed"
            case .denied: speech = "denied — enable ICRIP in Privacy & Security → Speech Recognition, then reopen it"
            case .restricted: speech = "restricted by macOS"
            case .notDetermined: speech = "not requested — start audio to request access"
            @unknown default: speech = "unknown"
            }
            let microphone: String
            switch AVCaptureDevice.authorizationStatus(for: .audio) {
            case .authorized: microphone = "allowed"
            case .denied: microphone = "denied — enable ICRIP in Privacy & Security → Microphone, then reopen it"
            case .restricted: microphone = "restricted by macOS"
            case .notDetermined: microphone = "not requested — start Microphone input to request access"
            @unknown default: microphone = "unknown"
            }
            permissionStatus = "\(screen)\nSpeech Recognition: \(speech).\nMicrophone: \(microphone).\nMeeting audio: audio-only permission is checked when started; screen access is not required."
            checkingPermissions = false
        }
    }
}
