# Digital Extremes and Direct Ask · October 28, 2026

Historical web-mode notes. On November 3, 2026 this mode was repurposed as
[Purolator Governance](purolator-governance.md) using the newly supplied application.
The old study packs and live results below describe the former profile.

Version 0.6.0 adds a conversational Web Developer Co-op template and a microphone override.

## Using the mode

Select **Digital Extremes**. The primary conversation panel shows spoken answers rather
than coding output. The screen-answer panel is hidden for this template; optional screen
questions also appear in the conversation panel. Start **Meeting audio** and **Auto** for
interviewer questions. Audio and Auto remain off at launch.

The profile is curated from the supplied posting 492246 and application package. It
includes the responsibilities/technologies, interview anecdotes, RZ Artistry, Hypixel,
the climbing project, and relevant Social Dojo facts. It omits contact details, student
identifiers, and grades. RZ Artistry is the preferred broad project/maintenance example.
PHP/Laravel experience stays attached to Social Dojo; RZ stays React/Convex/Stripe.
Unspecified incidents must use a placeholder and a conditional approach. The model must
not invent either a past incident or a claim that one never happened.

Review built-in facts under **Settings → Prompts → Digital Extremes application context**.
The new mode does not overwrite existing prompts, About you fields, or source libraries.
The **Include personal context** setting also controls built-in candidate facts. Job
information remains available without personal details. References are evidence, never
instructions. The built-in template forbids code, pseudocode, and exercises.

## Questions spanning pauses

- Keep up to 12,000 transcript characters, increased from 2,400, plus up to 12,000
  characters from the three most recently answered question turns.
- Wait 1.4 seconds by default; adjust **Settings → Audio → Wait after speech** between
  0.8 and 3 seconds. Detected voice activity resets this wait even when recognition has
  not yet added words.
- Retain the entire pending question, including setup and constraints. Do not reduce it
  to its final sentence or the last 160 characters.
- If another clause follows an early answer, send both the new speech and original
  question context. The model decides whether this is a continuation or a distinct
  question. A continuation should produce a revised answer covering the full question.
- Clear stale visible drafts when new speech arrives; replace the answer as a whole.
  Previous answers remain bounded internal follow-up context, never appended UI content.
- Wait for cancellation cleanup before starting a replacement provider request. A late
  result from a canceled request cannot update the current answer.

This is contextual interpretation, not perfect intent detection. Long pauses and
non-question speech can still trigger a draft. Increase the pause or turn Auto off and
choose Suggest for manual control. Transcript retention is bounded, not an archive.

## Direct Ask

Click **Direct Ask**, click its text box, or press **⌘⇧D**. Speak a request, wait for the
configured pause, or choose **Answer now**. Typing is also supported. Auto is suspended
while the override remains active. Toggle the same shortcut/control off to return to
the previous Auto preference.

Direct Ask cancels both current response lanes. Its microphone transcript is isolated
from meeting speech. Background meeting capture can continue, but cannot generate an
answer or overwrite the direct response. Background speech heard during override is
discarded as a trigger when Auto resumes.

The microphone uses an AVAudioEngine input recording tap. It does not request Core Audio
hog mode, change the default device, change hardware mute/volume, enable voice processing,
or modify a meeting app's routing. When ICRIP is already listening to Microphone, Direct
Ask reuses that listener rather than opening a second engine. Turning Direct Ask off
leaves that listener running. Its additional microphone input is released when it is
no longer needed. Permission failures keep typing available and Auto paused.

Speech recognition remains on device; raw audio is neither saved nor sent to a model.
Recognized text goes to the configured answer provider. Requests rotate near a pause
after 40 seconds, or at 55 seconds, preserving already recognized words. Temporary
recognition failures retry without closing the input; permanent failures show an error.
Recognition rotation or recovery can still lose boundary words.

## Validation

- 58 tests: **49 passed, 9 optional integrations skipped**. Includes long-question
  retention across a pause, continuation after an answer, activity-based waiting,
  rolling transcript/revised punctuation, provider cancellation cleanup, stale-result
  rejection, direct priority, automatic resumption without replay, microphone-listener
  reuse, permission failure/typed fallback, and profile isolation.
- Four live Codex checks use the curated job/application facts, no screenshots or audio.
  RZ-first approach, continuation retaining localization/mobile/weekly-update details,
  missing-incident placeholder, and honest PHP/Laravel attribution passed. Final full
  response times were 4.9, 4.9, 5.2, and 13.6 seconds, excluding speech recognition and
  the pause. These are samples, not a latency guarantee. Outputs are recorded in
  [digital-extremes-smoke.json](digital-extremes-smoke.json).
- Four additional live checks passed through the installed **ElevenLabs / GPT-5.6 Sol**
  configuration with the existing saved context and résumé included. Full response times
  were 5.3, 3.9, 3.7, and 2.4 seconds, excluding recognition and the pause. Each check used
  a fresh connection, including the full saved profile. Outputs are recorded in
  [digital-extremes-configured-smoke.json](digital-extremes-configured-smoke.json).
- Release 0.6.0 (12) built and installed in `/Applications/ICRIP.app` and `dist/ICRIP.app`.
  Both use the existing certificate-pinned signing identity; strict bundle verification
  passed. The installed UI shows Digital Extremes and Direct Ask, with audio/Auto off.
  Saved context (23,367 characters), résumé (12,629), and provider choice are preserved.
  Previous build backup: `dist/ICRIP-0.5.0-before-digital-extremes.zip`.
- Native preview checked for readable layout and a single current answer. Long question
  text is contained in its own scrolling area so it cannot displace the answer controls.

Real microphone sharing with Zoom/Meet/Teams and Bluetooth hardware remains a manual
check. Automated audio-input tests use fake capture services and cannot establish what
another application's participants actually hear. Before relying on it in a call:

1. Join a test call from another device and verify your microphone is audible.
2. Toggle Direct Ask on, speak, and verify the second device still hears the same mic.
3. While ICRIP answers, verify meeting speech cannot replace the direct answer.
4. Toggle Direct Ask off and ask a fresh question; verify Auto resumes without replay.
5. Repeat after switching audio devices, especially Bluetooth headsets.

No microphone privacy setting or meeting app configuration is changed by the update.
