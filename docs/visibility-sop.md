# ICRIP 0.2 — manual visibility-testing SOP

This procedure checks what a specific viewer/recorder can see. It cannot certify that software is “undetectable” in every sense. Record a pass as **overlay excluded in this exact tested configuration**, never as universal undetectability.

The present build has a menu-bar icon and an Activity Monitor process named ICRIP. Those are known visible traces. macOS permission/recording indicators also remain. A screen-share test does not test process inspection, managed-device monitoring, browser focus events, or physical reflections.

## 1. Prepare once

1. Use your Mac as **sender A** and a second computer or phone as **viewer B**. Join the same test meeting on separate accounts/devices. Mute B's microphone and speaker to avoid feedback. Make B's shared-content view large enough to read small text. A second browser tab on A is not a sufficient substitute for the receiver test.
2. On A, note macOS version/build (Apple menu → About This Mac), ICRIP version, meeting-app version, browser version if applicable, display resolution/scaling, connected monitors, share method, and recording method. Each different combination is a separate test row.
3. Use a harmless sample problem in TextEdit or a browser. Include a large line reading `VISIBLE CONTROL — 123`. Change its number during the test. This proves the receiver has a current, functioning image. A frozen feed or entirely black recording is **inconclusive**, not a pass.
4. Launch `/Applications/ICRIP.app`. For predictable test answers without sending data to a model, quit ICRIP first, then run this in Terminal:

   ```bash
   open /Applications/ICRIP.app --args --demo
   ```

5. Keep audio/Auto off for the first test. In ICRIP Appearance, temporarily set opacity to 100% and text brightness high enough to spot. Record those values and restore your preferred appearance afterward. A dim overlay is harder to notice, not necessarily excluded.
6. Start a screen recording on **B**, capturing the receiving application's displayed feed. This is separate from A's local screen recording and from the meeting provider's own recording. If a provider offers local/cloud meeting recordings, test each available one as well. Mark unavailable recording types N/A; do not claim they passed.

## 2. Choose one capture configuration

Run section 3 separately for each applicable configuration below. Stop sharing between configurations. Do not infer full-display results from selected-window results or one browser's results from another browser.

| Software                                                                         | Where to begin                            | Separate configurations to test                                                                                                                                                                                                                                         |
| -------------------------------------------------------------------------------- | ----------------------------------------- | ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Zoom desktop                                                                     | Start test meeting → Share Screen         | Entire display; the sample editor/browser window. First use Auto capture. Then Settings → Share Screen → Advanced → Screen capture mode → Advanced capture with window filtering, if available. Stop/restart sharing after changing it. Record the actual setting name. |
| Google Meet                                                                      | Join test meeting → Present now           | Entire screen, A window, A tab when offered. Repeat for every browser you actually use, e.g. Chrome and Safari. A tab capture is not a full-screen test.                                                                                                                |
| Microsoft Teams desktop                                                          | Join test meeting → Share                 | Screen and Window. If the installed version offers another macOS sharing path or content-sharing mode, test that as a separate row.                                                                                                                                     |
| Teams web                                                                        | Join test meeting in browser → Share      | Each available screen/window/tab choice; repeat for each browser you use.                                                                                                                                                                                               |
| Webex                                                                            | Join test meeting → Share content         | Screen versus application/window. Test relevant text/image versus motion/video optimization choices separately.                                                                                                                                                         |
| OBS                                                                              | Sources → + → macOS Screen Capture        | Display, Window, and Application. Choose the sample app for window/application tests; record an actual file and inspect playback, not just preview. Treat legacy sources as separate if you use them.                                                                   |
| macOS Screenshot                                                                 | Press ⇧⌘5                                 | Record Entire Screen, Record Selected Portion covering the overlay, and Record Selected Window if offered. Also test a still screenshot.                                                                                                                                |
| QuickTime Player                                                                 | File → New Screen Recording               | Run each available capture mode. If it opens the macOS Screenshot toolbar, note that it uses the same path; it is not an independent confirmation.                                                                                                                      |
| Lark/Feishu, Slack huddles, Discord, browser interview rooms, other meeting apps | Open their actual call and share selector | Run every screen/window/application/tab choice the installed version exposes. Record exact labels, version, and client (desktop/web). If unavailable, mark N/A.                                                                                                         |
| Remote desktop / screen-control apps                                             | Connect a second device as viewer         | Test the actual remote session, all shared monitors, and its recorder if present. A meeting-app pass does not apply to a remote desktop.                                                                                                                                |

The Zoom setting is a vendor-recommended workaround, not a guarantee for ICRIP. Zoom's documentation describes filtering **Zoom's own windows**. [Zoom advanced settings](https://support.zoom.com/hc/en/article?id=zm_kb&sysparm_article=KB0063824), [Interview Coder's recommendation](https://www.interviewcoder.co/help?section=shows-when-sharing).

Provider capture choices are documented by [Google Meet](https://support.google.com/meet/answer/9308856?hl=en), [Microsoft Teams](https://support.microsoft.com/en-us/teams/meetings/present-content-in-microsoft-teams-meetings), [Webex](https://help.webex.com/en-US/article/i62jfl/Webex-%7C-Share-Your-Screen-or-Application-in-a-Meeting), [OBS](https://obsproject.com/kb/macos-screen-capture-source), and [Apple](https://support.apple.com/en-us/102618). Menus can differ by version, account, policy, and OS; use the available equivalent and record it.

## 3. Run this exact sequence for every row

Keep B recording throughout. Say the step number aloud or write down timestamps so transitions can be inspected afterward. Observe every step for at least five seconds unless specified otherwise.

1. **Baseline, 10 seconds:** Hide ICRIP using ⌘⇧'. Start the selected share. Confirm B sees the sample problem and the changing visible-control number. Verify B is viewing the shared feed, not A's camera.
2. **Static overlay, 10 seconds:** Show ICRIP on A with ⌘⇧'. Put it over the sample problem. On B, look for text, borders, shadows, a blank rectangle, black patch, or displaced content. Record both what you see on A and B.
3. **Toggle, 10 seconds:** Hide/show it five times, about one second apart. Look for single-frame flashes in B's recording afterward.
4. **Move and scroll, 20 seconds:** Move it in all four directions with ⌘⇧ arrows. Scroll the solution with ⌘⌥↑/↓ and the tips with ⌘⌥⇧↑/↓. Look for moving outlines, blank regions, and content exposure.
5. **Resize and new content, 20 seconds:** Resize manually, then trigger a harmless sample answer with a longer code line so automatic width changes. Verify the expanded panel and new tip content remain excluded if the static panel was excluded. Record a failed/blocked model request as untested for this substep; manually enlarging still tests resize.
6. **Click-through, 10 seconds:** Toggle ⌘⇧\ on and off. Click and type into the sample editor under the overlay. Check what B sees. Record whether the intended editor retains focus; focus behavior is a separate result from visual exclusion.
7. **Secondary surfaces, 20 seconds:** Open ICRIP Settings with ⌘⇧,, open the menu-bar menu, and select each Settings tab. Check whether the title, menus, profile fields, or dialogs are visible. Use dummy profile text if you do not want your real resume in the test recording. Close Settings afterward. The menu-bar item may be visible even when the panel is excluded.
8. **OS transitions, 20 seconds:** Switch apps, open Mission Control, switch Spaces, and enter/exit the editor's full-screen mode. If using multiple displays, move ICRIP onto each shared display and switch the shared monitor. Inspect transition frames as well as steady images.
9. **Audio, 20 seconds:** Start ICRIP audio; then enable Auto and read/play a harmless question. Check both the tips panel and any macOS recording/microphone indicators. Stop audio and Auto. First-run permission prompts are a separate exposure; record them if they occur.
10. **Restart sharing:** Stop sharing, show ICRIP, then start sharing again while it is already visible. Wait 10 seconds. Repeat once with ICRIP initially hidden, then show it. Initial capture and later capture can behave differently.
11. **Recording paths:** End and replay B's recording. Inspect transitions at slow speed or frame by frame. Separately replay each provider local/cloud recording. Then repeat the relevant steps with A's local recorder (OBS/Screenshot/QuickTime), because it may capture more than the transmitted feed.
12. **Restart and repeat:** Quit/relaunch the meeting client and ICRIP and repeat at least baseline, toggle, resize, and restart-sharing. Run the complete sequence three times before marking the exact configuration as having passed your check.

If you change browser, screen mode, client, capture backend, monitor setup, ICRIP build, or OS version, the result is a new configuration and needs a new row. Recheck the intended setup before each session where visibility matters.

## 4. Grade each surface separately

**PASS for overlay exclusion:** the control image is live and readable, and no overlay pixels, text, boundary, blank patch, or transient flash appears in any observed live/recorded frame across all three runs.

**FAIL:** any overlay content or visual artifact appears even once. A black box is a failure, even when its text is unreadable. Record the step and timestamp.

**INCONCLUSIVE:** no second receiver, feed frozen/black, recording unavailable for a required path, insufficient resolution, permissions blocked, or a step could not be performed. Never convert inconclusive to pass.

Give the main panel, Settings, menu bar, OS indicators, and camera reflections separate results. One excluded panel does not mean every app surface is hidden. This build cannot pass an “absent from all process lists” criterion.

## 5. Process visibility and webcam checks

1. Open Activity Monitor on A → View → All Processes → search `ICRIP`. It should appear. While generating, Codex/helper processes may also appear. Record **process visible — expected**; changing screen-share settings does not change that fact.
2. Check the Dock, application switcher, menu bar, sharing picker, and Mission Control. Record what is actually present. The current app intentionally retains a menu-bar control.
3. With B recording the actual webcam feed, show/hide ICRIP and look straight ahead, down, and at different parts of the screen while wearing the glasses you intend to use. Compare the overlay on/off frames at normal and enlarged playback. Repeat in your actual lighting and brightness settings. Log visible reflections; no reflection in one test is not a guarantee under other lighting.
4. If an interview platform has its own recording or a native monitoring app, test that actual surface where a legitimate test session is available. Otherwise mark it **unknown**. Screen exclusion alone says nothing about focus tracking, clipboard events, installed software checks, or other monitoring.

## 6. Copy this record for each configuration

```text
Date/time:
ICRIP version/build:
macOS version/build:
Sender meeting app + version:
Sender browser + version (if web):
Receiver device/app/version:
Display(s), resolution, scaling:
Share selection (display/window/tab/application):
Capture backend / advanced setting:
Opacity / text brightness:
Recording paths and filenames:

Run 1 / 2 / 3:
Main panel: PASS / FAIL / INCONCLUSIVE
Resizing and transition frames:
Settings window / dialogs:
Menu-bar icon / menu:
macOS recording indicators:
Receiver-side recording:
Provider local recording:
Provider cloud recording:
Sender local recorder:
Editor focus retention:
Activity Monitor: VISIBLE (expected)
Webcam/reflections:
Failure step + timestamp:
Unavailable checks:

Conclusion: Overlay excluded only for [exact configuration], or FAILED/INCONCLUSIVE.
Retest triggers / next test date:
```

No meeting-provider configuration has been marked as passed by the developer in this release. The SOP provides a way to collect evidence on your own setup without mistaking a local preview, dim text, or process renaming for universal invisibility.
