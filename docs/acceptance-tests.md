# ICRIP acceptance tests

## Digital Extremes and Direct Ask, October 28, 2026

- Version 0.6.0 adds a conversational Digital Extremes Web Developer Co-op mode, curated job/application facts, RZ Artistry preference, and strict missing-incident placeholders.
- Direct Ask (⌘⇧D) uses shared microphone capture, suspends Auto, cancels both response lanes, and isolates direct speech from meeting speech. It reuses an existing ICRIP microphone listener and retains typing after permission failure.
- Full pending questions and 12,000 transcript characters survive pauses, with bounded recent question context. Voice activity extends the configurable 1.4-second pause. Canceled provider cleanup completes before replacement requests, and old drafts are cleared instead of appended.
- 49 regular tests passed; 9 optional integrations skipped. Four explicit live Codex checks and four live configured-provider checks passed separately. The configured ElevenLabs/GPT-5.6 Sol path included the saved profile and completed in 2.4–5.3 seconds, excluding recognition/pause. No live microphone or screenshot input was sent for these checks.
- Native preview visually checked. Real meeting-app microphone sharing and Bluetooth behavior remain manual checks. See [implementation, evidence, and real-call procedure](digital-extremes.md).

## Model selection and efficient context, October 5, 2026

- Version 0.3.5 selects GPT-6 Luna / low through ElevenLabs for conversation and GPT-5.6 Luna / medium through Codex for coding. GPT-6 Luna failed both Codex access checks with the ChatGPT account; no failing model was set as the coding default. See [measurements and limitations](model-selection.md).
- Nine synthetic conversation answers and two large-profile answers tested facts, lessons, missing experience, and response timing. Nine supported coding answers included synthetic image input; all passed 2,723 independent correctness checks.
- Codex conversation now shares the bounded fast prompt. Personal context and resume limits increase to 24,000 / 48,000 characters; the current saved fields fit completely, and their stored values were verified unchanged. Tests cover profile preservation, custom model settings, once-only migration, and the supported Codex conversation default. Coding reports elapsed request time. Profile reuse is tested for unchanged values, edits, explicit clearing, and reconnect. The four-turn live synthetic check retained the relevant learning, replaced the project after editing, and used placeholders after clearing. All 23 regular tests passed; four optional integrations were skipped. Final release build 0.3.5 (8) was installed in /Applications, signature and unchanged certificate identity verified, and its process confirmed running. Stored profile fields were verified unchanged. Native UI inspection timed out, so the final Settings display was not independently checked.

## Context-rich responses and audio-only input, October 5, 2026

- Version 0.3.4 expands behavioral answers to 5–7 substantive bullets, targeting 100–180 words. Shared style instructions favor saved context/resume facts and specific reflection on assumptions, evidence, user needs, measurement, and future changes. Missing experiences remain placeholders; inferred lessons are labeled as suggestions.
- Three live synthetic ElevenLabs checks covered product learning, analytical reflection, and missing leadership experience. The grounded cases selected the campus event project, its five-classmate feedback, revised cards, limits of evidence, and a future measurement plan without inventing a retention result. Results: `detailed-context-bullets-smoke.json`. Real resume/context, desktop images, and raw audio were not sent for these checks.
- Meeting audio now uses a Core Audio process tap and a private HAL aggregate input on macOS 14.2+. It does not call CaptureService or create a ScreenCaptureKit stream. Playback stays unmuted. The callback owns copied PCM samples and converts the input to mono 16 kHz for on-device speech. Stop/failure destroys the IO callback, aggregate device, and tap. Older macOS can use Microphone; there is no silent screen-capture fallback.
- Verified the installed app reached Listening · Meeting audio. An English Samantha-voice synthetic question was played by afplay and appeared in the live transcript: “How would you find two numbers that add up to a target … remember the numbers you have already seen.” “Hash” was recognized as “has”, demonstrating the usual transcription limit. Auto was off; no captured transcript was sent for an answer.
- Native stop → restart → stop succeeded. Left audio and Auto off after verification. Stable certificate signing was preserved; existing permissions were not reset.
- Buffer tests cover mono/stereo, interleaved/noninterleaved samples, ownership after HAL memory reuse, malformed buffers, and conversion duration/amplitude. All regular tests pass; optional provider integrations are skipped separately.
- The screen-stream cause of the pictured “Currently Sharing” state has been removed. Native indicator visibility was not independently verified because Control Center accessibility timed out. macOS still controls any audio-recording privacy indicator; this update does not hide or bypass system privacy UI. Output-device switching and prolonged multi-app capture remain manual checks.

## Simpler conversation bullets, October 2, 2026

- Version 0.3.3 uses one shared conversation-style instruction for ElevenLabs and Codex. Targets 3–5 bullets (2 for simple questions), 3–10 words each, and fewer than 50 total words: goal/issue first, optional breakdown next, then the answer in simple steps. Prompts discourage instructional lead-ins and preserve exact technical details and personal-fact boundaries.
- Live ElevenLabs checks covered a hash-map explanation, duplicate values, a synthetic project profile, and missing personal experience. All four final responses were bullet-only, with 5–8 words per bullet and under 50 total words. Raw synthetic results: `simple-bullets-smoke.json`. No real resume, screen, or audio data was used.
- Debug tests passed: 15 regular tests, four optional integrations skipped. Final release build and signature validation passed.
- Installed at `/Applications/ICRIP.app` with the same certificate-pinned designated requirement as 0.3.2; no macOS permission records were reset.
- Verified Settings → Audio → Check permissions in the installed 0.3.3 app: **Screen & system audio: allowed (1 display)** and **Speech Recognition: allowed**. This confirms existing grants survived the update. Microphone remains not requested. Closed Settings and left the overlay ready with audio off.

## Permission repair, October 2, 2026

- Confirmed macOS TCC's `Failed to match existing code requirement` errors for ICRIP's ScreenCapture and SpeechRecognition entries. The saved and installed ad-hoc binary hashes differed even though System Settings showed screen access enabled.
- Version 0.3.2 source builds successfully. All 15 regular tests pass; four optional provider integration tests remain skipped because this change does not require sending user data to an LLM.
- Screen access now checks ScreenCaptureKit directly without a legacy CoreGraphics preflight gate. Native denial gets recovery instructions; unrelated errors are preserved. Settings → Audio includes a metadata-only permission check.
- Build signing now requires a valid persistent Keychain certificate and pins the designated requirement to its fingerprint and bundle ID. The helper never changes root trust, exports a private key, or silently falls back to ad-hoc signing. A missing/expired pinned certificate fails the build.
- Verified the persistent signing helper against two separately compiled binaries: their CodeDirectory hashes differ, but their certificate-pinned designated requirements match. Keychain signing approval was completed locally by the user. No private keys were exported and no trust settings were changed.
- Installed certificate-signed version 0.3.2 at `/Applications/ICRIP.app` and verified the installed bundle with `codesign --verify --deep --strict`. A recovery archive of the earlier installed app is in `dist/ICRIP-0.3.1-before-permission-fix.zip`.
- Cleared only ICRIP's stale ScreenCapture and SpeechRecognition records, then refreshed the screen grant for the certificate-signed app. System Settings shows ICRIP enabled. The installed app successfully reached **LISTENING / Listening · Meeting audio** when the user started audio, confirming the real ScreenCaptureKit and speech authorization path succeeds. Microphone access was not changed or tested. No screenshot or model request was needed for verification.
- TCC grant persistence through another installed update has not been independently exercised; the signing contract itself was verified across distinct binaries. Keep the pinned certificate available for future builds.

## Automated / local results, September 27, 2026

- Debug and release builds passed on Apple Silicon macOS 26.5.2 / Swift 6.3.3.
- Seven tests passed, including a live Codex image request using the existing ChatGPT login. Synthetic image arithmetic returned the expected answer.
- Tested subprocess cancellation, error propagation, temporary-directory cleanup, prompt JSON boundaries, history bounds, and suggestion deduplication/cooldown.
- App bundle launched and exposed overlay controls and Settings to the macOS accessibility tree.
- Settings reported “Logged in using ChatGPT.”
- One computer-use capture of the protected overlay returned a blank image. This is tool-specific evidence only, not proof of exclusion from conferencing or recording apps.
- The app's own view was rendered directly to `overlay-preview.png` and visually inspected. Code, controls, spacing, and muted colors rendered correctly; answer content scrolls vertically.
- A typed UI request reached the generating state. Subsequent computer-use accessibility reads timed out, so that particular UI completion was not verified. The separate live CLI image integration test did pass.

## Manual checks still required

### Screenshot pipeline and permissions

1. Open a sample coding problem without sensitive content.
2. Press ⌘⇧;. Deny permission once and confirm the app explains how to enable it.
3. Grant screen capture to the built app, relaunch if prompted, and capture again.
4. Confirm the answer corresponds to the problem and contains no UI text from ICRIP itself.
5. Move the pointer to a second display and repeat. Verify correct display selection.
6. Cancel an in-flight answer. Confirm the next request works and stale output does not replace the new answer.

### Audio

1. Keep automatic suggestions off initially. Start microphone input, grant permissions, and read a sample question.
2. Verify English transcript text, then stop. Confirm no more audio-driven updates occur.
3. With headphones, play a sample spoken question through another app and test Meeting audio. It should capture output rather than depend on microphone pickup.
4. Enable automatic mode. Verify one answer after a pause, no duplicate answer for unchanged text, and at least twelve seconds between starts.
5. Talk while an answer is generating. The latest pending transcript should be used after the request completes and cooldown permits.
6. Test at least ten minutes, including 45-second recognition rotations, silence, output-device switching, disconnects, and permission revocation.
7. Confirm stop/panic immediately disables suggestions and terminates capture. Confirm a new session starts cleanly.

### Focus and recovery

1. Place a caret in a separate editor. Use ⌘⇧' twice and continue typing. Confirm toggle did not activate the overlay.
2. Enable click-through; click over the panel and verify the underlying app receives the click. Restore with ⌘⇧\.
3. Move the panel with arrows; verify enough of it stays reachable.
4. Open Settings through ⌘⇧, and through the menu bar.
5. Verify conflicting shortcuts are reported; test the user's actual keyboard layout.
6. Use ⌘⇧Escape during capture, model generation, and audio. Verify hidden windows and stopped work.

### Meeting-provider visibility

Use a second device/account to inspect the **receiver's feed**, rather than relying only on a local preview.

| Provider/path | Version | Full display | Selected window | Recording | Status |
|---|---|---|---|---|---|
| Zoom default capture | Record when tested | — | — | — | Not tested |
| Zoom advanced capture with window filtering | Record when tested | — | — | — | Not tested |
| Google Meet / Chrome | Record when tested | — | — | — | Not tested |
| Google Meet / Safari | Record when tested | — | — | — | Not tested |
| Microsoft Teams | Record when tested | — | — | — | Not tested |
| QuickTime / macOS screen recording | Record when tested | — | — | — | Not tested |
| OBS / ScreenCaptureKit | Record when tested | — | — | — | Not tested |

For each row: show/hide, move, resize, click-through, change Spaces, open Settings/menu, stop/restart sharing, and begin/end recording. Inspect transitions, not just steady frames. Any appearance means that configuration fails exclusion. Repeat after OS/provider updates.

### Optical readability

Inspect the actual webcam recording with the user's glasses, lighting, monitor brightness, and viewing angle. Adjust text brightness/opacity for readability. A dim UI can reduce emitted light but cannot establish that glasses or eyes never reflect it.

## Suggested next implementation priorities

1. Record the real meeting compatibility matrix before making any visibility claim.
2. Complete audio-device/long-session testing, then add semantic question detection and speaker/source selection.
3. Add streaming via the official Codex app-server protocol, including explicit account/usage states.
4. Add selectable capture regions, screenshot queues, and configurable shortcuts.
5. Add Developer ID signing, notarization, stable updates, and crash recovery for temporary artifacts.
# 0.3.0 conversation performance update · October 2, 2026

The conversation route now uses ElevenLabs text-only streaming with Luna low. Coding remains Codex/Terra medium. See [latency measurements, model comparison, and reproduction procedure](conversation-latency.md).

Validated: 15 regular tests passed; live conversation and large-profile benchmarks passed separately; release built and signature verified; installed Applications app launched with audio off; Settings confirmed the chosen model/provider and owner-only runtime key file; Prepare connection displayed “ElevenLabs ready for questions.” Real meeting audio end-to-end timing and screen-share visibility were not remeasured by this performance update.
# 0.3.1 conversation bullet update · October 2, 2026

Conversation prompts now request short cue bullets on both ElevenLabs and Codex. The renderer preserves visible bullet markers and wraps continuation lines under the bullet text. All 15 regular tests passed; four synthetic live questions returned 1–5 bullet-only answers in 1.24–1.95 seconds after sending. The release preview was visually checked, and the signed Applications build was updated to 0.3.1. See [live smoke responses](conversation-bullet-smoke.json).
