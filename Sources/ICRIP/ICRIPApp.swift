import AppKit
import SwiftUI
import ICRIPCore

final class OverlayPanel: NSPanel {
    override var canBecomeKey: Bool { !ignoresMouseEvents }
    override var canBecomeMain: Bool { false }
}

@main struct ICRIPApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var delegate
    var body: some Scene { Settings { EmptyView() } }
}

@MainActor final class AppDelegate: NSObject, NSApplicationDelegate {
    private let model = AppModel(defaults: CommandLine.arguments.contains("--render-preview")
        ? UserDefaults(suiteName: "icrip-render-preview")! : .standard)
    private let hotkeys = Hotkeys()
    private var panel: OverlayPanel!
    private var settings: NSWindow?
    private var statusItem: NSStatusItem!

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)
        panel = OverlayPanel(contentRect: NSRect(x: 0, y: 0, width: 520, height: 740),
                             styleMask: [.borderless, .nonactivatingPanel, .resizable], backing: .buffered, defer: false)
        panel.title = "ICRIP"
        panel.isFloatingPanel = true; panel.level = .floating
        panel.hidesOnDeactivate = false
        panel.isOpaque = false; panel.backgroundColor = .clear; panel.hasShadow = false
        panel.isMovableByWindowBackground = true
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .ignoresCycle]
        panel.sharingType = .none // Best effort only; not protection against ScreenCaptureKit.
        panel.minSize = NSSize(width: 430, height: 520)
        panel.contentView = NSHostingView(rootView: OverlayView(app: model))
        panel.alphaValue = model.opacity
        if let screen = NSScreen.main {
            panel.setContentSize(NSSize(width: 520, height: min(740, screen.visibleFrame.height - 32)))
            panel.setFrameOrigin(NSPoint(x: screen.visibleFrame.maxX - 550, y: screen.visibleFrame.maxY - panel.frame.height - 16))
        }
        model.toggleOverlay = { [weak self] in self?.toggle() }
        model.showSettings = { [weak self] in self?.openSettings() }
        model.appearanceChanged = { [weak self] in guard let self else { return }; self.panel.alphaValue = self.model.opacity }
        model.contentChanged = { [weak self] in self?.fitWidth() }
        model.toggleClickThrough = { [weak self] in
            guard let self else { return }
            self.model.clickThrough.toggle(); self.panel.ignoresMouseEvents = self.model.clickThrough
            if self.model.clickThrough { self.panel.resignKey() }
        }
        hotkeys.onAction = { [weak self] id in self?.action(id) }
        let failures = hotkeys.register()
        if !failures.isEmpty { model.error = "Shortcuts already in use: " + failures.joined(separator: ", ") }
        makeMenu()
        panel.orderFrontRegardless() // Do not activate the app or steal the editor's focus.
        if !CommandLine.arguments.contains("--render-preview") { model.checkAuth() }
        if CommandLine.arguments.contains("--demo") {
            model.answer = "## Approach\nUse a hash map to remember each number’s index. For every value, check whether its complement has already appeared.\n\n## Solution\n```python\ndef two_sum(nums, target):\n    seen = {}\n    for i, value in enumerate(nums):\n        complement = target - value\n        if complement in seen:\n            return [seen[complement], i]\n        seen[value] = i\n    return []\n```\n## Complexity\n**Time:** O(n) · **Space:** O(n)\n\n## Edge cases\nDuplicate values, negative numbers, and no matching pair."
            model.status = "Demo answer · no capture or model request"
            model.conversationTips = "- Find two numbers that add to the target.\n- Keep each number and its index in a map.\n- Check the missing number before saving the current one.\n- One pass: O(n) time and O(n) space."
            if CommandLine.arguments.contains("--demo-long-tips") {
                model.conversationTips = (1...10).map { "**Talking point \($0):** Explain the invariant, then walk through an example before discussing tradeoffs." }.joined(separator: "\n\n")
            }
        }
        if CommandLine.arguments.contains("--digital-extremes-preview") || CommandLine.arguments.contains("--governance-preview") {
            model.mode = .digitalExtremes
            model.conversationQuestion = "Tell us about your data quality experience. How did you document issues for review?"
            model.conversationTips = "- **Situation:** At Social Dojo, I worked with transcripts and feedback.\n\n- **Task:** Check data quality before scoring analysis.\n\n- **Action:**\n  - Automated Python checks for missing session links and inconsistent timestamps.\n  - Documented flagged issues and correction steps in a review report.\n\n- **Result:** Issues were recorded for review before analysis."
            model.status = "Purolator Governance preview · no microphone or model request"
            model.conversationStatus = "Ready · Purolator Governance"
        }
        if CommandLine.arguments.contains("--ontario-health-preview") {
            model.mode = .ontarioHealth
            model.conversationQuestion = "How have you tested application changes and made defects easier to investigate?"
            model.conversationTips = "- **Situation:** At Social Dojo, I worked on two practice modes.\n\n- **Task:** Check learning flows before release.\n\n- **Action:**\n  - Added TypeScript API checks and regression tests.\n  - Automated build and test checks with GitHub Actions.\n  - Documented Docker setup and log-based troubleshooting.\n\n- **Result:** The checks covered session creation, transcripts and feedback rendering."
            model.status = "Ontario Health SWE preview · no microphone or model request"
            model.conversationStatus = "Ready · Ontario Health SWE"
        }
        if CommandLine.arguments.contains("--cheriton-preview") {
            model.mode = .cheritonITAssets
            model.conversationQuestion = "What experience would help you validate inventory data and support users during the rollout?"
            model.conversationTips = "- **Situation:** At Social Dojo, I worked across two practice modes.\n\n- **Task:** Reconcile records and document support steps.\n\n- **Action:**\n  - Used SQL checks and Power BI views for discrepancies.\n  - Linked three GLPI dependencies to ownership and Jira issues.\n  - Wrote Confluence walkthroughs and video tutorials.\n\n- **Result:** Checks flagged missing transcripts; guides covered three learning stages."
            model.status = "Cheriton IT Assets preview · no microphone or model request"
            model.conversationStatus = "Ready · Cheriton IT Assets"
        }
        // Developer-only artifact rendering: paints our own view, never captures the desktop.
        if let index = CommandLine.arguments.firstIndex(of: "--render-preview"), CommandLine.arguments.count > index + 1 {
            let destination = CommandLine.arguments[index + 1]
            if CommandLine.arguments.contains("--sources-preview") {
                panel.contentView = NSHostingView(rootView: ReferenceSettingsView(app: model).padding(12).frame(width: 610, height: 570).preferredColorScheme(.dark))
                panel.setContentSize(NSSize(width: 634, height: 594))
            }
            if CommandLine.arguments.contains("--settings-preview") {
                panel.contentView = NSHostingView(rootView: SettingsView(app: model))
                panel.setContentSize(NSSize(width: 634, height: 594))
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { [weak self] in
                guard let self, let view = self.panel.contentView else { return }
                view.layoutSubtreeIfNeeded()
                for (name, scroll) in [("answer", self.model.scrolling.main), ("tips", self.model.scrolling.tips)] {
                    if let scroll, let document = scroll.documentView {
                        print("\(name): document=\(document.frame), viewport=\(scroll.contentView.bounds), flipped=\(document.isFlipped)")
                    }
                }
                if let bitmap = view.bitmapImageRepForCachingDisplay(in: view.bounds) {
                    view.cacheDisplay(in: view.bounds, to: bitmap)
                    if let png = bitmap.representation(using: .png, properties: [:]) {
                        try? png.write(to: URL(fileURLWithPath: destination))
                    }
                }
                NSApp.terminate(nil)
            }
        }
    }

    func applicationWillTerminate(_ notification: Notification) { model.shutdown(); hotkeys.unregister() }

    private func makeMenu() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        statusItem.button?.image = NSImage(systemSymbolName: "square.stack.3d.up", accessibilityDescription: "ICRIP")
        let menu = NSMenu()
        for (title, selector) in [("Show / Hide ICRIP", #selector(toggle)), ("Capture & Solve", #selector(capture)),
                                  ("Start / Stop Audio", #selector(audio)), ("Direct Ask On / Off", #selector(directAsk)), ("Settings…", #selector(openSettings)),
                                  ("Stop & Hide", #selector(panic)), ("Quit ICRIP", #selector(quit))] {
            let item = NSMenuItem(title: title, action: selector, keyEquivalent: ""); item.target = self; menu.addItem(item)
        }
        statusItem.menu = menu
        // Hide the status bar item visually while keeping the menu and its actions available programmatically.
        // Setting length to 0 and hiding the button removes the icon from the menu bar.
        statusItem.length = 0
        statusItem.button?.isHidden = true
    }
    @objc private func toggle() { if panel.isVisible { panel.orderOut(nil) } else { panel.orderFrontRegardless() } }
    private func fitWidth() {
        guard model.autoWidth, let panel, let screen = panel.screen ?? NSScreen.main else { return }
        var frame = panel.frame
        let bounds = screen.visibleFrame.insetBy(dx: 16, dy: 16)
        let topLeft = NSPoint(x: frame.minX, y: frame.maxY)
        frame.size.width = OverlayLayout.width(answer: model.answer, tips: model.conversationTips,
                                               fontSize: model.fontSize, available: screen.visibleFrame.width)
        let questionLines = max(1, Int(ceil(Double(model.conversationQuestion.count) / 62.0)))
        let answerLines = max(1, Int(ceil(Double(model.conversationTips.count) / 68.0)))
        let baseHeight = model.mode.isJobInterview ? 420.0 : 620.0
        let desiredHeight = baseHeight + Double(questionLines * 17) + Double(min(answerLines, 10) * 10)
        frame.size.height = min(bounds.height, max(520, desiredHeight))
        // Keep the user's top-left anchor fixed; automatic resizing grows down and right.
        frame.origin = NSPoint(x: topLeft.x, y: topLeft.y - frame.height)
        panel.setFrame(frame, display: true)
    }
    @objc private func capture() { model.solve(capture: true) }
    @objc private func audio() { model.toggleAudio() }
    @objc private func directAsk() {
        model.toggleDirectAsk()
        panel.orderFrontRegardless()
    }
    @objc private func panic() {
        model.cancel()
        model.stopDirectAsk(resumeAutomatic: false)
        if model.listening || model.audioStarting { model.toggleAudio() }
        panel.orderOut(nil); settings?.orderOut(nil)
    }
    @objc private func quit() { NSApp.terminate(nil) }
    @objc private func openSettings() {
        if settings == nil {
            let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 634, height: 594),
                                  styleMask: [.titled, .closable], backing: .buffered, defer: false)
            window.title = "ICRIP Settings"; window.isReleasedWhenClosed = false
            window.sharingType = .none
            window.contentView = NSHostingView(rootView: SettingsView(app: model))
            window.center(); settings = window
        }
        NSApp.activate(ignoringOtherApps: true)
        settings?.makeKeyAndOrderFront(nil)
    }
    private func action(_ id: UInt32) {
        switch id {
        case 1: toggle()
        case 2: capture()
        case 3: audio()
        case 4: model.toggleClickThrough?()
        case 5...8:
            var point = panel.frame.origin
            if id == 5 { point.x -= 30 }; if id == 6 { point.x += 30 }
            if id == 7 { point.y += 30 }; if id == 8 { point.y -= 30 }
            let proposed = NSRect(origin: point, size: panel.frame.size)
            if NSScreen.screens.contains(where: { $0.visibleFrame.intersection(proposed).width > 80 && $0.visibleFrame.intersection(proposed).height > 80 }) {
                let oldScreen = panel.screen
                panel.setFrameOrigin(point)
                if oldScreen != panel.screen { fitWidth() }
            }
        case 9: openSettings()
        case 10: panic()
        case 11: model.scrolling.scroll(direction: -1)
        case 12: model.scrolling.scroll(direction: 1)
        case 13: model.scrolling.scroll(direction: -1, conversation: true)
        case 14: model.scrolling.scroll(direction: 1, conversation: true)
        case 15: directAsk()
        default: break
        }
    }
}
