# ICRIP

A native macOS assistant for screen questions, multiple choice coursework, coding, and spoken interview answers through your official Codex CLI login. Editable prompt templates tailor each task; ElevenLabs text agents are also available for conversation suggestions. Built with SwiftUI, AppKit, ScreenCaptureKit for screenshots, Core Audio taps for meeting sound, Apple Speech, and Carbon hotkeys. No third-party runtime package dependencies.

**Visibility is best effort.** Modern macOS recorders may capture the overlay despite its legacy exclusion flag. ICRIP is visible in Activity Monitor. The menu-bar icon is intentionally available for recovery and quitting.

## Run

Requires macOS 14+, Xcode/Swift tools to build, and a recent [Codex CLI](https://learn.chatgpt.com/docs/cli). The current implementation was built on macOS 26.5.2 with Swift 6.3.3 on Apple Silicon. The CLI must support `exec --ignore-user-config` and `--ephemeral` (check `codex exec --help`).

```bash
./scripts/build-app.sh
open dist/ICRIP.app
```

The current build is installed at `/Applications/ICRIP.app`. Launch it from Applications or Spotlight. For subsequent builds, quit the running app, then copy `dist/ICRIP.app` over the installed app and relaunch. The project source remains here.

Builds use a persistent Keychain code-signing certificate, with the app's designated requirement pinned to the bundle ID and certificate. The first successful build saves the certificate's public SHA-1 in `~/Library/Application Support/ICRIP/Signing/identity-sha1`; later builds refuse to silently change it or fall back to ad-hoc signing. With exactly one valid signing certificate it is selected automatically; otherwise set `ICRIP_SIGNING_IDENTITY` to a certificate SHA-1 from `security find-identity -v -p codesigning`. Keep that identity available in Keychain. This is local signing, not notarization for distribution.

macOS may ask you to authorize `codesign` to use the certificate's private key in Keychain. Complete that native prompt directly on your Mac. “Allow” authorizes that signing operation; “Always Allow” also permits future signing operations with this key. The build fails rather than bypassing a rejected signing request.

**Permission recovery:** Earlier ad-hoc builds had an identity tied to each binary. macOS can leave the old toggle enabled while rejecting a rebuilt app. When migrating to this certificate-signed build, quit ICRIP, remove its stale entry from Privacy & Security → Screen & System Audio Recording using **−**, add `/Applications/ICRIP.app` with **+**, enable it, and reopen ICRIP. Re-enable Speech Recognition and Microphone if those were previously granted. This is a one-time migration; subsequent builds using the same certificate preserve the signing requirement. Settings → Audio → **Check permissions** tests ScreenCaptureKit directly and reports speech/microphone authorization without screenshots, audio recording, or a model request. Genuine permission denial includes recovery instructions; unrelated capture errors are preserved.

1. Open Settings from the overlay, menu bar, or ⌘⇧,.
2. Confirm the CLI path and connection status. Use **Sign in with ChatGPT** if needed; login completes through the official CLI's browser flow. `codex login` in Terminal is also supported.
3. In **Prompts**, select an answer template and edit its system prompt. Templates include Humanities MCQ, Ancient Greece MCQ, Math MCQ, Coding, Behavioral interview, Technical interview, System design, and the previous Conversation style. Each prompt saves separately; **Restore template prompt** resets only the selected template. Add interview experience in **About you** and course readings or other references in **Sources**, and set your programming language in **Connection**. Defaults are **gpt-5.6-sol / medium** for coding and **gpt-5.6-sol / low** for all other tasks. Previous shipped models upgrade once; custom model/effort choices and saved profile text are preserved. The installed Codex login rejected GPT-6.1 Sol and GPT-6 Sol, so GPT-5.6 Sol is the selected supported alternative. Codex is the default provider; ElevenLabs remains available as an opt-in for spoken suggestions, subject to its model availability.
   **Source material:** Open **Sources**, choose a template, and add named references by pasting text or importing a text-based PDF, `.txt`, or `.md` file. PDF page numbers are retained. Sources and settings save separately per template and work with every answer mode. Course MCQ templates default to **Use only these sources** and exclude personal context/résumé. Source-only answers must cite supporting references and abstain when evidence is missing or conflicting; disable this setting to allow clearly labeled general knowledge. Model instructions reduce unsupported answers but cannot guarantee error-free output. Libraries can contain up to 5,000,000 characters. Libraries over 24,000 characters are indexed locally: screen OCR or the typed/spoken question selects about 18,000 characters of matching passages with original line numbers. All source text stays saved and searchable; missing or unreadable queries ask for clarification rather than sending the beginning of the book. Smaller libraries are sent in full. Retrieval can miss relevant passages; an abstention refers to the retrieved evidence, not necessarily the entire book. Scanned or blank PDF pages require an OCR transcript and are rejected rather than skipped. Editing sources, prompts, or the selected template clears previous answers so stale context is not reused. Codex Fast tier is requested by default; disable **Request Codex Fast tier** in Connection to use the default tier. Model and reasoning defaults remain GPT-5.6 Sol / low for most tasks and medium for coding. Fast mode uses more allowance or credits. Connection also shows the latest capture, OCR/search, model time, and sent source-character count. Existing personal notes are preserved in About you; move course readings from that field into Sources.
4. Select a template in the overlay, then capture a screen question with ⌘⇧;. Multiple choice templates lead with the option label and answer, followed by a short explanation. Behavioral and technical interview templates give natural spoken wording. Typed questions and captures follow the selected template; audio answers use the selected template, except Coding and System design use Technical interview for verbal follow-ups. Capture reads screen text locally with Apple Vision OCR and sends only the text to Codex. Rate-limited Codex requests automatically use ElevenLabs with GPT-6.1 Sol for captures, typed questions, and conversation answers. Each request path stays on ElevenLabs for five minutes before retrying Codex; the status names the fallback provider and model. Diagrams and other non-text details are not included; unreadable captures ask you to retry or type the question. macOS will request Screen & System Audio Recording permission. Grant it in System Settings and relaunch if required.
5. **Digital Extremes interview:** select **Digital Extremes** for a conversational Web Developer Co-op mode with no code output. Open-ended questions such as “What projects have you worked on?” lead with RZ Artistry, without requiring the interviewer to name it. Maintenance and bug-fixing answers prefer RZ Artistry's two-customers-booking-the-same-slot challenge and added database availability checks. This describes a supported concurrency risk, not an invented live double-booking incident. Named project questions answer that project; targeted API/SQL/game-data experience can use Hypixel. Social Dojo stays secondary and PHP/Laravel experience stays within the confirmed limited hands-on scope. Compact stack/workflow notes support useful follow-ups while distinguishing known implementation facts from typical designs. General technical and specific hypothetical questions do not automatically attach a personal project. Review the curated facts in Settings → Prompts → Digital Extremes application context. Existing About you text is preserved; Sources → Include personal context controls inclusion of both saved and built-in candidate facts and the maintenance example preference.
6. **Direct Ask:** click the Direct Ask box or press **⌘⇧D** to start microphone dictation. Review the transcript and choose **Answer**. Direct Ask cancels any answer currently being generated. Meeting audio can keep transcribing in the background. Direct Ask uses a separate shared microphone input, or reuses ICRIP's existing microphone listener, without changing hardware mute, the default input, audio routing, or another app's microphone. Its transcript is isolated from background meeting speech. Permission errors are shown in the panel.
7. To answer interviewer or meeting questions automatically, choose Meeting audio or Microphone in Settings → Audio, then start audio. ICRIP transcribes on-device and automatically answers after speech pauses; new speech updates the current question and replaces an unfinished answer. Meeting audio uses an audio-only Core Audio tap on macOS 14.2+, with system audio recording permission; it does not use ScreenCaptureKit, enumerate screens, or capture/share a display. Grant Speech Recognition and, for microphone input, Microphone permission. English on-device recognition must be available. macOS audio privacy indicators remain under system control. Screenshots require their separate screen permission only when requested. The send arrow updates the coding answer. Tips remain visible while you scroll the code.

For ElevenLabs, put `ELEVENLABS_API_KEY` in `.env.local`. During build, only this key is imported into `~/Library/Application Support/ICRIP/.env.local` (owner-only file/directory permissions: 0600/0700). This avoids blocking Finder launches on access to the project's protected Documents folder. The runtime path is recorded in Info.plist; the key and environment file are never copied into the app bundle. `.env*` files are ignored by Git. Rebuild to refresh the imported key after editing the project `.env.local`, or change the runtime file directly. Settings → Connection lets you change the file location or explicitly select Codex instead. The key needs permission to create/access Agents and start conversations, plus available credits. On first use ICRIP creates a private, authenticated text-only agent in your ElevenLabs account; subsequent sessions reuse its identifier. **Prepare conversation connection** checks the integration without sending a question or personal context.

Behavioral interview templates produce short first-person answers for speaking aloud, using only supplied experience facts. Technical interview templates explain concepts verbally. The legacy Conversation template retains its clarifying-question and bullet-point format. Course answers use their source settings instead of interview profile fields by default. Codex handles default requests; ElevenLabs streams conversation answers when explicitly selected. Automatic answers wait 2.5 seconds after speech activity. The active spoken question is retained separately from answered transcript text: setup sentences, unfinished clauses, and dependent subquestions such as “How did you approach it?” stay together even after an early answer completes or is canceled. Self-contained questions and explicit topic changes start a new question. Up to 12,000 characters of the assembled question, the latest speech, the rolling transcript, and the last three answered turns guide the answer model's interpretation. The model resolves semantic ambiguity and focuses narrow follow-ups on the requested detail. New speech clears stale visible drafts and cancels unfinished answers; completed replacements appear as one clean answer. The status reports request latency. Earlier measurements and limitations are retained in the [conversation latency report](docs/conversation-latency.md).

## Shortcuts

| Action                                   | Shortcut                             |
| ---------------------------------------- | ------------------------------------ |
| Show / hide overlay                      | Command + Shift + `'`                |
| Capture display under pointer and solve  | Command + Shift + `;`                |
| Start / stop selected audio input        | Command + Shift + L                  |
| Toggle Direct Ask microphone priority    | Command + Shift + D                  |
| Toggle click-through                     | Command + Shift + `\`                |
| Move overlay                             | Command + Shift + arrow keys         |
| Scroll answer / transcript               | Command + Option + Up / Down         |
| Scroll conversation tips                 | Command + Option + Shift + Up / Down |
| Settings                                 | Command + Shift + `,`                |
| Cancel answers, stop audio, hide windows | Command + Shift + Escape             |

Shortcuts use physical US key positions. Registration conflicts produce an error message; the menu bar provides fallback controls. In click-through mode, use the shortcut to restore interaction. Opening Settings intentionally activates a normal window.

## Implemented

- Native floating, resizable, nonactivating overlay across Spaces; no Dock icon.
- Automatic width fitting for answer content, bounded by the current screen; long code wraps rather than requiring horizontal scrolling. Disable automatic width in Appearance to keep a manually chosen size.
- Click-through toggle, keyboard positioning, low-contrast dark appearance, adjustable text brightness/opacity/font size.
- On-demand screen image → Codex → formatted Markdown/code answer.
- Coding and system-design answers plus a pinned conversation section with independent scrolling, generation, and cancellation. Fast spoken follow-ups receive the current coding solution as text; the ElevenLabs path omits repeated screenshot uploads. Select Codex for conversation if you need image input there.
- Follow-ups include the previous answer and, for coding/design, the last screenshot. Capture again or clear the session to change problems.
- Official Codex login/status integration for coding; ElevenLabs API-key integration for fast conversation.
- Opt-in system-audio or microphone transcription, live transcript, optional pause-triggered suggestions.
- Persistent experience notes, resume text, and preferences; in-memory session; at most one coding request and one conversation request at a time; replacements wait for canceled provider cleanup.
- Meaningful errors for missing CLI, authentication/usage failures, denied permissions, missing speech resources, and hotkey conflicts.

## Data flow

Screenshots are captured only on request. ICRIP excludes its own windows from its captures. Screenshots are used only for local OCR and are not sent to Codex or retained for follow-ups. The extracted screen text stays in memory for follow-ups until clear/quit. Audio capture is off at launch. Raw audio is not saved or sent to either provider; English transcription runs on-device. The last 12,000 transcript characters and the active question are retained in memory. Both conversation providers share the same bounded prompt. Conversation requests include up to 12,000 characters each of the assembled question, latest speech, recent transcript, and recent question context, up to 8,000 characters of coding context, and up to 1,200 characters of the previous tip. An assembled question over the limit preserves its beginning and newest constraints. Experience notes and resume text are stored in macOS UserDefaults, unencrypted, and included with requests (first 24,000 and 48,000 characters respectively). Character counts and limits appear in About you. The ElevenLabs client sends the profile on the first question of each connected session, reuses it for later turns, and resends both fields after any edit or clearing. Reconnection and the eight-answer rotation resend the current profile. Codex requests are independent and include the profile each time.

Fast questions, profile/resume, and coding context go to ElevenLabs and its selected LLM provider. The agent is configured for text only, no voice recording, authenticated sessions, and one-day transcript/PII retention with deletion enabled. These are provider configuration settings, not an immediate-deletion guarantee. The connection closes after 45 seconds idle and rotates after eight answers to bound accumulated context. Session data and credentials are not logged by the app. The key stays in the selected environment file; UserDefaults stores only agent identifiers and a fingerprint of the key/configuration. ICRIP never reads Codex authentication files.

Each Codex request writes its prompt/image/output into a private temporary directory, removed after normal success, failure, or cancellation. A crash or forced process kill may leave temporary files. Codex uses ephemeral sessions, but this does not override provider-side retention, account policies, or CLI operational logging. Credentials remain owned by the official CLI. This app does not read authentication files.

## Limits of this MVP

- No universal screen-share exclusion, process-list hiding, or physical-reflection guarantee.
- No Windows build, installer/auto-update service, custom shortcut editor, or notarization.
- No multi-image capture queue, region selector, saved local conversation history, or coding token streaming yet. Conversation text streams through ElevenLabs.
- English audio only; one main input plus the optional Direct Ask microphone; no speaker identification. Recognition rotates near a pause after 40 seconds, or at 55 seconds, preserving recognized text. Temporary recognition errors retry without closing the input. Rotation/recovery can still lose words at a boundary; permanent failures surface for retry or typing.
- Automatic audio answers use voice activity, pauses, deduplication, local continuation cues, and contextual question interpretation by the answer model. A long mid-question pause or non-question speech can still trigger an early answer; later speech cancels and replaces it using the retained active question. Local language cues are conservative and the model resolves meaning; unusual wording can still be misinterpreted. Context is bounded, not an unlimited transcript archive.
- No continuous screen surveillance; capture is on demand. Audio is continuous only while explicitly enabled.
- The current UI exposes a status-bar icon. Settings and OS recording indicators can be visible to others.
- Coding uses a Codex subprocess. Conversation uses an authenticated WebSocket when ElevenLabs is selected. Latency varies with recognition, network, connection setup, load, and model; a universal two-to-three-second bound is not guaranteed. Errors surface in the UI. Codex rate limits use the explicitly reported ElevenLabs fallback; other failures retain retry controls. No universal latency or error-free guarantee is possible. Shared microphone behavior still needs a real-call check with your meeting app and hardware, especially Bluetooth devices.

## Development and validation

```bash
swift build
swift test
# Optional live image integration test; consumes a small amount of Codex usage:
ICRIP_LIVE_TEST=1 swift test --filter testLiveCodexImageWhenExplicitlyEnabled
# Optional synthetic conversation benchmarks; consume ElevenLabs credits and Codex usage:
ICRIP_LIVE_CONVERSATION_TEST=1 swift test --filter testLiveConversationLatencyWhenEnabled
ICRIP_LIVE_PROFILE_TEST=1 swift test --filter testLiveLargeProfileLatencyWhenEnabled
# Optional five-question synthetic continuity check; consumes Codex usage:
ICRIP_LIVE_MULTIPART_TEST=1 swift test --filter MultipartLiveTests
# Optional synthetic Hybrid / Full script comparison; consumes Codex usage:
ICRIP_LIVE_HYBRID_TEST=1 swift test --filter testLiveHybridIsCompactWhileFullScriptRetainsDetailWhenEnabled
# Demo content, with no screenshot/audio capture:
open dist/ICRIP.app --args --demo
```

Tests cover prompt data isolation/bounds, pause scheduling and superseding suggestions, multipart questions across completed/canceled drafts and rolling transcripts, follow-up referents and topic changes, environment parsing, WebSocket streaming/pings/reuse/cancellation/history rotation, credential-safe errors, CLI argument integrity/model effort, subprocess success/failure/cancellation, temporary-file cleanup, width/scroll bounds, independent coding/conversation completion, and opt-in live model benchmarks. Live tests use synthetic prompts/profiles, never a desktop screenshot or your saved resume.

Source map: `ICRIPCore` holds prompts, suggestion gating, environment parsing, the ElevenLabs client, and the CLI adapter. `ICRIP` holds UI, hotkeys, audio/capture services, and application state.

Research: [competitor inventory and feasibility](docs/interview-coder-research.md). Manual validation and results: [acceptance tests](docs/acceptance-tests.md).

Exact per-provider manual procedure: [visibility SOP](docs/visibility-sop.md). Follow this for Zoom, Meet, Teams, Webex, OBS, macOS recording, and any additional sharing app you use. A pass applies only to the exact tested configuration, not to process or monitoring invisibility.

Digital Extremes behavior, live checks, and microphone-sharing validation steps: [job mode and Direct Ask](docs/digital-extremes.md).

## Spoken delivery and full-script practice

Live answers default to **Hybrid**. Project/experience, behavioral, challenge and broad approach answers use **STAR**. Hybrid gives four compact labeled parts, about 40–65 words total (80 maximum). Action contains 2–3 separate indented bullets, each at most 10 words and at most 25 words combined. Situation, Task and Result each stay on one short line. Short phrases are allowed; the candidate expands the notes aloud. **Full script** writes every spoken word as a natural story without labels; **Cues** gives short keyword reminders. Hypothetical approaches use planned actions and an explicitly expected outcome, never invented past results. Definitions and narrow follow-ups stay direct and brief in Hybrid. Switching delivery reanswers the current question. Length is controlled in the shared provider instructions and per-request delivery reminder; rendering preserves factual content and nested bullets rather than truncating an oversized response.

The user-supplied NaturalScript guide informs the shared speaking policy. See [delivery behavior](docs/spoken-delivery.md), the [full-script study guide](docs/interview-stress/preparation-guide.md), and [all 220 full-script pairs](docs/interview-stress/all-question-answer-pairs.md). The new study pack includes 30 main scripts and 30 follow-up scripts; the original benchmark is archived separately. Rebuild it with `scripts/build-natural-practice.py` after generation and curation.
