> ICRIP 0.5.0 keeps the supported GPT-5.6 Sol defaults and requests Fast tier. CiT now uses local passage retrieval. See [current performance checks](cit-performance.md) for the comparison and its limits.

> October 19, 2026 update: ICRIP 0.4.0 uses `gpt-5.6-sol` at medium effort for Coding and low effort for other templates through Codex. The installed CLI 0.154.0 with a ChatGPT login rejected `gpt-6.1-sol` and `gpt-6-sol`; the user chose to keep Codex and use a supported model. Live checks passed for an Ancient Greece multiple choice screenshot at low effort and Python code generation at medium effort. The complete test run passed 28 tests with four unrelated live benchmarks skipped. The comparisons below describe earlier versions and remain historical evidence.

# Model selection and context efficiency, October 5, 2026

Version 0.3.5 selects **GPT-6 Luna / low via ElevenLabs for conversation** and **GPT-5.6 Luna / medium via Codex for coding and system design**. These are recommendations for the measured workload, not a universal model ranking. System design was not independently benchmarked.

GPT-6 Luna worked through the actual private ElevenLabs text-agent client. Both `none` and `low` attempts through installed Codex CLI 0.154.0 failed with the server message: “The 'gpt-6-luna' model is not supported when using Codex with a ChatGPT account.” API/provider availability does not establish access through ChatGPT-authenticated Codex. Coding therefore keeps working with a tested supported model. No credentials were read from Codex's authentication store, and no fallback model was enabled.

OpenAI documents GPT-6 Luna's [reasoning effort levels and image input](https://developers.openai.com/api/docs/models/gpt-6-luna). ElevenLabs documents [GPT-6 Luna and reasoning controls](https://elevenlabs.io/docs/eleven-agents/customization/llm). Exact access was verified using this Mac's configured integrations.

## Live conversation comparison

Three synthetic questions per setting: a product decision, evidence and improvement, and missing leadership experience. Production system prompt, detailed bullet style, actual Swift client, preconnected WebSocket. Measurements start when the question is sent; they exclude recognition, the 0.45-second pause, and initial connection setup. First text can be an incomplete bullet.

| ElevenLabs model / effort | First text range | Full answer range | Median full answer |
| --- | ---: | ---: | ---: |
| GPT-5.6 Luna / low | 0.83–1.14 s | 2.02–2.62 s | 2.46 s |
| GPT-6 Luna / none | 0.87–1.34 s | 2.33–2.65 s | 2.61 s |
| GPT-6 Luna / low | 0.67–1.44 s | 2.45–2.74 s | 2.68 s |

GPT-6 Luna is fast enough for this small sample, but was not faster overall than GPT-5.6 Luna. Low effort preserved the relevant project, five-classmate feedback, changed product decision, lack of measured retention, and future measurement plans. It identified missing conflict experience with placeholders. No reasoning offered no consistent speed advantage and produced a first-person claim about absent experience instead of the requested missing-detail cues. Low is therefore the recommended setting.

Two additional GPT-6 Luna / low requests used a **33,708-character synthetic profile/resume prompt** with the relevant portfolio facts and explicitly stated lesson near the end of the resume. It selected Aurora, tokenization, the inverted index, and consistent normalization in both answers. First text took **0.68–0.84 s**, full answers **1.98–2.52 s**. The app's saved resume and experience were not used in these tests.

With the raised limits and stricter reflection instructions, two final **48089-character** synthetic requests placed the project and stated lesson beyond the former resume cutoff. Both selected the project and consistent normalization lesson. First text took **1.45–1.92 s**, full answers **2.80–3.40 s**. Inferred reflections must use general lessons or future plans, even when labeled “Possible takeaway”; unsupported past behavior is explicitly prohibited.

The final session-reuse check kept the 48,089-character synthetic profile on the first turn, reused it for a different follow-up, replaced Aurora with Borealis on a profile edit, and cleared both fields. The model retained the normalization lesson, selected only Borealis after the edit, and returned missing-detail placeholders after clearing. Full-profile transmissions are necessary again after edits or reconnection. This is a four-turn smoke test, not a prolonged-meeting evaluation.

| Final GPT-6 Luna / low turn | First text | Complete |
| --- | ---: | ---: |
| large-profile-1 | 1.51 s | 2.67 s |
| large-profile-2 | 1.26 s | 2.20 s |
| profile-updated | 0.87 s | 1.80 s |
| profile-cleared | 1.03 s | 1.83 s |

The follow-up omits the unchanged profile from the outgoing message, preventing duplicate copies from accumulating in the provider history. The original profile still belongs to the live conversation; this does not eliminate all model input processing. End-of-speech latency additionally includes recognition and the 0.45-second pause.

## Live coding comparison

Three problems per supported setting using production Markdown instructions: two sum supplied only in a synthetic image, counting subarray sums with negative numbers, and minimum window with repeated required characters. Full completion times include CLI startup. These were single samples per problem/setting; network, caching, provider load, and output length affect comparisons.

| Codex model / effort | Two sum image | Subarrays with negatives | Minimum window | Median |
| --- | ---: | ---: | ---: | ---: |
| GPT-5.6 Terra / medium | 10.45 s | 9.64 s | 16.89 s | 10.45 s |
| GPT-5.6 Luna / low | 9.28 s | 19.01 s | 16.64 s | 16.64 s |
| GPT-5.6 Luna / medium | 8.66 s | 8.28 s | 11.91 s | 8.66 s |

All nine solutions passed independent edge cases and seeded random tests against brute-force oracles: **2,723 correctness checks**, including duplicate indices, negatives, zeros, empty inputs, impossible windows, repeated required characters, and Unicode. Generated code was inspected with a restricted AST/import/call gate before execution with restricted builtins and a time limit. GPT-5.6 Luna / medium was the fastest of the measured supported settings while passing the same correctness checks. Low was not consistently faster; medium retains useful reasoning for coding accuracy. This does not prove accuracy on harder unseen problems or a universal latency bound.

## Changes shipped

- New installs use the recommended models. The prior shipped Terra/medium coding and ElevenLabs Luna/low conversation settings upgrade once. Custom model/effort selections and saved profile text are preserved. Codex conversation retains GPT-5.6 Luna / low because GPT-6 Luna access failed there.
- Codex conversation uses the same style and bounded JSON as ElevenLabs: 2,400 recent transcript characters, 1,200 previous-tip characters, 8,000 coding-context characters, and 4,000 typed-question characters. This replaces the former 12,000 transcript / 16,000 previous-answer / 16,000 coding-context limits, and avoids duplicate style instructions.
- Personal context and resume limits increase to 24,000 / 48,000 characters. The installed profile exceeded the former 12,000 / 24,000 limits; both existing saved fields now fit completely. The ElevenLabs client sends their current values once per connected session and resends both fields when either changes, including explicit clearing. A fresh connection, cancellation, idle expiry, or eight-answer rotation resets profile reuse. Codex remains stateless and includes the current profile each time. Stale conversation history stays bounded. No extra summarization call or untested relevance filter discards personal facts.
- Detailed behavioral bullets still reserve the last 2–3 bullets for supported learning, self-awareness, evidence, product decisions, and future changes.
- Conversation keeps its existing warm connection and partial-text display. Coding now shows its elapsed request time and selected model in the status.
- Stable certificate signing is retained when installing the update; no permission records are reset.

Raw synthetic answers and timings: [model comparison](gpt6-luna-benchmark.json), [large profile](gpt6-luna-large-profile.json), [complete profile after limit increase](gpt6-luna-full-profile.json), [session reuse and updates](gpt6-luna-session-profile.json). Reproducible benchmark source and restricted verifier are in `scripts/model-selection-smoke.swift` and `scripts/validate-model-benchmark.py`; live runs consume configured provider usage.
