# Interview Coder research and ICRIP feasibility

Researched September 27, 2026. Sources are the vendor's public website/help pages and primary platform documentation. No paid account, vendor binary inspection, or independent meeting-provider compatibility test was performed. This is an independent implementation, not a copy of their code or assets.

## Publicly described product

Interview Coder advertises a desktop interview assistant with screenshot-based answers, audio guidance, click-through operation, hidden Dock/tray presence, screen-capture exclusion, and process-name disguise. It markets support for coding, system design, behavioral, full-stack, AI/ML, consulting, data analysis, trading, and product-management interviews. Its landing page lists Zoom, Meet, Teams, Chime, Webex, and Lark/Feishu, but those logos are not an independently verified compatibility matrix. The page claims more than 20 invisibility features without providing 20 distinct technical mechanisms. [Product page](https://www.interviewcoder.co/)

The displayed offers were free download with AI features requiring a subscription, $299/month with 1,000 monthly credits, and $799 lifetime access. Credit accounting, actual model names, latency, and lifetime usage restrictions were not established from the public page. Prices and offers can change. [Pricing](https://www.interviewcoder.co/#pricing)

The setup guide directs users to install the desktop app, sign in, test compatibility, subscribe, and configure preferences. [Getting started](https://www.interviewcoder.co/help)

Their technical article describes 2.0 as a native rewrite, routes system audio into the app, and describes explanations, system-design help, and follow-up guidance. It attributes visibility behavior to OS window properties, global shortcuts, and process naming, without enough implementation detail to reproduce or verify all claims. [Vendor technical explanation](https://www.interviewcoder.co/still_working)

## Visibility feature inventory

The “ICRIP approach” column describes our engineering decisions, not verified knowledge of Interview Coder internals.

| Feature or claim | Vendor evidence | ICRIP approach and actual limit |
|---|---|---|
| No Dock icon | Product page | `LSUIElement` and accessory activation policy. Implemented; process still exists. |
| No tray icon | Product page | MVP keeps a menu-bar recovery menu. Hiding it is possible but is not currently a setting. |
| Hidden from Activity Monitor / process lists | Product page and technical article | Vendor also describes renaming/disguising the process. Renaming does not remove a process. ICRIP remains named ICRIP; no process disguise or system modification. |
| Excluded from shared screens | Product page and help | Legacy `NSWindow.sharingType = .none`; best effort only. Modern capture paths may ignore it. |
| Excluded from recordings/screenshots | Product page | Same limitation. A result in one capture tool says nothing about another. |
| Click-through overlay | Product page | `ignoresMouseEvents`, toggled globally; stops the overlay from consuming pointer events. |
| Show/hide without changing active browser tab | Undetectability guide | Nonactivating `NSPanel`, shown without app activation. Clicking editable controls or opening Settings may change focus. |
| Global keyboard shortcuts | Undetectability guide | Carbon registered shortcuts, not a global keystroke logger. Shortcut conflicts are surfaced. |
| Keyboard positioning near the working area | Undetectability guide | Move by 30 points with ⌘⇧ arrows. This does not guarantee any particular eye movement or webcam result. |
| Independent of browser page scripts | Technical article | Native app; no extension or page injection. Does not imply immunity to screen capture, desktop monitoring, or observable behavior. |
| Explanations to support reasoning | Undetectability guide | Structured approach, code, complexity, and edge cases. Model output can still be wrong. |
| Reduced glasses/eye reflections | User requirement; not verified in the reviewed vendor material | Muted dark overlay, adjustable opacity/text brightness/font size. Software cannot guarantee absence of physical reflections. |

Sources for the inventory: [product claims](https://www.interviewcoder.co/), [undetectability guide](https://www.interviewcoder.co/help?section=undetectability), [technical article](https://www.interviewcoder.co/still_working).

The vendor guide documents ⌘B for show/hide and ⌘ plus arrows for movement. It also describes commented solutions and reasoning hints. ICRIP uses the shortcuts requested for this project instead. [Shortcut and reasoning descriptions](https://www.interviewcoder.co/help?section=undetectability)

## Zoom workaround: what is actually supported by sources

Interview Coder's troubleshooting page recommends **Advanced capture with window filtering** when its UI appears in a screen share. [Vendor workaround](https://www.interviewcoder.co/help?section=shows-when-sharing)

Zoom documents the setting under Settings → Share Screen → Advanced. Zoom says this capture mode filters Zoom's own windows and supports motion detection; it does not make a general promise to exclude arbitrary third-party overlays. Therefore applying the vendor workaround is a configuration to test, not proof that ICRIP is invisible. [Zoom documentation](https://support.zoom.com/hc/en/article?id=zm_kb&sysparm_article=KB0063824)

Interview Coder itself asks users to run a meeting and verify visibility before subscribing. [Vendor basic checks](https://www.interviewcoder.co/help?section=basic-checks)

## Modern macOS capture is the central constraint

Apple currently labels `NSWindow.SharingType.none` a legacy constant that macOS no longer uses. Electron explicitly warns that ScreenCaptureKit-based applications can capture windows even with content protection enabled. Using Swift instead of Electron does not repair this OS-level limitation. [Apple sharing-type documentation](https://developer.apple.com/documentation/appkit/nswindow/sharingtype-swift.enum), [Electron content-protection documentation](https://www.electronjs.org/docs/latest/api/browser-window#winsetcontentprotectionenable-macos-windows)

An Apple developer-forum report describes differing initial and subsequent capture behavior for this window property, and Apple engineering requested a bug report. This is further reason to test complete sessions, not only the first frame. [Apple developer discussion](https://developer.apple.com/forums/thread/808016)

ICRIP uses ScreenCaptureKit to capture the display underneath the pointer and explicitly filters its own app out of **its own screenshot**. That does not control the filters in Zoom, Meet, Teams, OBS, or QuickTime. This distinction matters: a clean image sent to the model is not a screen-share visibility test.

Selected-window sharing may offer a useful workflow because the meeting provider controls what it captures. Its behavior with overlapping windows, popups, and sharing switches still needs verification from the receiving side. Another practical option is keeping the assistant on a display that is not shared. Neither is implemented as a universal privacy guarantee.

## Authentication and model integration

The reviewed Interview Coder pages do not establish that the product uses Codex or supports ChatGPT subscription authentication. That is an ICRIP requirement, not a confirmed competitor feature.

ICRIP delegates login and inference to the official installed Codex CLI. OpenAI documents ChatGPT sign-in and CLI login-status commands; it also documents noninteractive execution and ephemeral sessions. This avoids building an unofficial OAuth client or copying session tokens. A ChatGPT login is not a general-purpose OpenAI API key. [OpenAI authentication](https://learn.chatgpt.com/docs/auth), [noninteractive Codex](https://learn.chatgpt.com/docs/non-interactive-mode)

The local CLI was inspected for supported flags and authenticated image input was tested. ICRIP uses a temporary working directory, read-only execution, disabled shell/apps/plugins/hooks/browser features, and a preset task prompt. The model name is optional and configurable. This is a local CLI integration tied to the installed version; older versions may not recognize its flags. An app-server integration could later provide streaming and better account/error events.

## Audio and personal context

The vendor describes system-audio guidance, but public material did not establish speaker diarization, a personal-resume schema, automatic-trigger timing, interruption handling, or a specific transcription provider. Those details should not be guessed. Its privacy policy explicitly includes audio, transcripts, screenshots, and transcription providers among possible data flows. [Privacy policy](https://www.interviewcoder.co/policies/privacy)

ICRIP's implementation uses opt-in system output or microphone input, English on-device Apple Speech recognition, and optional suggestions after a two-second pause with a twelve-second minimum interval. There is at most one generation in flight. Personal context is a locally saved text field. The prompt tells the model not to invent experience or achievements.

Limitations: this is pause-based triggering, not semantic question detection; it can respond to statements. System audio includes other applications. The MVP does not mix microphone and system audio simultaneously or identify speakers. Recognition availability depends on local macOS speech resources. Long-session recognition rotates roughly every 45 seconds and may lose words at rotation boundaries. Continuous audio and meeting capture remain manual acceptance tests.

## What remains unverified

- Full-display and window-share behavior for each meeting-provider/OS/version combination.
- Activity Monitor claims about the competitor beyond its own public descriptions.
- Paid-app response quality, current exact prompts/models, latency, and usage accounting.
- Glasses glare, eye reflections, and webcam observations in the actual room.
- ICRIP microphone/system audio on the user's chosen devices and permission state.
- Multi-display edge cases, hotkeys on non-US layouts, and remote desktops.

See `acceptance-tests.md` for the repeatable validation procedure and `../README.md` for the implemented MVP scope.
