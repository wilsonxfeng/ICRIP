# CiT performance checks — October 19, 2026

ICRIP 0.5.0 keeps GPT-5.6 Sol at low effort for course questions and medium for coding. It requests Codex Fast tier by default. This preserves the model and reasoning level while improving latency; the Connection setting can disable the tier preference.

The supplied CiT text contains 471,589 characters. It now fits in the five-million-character local library limit. A cached BM25 index selects passages using the typed/spoken question or local screenshot OCR. Requests retain the original image, original source IDs, and source line numbers. The full book remains stored locally; selection does not overwrite or truncate it. A preview replaces editing the entire book in Settings.

## Live comparison

Four synthetic screenshot questions using CiT: grain imports, Thucydides, Lycurgus (at the end of the book), and a deliberately unsupported personal question. All configurations used the same selected evidence and checked the choice/abstention plus citation format.

| Configuration | Median model round trip | Checks passed |
| --- | ---: | ---: |
| GPT-5.6 Sol, low, default tier | 4.53s | 4/4 |
| GPT-5.6 Terra, low | 3.86s | 4/4 |
| GPT-5.6 Luna, low | 3.09s for its one completed request | 1/4; three capacity errors |
| GPT-5.6 Sol, none | 4.66s | 4/4 |
| GPT-5.6 Sol, low, Fast requested | 3.50s | 4/4 |

A second Fast-only run explicitly enabled `features.fast_mode` and used OCR text as the source-search query. All four checks passed again; median model round trip was 3.44s. Source selection sent roughly 17,000 characters instead of 471,589, about 96% less. Initial indexing took approximately 0.1s in the debug build; cached lexical search took 2–5ms. OCR adds its own time, especially on first use, so the app prepares the local recognition engine and index when a long library is loaded. No desktop content is captured during preparation.

These are small, sequential samples on one account and network. They do not establish broad model equivalence or guaranteed production latency. Round-trip figures include the Codex subprocess and model request, but exclude actual display capture and local OCR/search. The app now measures those stages separately. The transport does not report the final service tier to ICRIP; Fast is a requested preference. Source retrieval can miss relevant passages; the prompt requires abstention instead of treating excerpts as the complete book.

Fast mode uses more allowance/credits. See [official Codex speed guidance](https://learn.chatgpt.com/docs/agent-configuration/speed) and the [configuration reference](https://learn.chatgpt.com/docs/config-file/config-reference). A smaller model was not selected because this task prioritizes retaining the current model's capability. An additional live AppModel check used a synthetic capture plus local OCR, the full CiT library, passage selection, and the real Codex client: OCR/search took 0.39s and the model round trip 3.95s; it returned Dionysus with a source/line citation. Display capture was injected in that check and took effectively zero time, so these figures do not measure ScreenCaptureKit overhead.

Raw results: [comparison](cit-latency-benchmark.json), [Fast/OCR validation](cit-fast-validation.json). The live tests are opt-in and use synthetic screenshots, not desktop captures. The source file is not copied into this repository.
