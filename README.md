# ICRIP

A native macOS practice assistant for coding, system design, and spoken interviews. It also includes a general conversation template. Use it for mock interviews or other settings where assistance and recording are permitted.

## Get started

1. On macOS 14 or later, install the [Codex CLI](https://developers.openai.com/codex/cli/) and run `codex login` with your own account.
2. Open `ICRIP.app`. In **Settings → Connection**, confirm the Codex CLI path and sign-in status. **Codex / `gpt-6-luna`** is the default; select a model your account supports if needed.
3. In **Settings → About you**, paste your own experience notes and résumé. Both start empty. You can copy the headings from [profile-template.md](profile-template.md), fill them in, and omit anything you don't want sent with questions.
4. Pick **Behavioral interview**, **Technical interview**, **Coding**, **System design**, or **Conversation**. To practice for a specific role, add its job posting in **Settings → Sources** for the selected mode. Customize the instructions in **Settings → Prompts** as needed. There are no bundled employers, jobs, candidate stories, or example résumés.
5. Type a question or use **Direct Ask** to dictate and review it before submitting. For a mock interview, you can also opt into pause-triggered answers using your microphone or system audio (macOS 14.2+). Screen capture is separate and runs only when requested.

| Action | Shortcut |
| --- | --- |
| Show or hide overlay | `⌘⇧'` |
| Open Settings | `⌘⇧,` |
| Direct Ask dictation | `⌘⇧D` |
| Start or stop selected audio input | `⌘⇧L` |
| Capture the display under the pointer | `⌘⇧;` |
| Cancel, stop audio, and hide windows | `⌘⇧Esc` |

## Build from source

With Xcode or compatible Swift command line tools installed:

```bash
swift test
./scripts/build-app.sh --adhoc
open dist/ICRIP.app
```

The ad-hoc build requires no signing certificate and is intended for local use. Run `./scripts/build-app.sh` without the flag to use and pin a valid Keychain signing identity for rebuilds; if there is more than one identity, set `ICRIP_SIGNING_IDENTITY` to its SHA-1 from `security find-identity -v -p codesigning`. The build does not copy credentials, user settings, or `.env` files. Neither option notarizes the app. macOS may block an app copied from another Mac; in that case, build locally from the shareable source archive. Prebuilt binaries are for the architecture they were built on.

## Your data

Audio is off at launch. Audio transcription and screenshot OCR happen on-device. The model provider receives text needed for the request, which can include the transcribed question, OCR text, relevant references, and your profile if enabled. Experience notes and résumé text are stored locally in unencrypted macOS preferences. Only add material you are comfortable sharing with the provider. You can turn off personal context for each mode in **Sources**. The overlay can be visible in screen recordings or shares.

ElevenLabs is optional. Setting a file with `ELEVENLABS_API_KEY` in Connection enables ElevenLabs fallback when Codex is rate-limited. You can also explicitly select ElevenLabs for spoken answers. Leave the path blank for Codex only. Keep the key file out of the project and don't share it.

## Share a clean copy

Share the app bundle or a source archive, not the working directory. The repository's older commits may contain private material. To export only a cleaned, committed snapshot with no Git history or local configuration:

```bash
mkdir -p dist
git archive --format=zip --prefix=ICRIP/ -o dist/ICRIP-clean-source.zip HEAD
```
