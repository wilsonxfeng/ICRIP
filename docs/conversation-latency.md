Current defaults and detailed-answer measurements: [October 5 model comparison](model-selection.md). The results below describe the older 0.3.0 prompt and models.

# Conversation latency · ICRIP 0.3.0

Measured on this Mac/account on October 2, 2026. Selected **GPT-5.6 Luna, low effort, through ElevenLabs** for a useful balance of fast responses and technical explanations. This is a comparison of the tested candidates on this workload, not a universal model ranking.

## Changes

- Persistent, authenticated ElevenLabs WebSocket with text-only streaming. No TTS generation and no cloud audio transcription.
- Connect when audio starts and while a question is being spoken, before sending the question.
- Pause reduced from 2 seconds to 0.45 seconds; removed the 12-second cooldown.
- Latest speech supersedes unfinished suggestions; duplicate recognition results do not restart the pause.
- Keep resume/experience limits; bound transient transcript, prior answer, and coding context. Do not reupload the screenshot on this fast path.
- Close idle connections after 45 seconds and rotate after eight answers. Audio + Auto warms the replacement session.
- Display request timing in the tips status and partial text immediately. Coding remains on Codex/Terra medium.
- Read credentials off the UI thread. The build imports the configured ElevenLabs key into an owner-only runtime file in Application Support, outside the app bundle, so Finder startup does not read the project's protected Documents folder.

## Live app-client results

Eight synthetic behavioral and technical questions, two passes, using the Swift client and the production system prompt. The session was connected before each request; timings start when the question is sent. Results: [raw measurements and responses](conversation-app-benchmark.json).

| Measurement | Median | Range |
| --- | ---: | ---: |
| First visible text | 0.77 s | 0.54–1.83 s |
| At least 100 characters available | 0.84 s | 0.65–1.84 s |
| Complete answer | 1.43 s | 1.05–2.42 s |
| Complete answer + 0.45 s pause | 1.88 s | 1.50–2.87 s |

The previous Codex CLI path took **9.90 s** for the project question and **5.89 s** for the technical follow-up. Including its old two-second pause would be 11.90 and 7.89 seconds. This baseline used the previous production prompt, no image, and the same model/effort. The sample is small and model/network timing varies.

Three additional requests with a **41,077-character synthetic profile/resume/coding prompt** returned first text in 0.92–1.11 s and complete answers in 1.67–2.02 s. The answers correctly identified a supplied portfolio project near the end of the resume. Results: [profile benchmark](conversation-profile-benchmark.json).

These measurements exclude Apple Speech recognition latency and real meeting audio. Adding the debounce alone does not establish a measured last-spoken-word-to-display guarantee. Connection setup, especially after long silence or a disconnect, can add delay. Use the visible timing during real sessions to assess request performance; test microphone/system audio in your actual meeting configuration to measure the complete path.

## Candidate screening

Initial screening used four synthetic questions and a shorter, less strict prompt, with a fresh connection for each question. Results: [initial candidate screening](conversation-benchmark.json).

| Candidate | First text after connected | Complete answer | Observations |
| --- | ---: | ---: | --- |
| Gemini 3.8 Flash / low | 1.28–5.66 s | 1.38–5.80 s | Correct duplicate example; slow missing-context case and invented leadership details. |
| Gemini 3.5 Flash Lite / low | 0.85–0.97 s | 1.06–1.31 s | Fast but invented team size and accomplishments in the missing-facts case. |
| DeepSeek Flash 4.1 / low | No answer | Timeout | Not suitable based on this failed trial; not proof that all requests will fail. |
| GPT-5.6 Luna / low | 0.86–1.37 s | 1.49–2.25 s | Correct technical follow-up; more restrained missing-context answer. |

Cold connection setup ranged from 0.28 to 2.61 seconds in this screening, which is why warming matters. The production prompt was then tightened to prohibit invented group projects, student organizations, and leadership stories. The production tests check technical indices and asking for missing personal details. Responses still require review; this small qualitative evaluation does not certify factual correctness.

ElevenLabs offers access to hosted and third-party models, rather than one general-purpose “ElevenLabs LLM.” Its [model documentation](https://elevenlabs.io/docs/eleven-agents/customization/llm) recommends measuring models on representative tasks and lowering reasoning for latency-sensitive conversations. [Chat mode](https://elevenlabs.io/docs/eleven-agents/guides/chat-mode) avoids audio processing. The [response events](https://elevenlabs.io/docs/eleven-agents/customization/events/client-events) provide streamed text and a final committed response.

## Reproduce and verify

```bash
swift test
ICRIP_LIVE_CONVERSATION_TEST=1 swift test --filter testLiveConversationLatencyWhenEnabled
ICRIP_LIVE_PROFILE_TEST=1 swift test --filter testLiveLargeProfileLatencyWhenEnabled
```

These live runs use synthetic data and consume provider usage. The app-client tests reuse the private ICRIP agent in this account. To repeat the model screening, install `websockets` in a temporary Python environment and run `scripts/benchmark-conversation.py`; it creates and removes only its own temporary test agents. The screening script now uses the stricter production prompt, so a new run will not exactly reproduce the initial prompt's responses.

Release verification: `swift test` passed all 15 regular tests (four optional live tests skipped); the two conversation benchmark tests were also run separately and passed. The signed 0.3.0 build was installed at `/Applications/ICRIP.app`. Its Settings showed ElevenLabs / gpt-5.6-luna / low and the runtime environment path. **Prepare conversation connection** reached **ElevenLabs ready for questions** without sending a profile/question or starting audio. The runtime file/directory permissions, imported key match, absence of the key from the app bundle, and installed code signature were checked.

For a real audio check, use a separate device to speak a question into a test meeting, record timestamps for the last spoken word, first useful text, and completed answer, and repeat for at least ten questions. Check the first question, a follow-up during coding, long silence, a mid-question pause, cancellation, and a temporary network disconnect. Do not equate the status's request timer with the entire audio path.
