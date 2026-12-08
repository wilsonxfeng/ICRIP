import AppKit
import ScreenCaptureKit
import ICRIPCore

@MainActor enum CaptureService {
    static func content() async throws -> SCShareableContent {
        // The operation we actually use is authoritative. A legacy CoreGraphics
        // preflight result must not prevent ScreenCaptureKit from checking access.
        do {
            return try await SCShareableContent.excludingDesktopWindows(false, onScreenWindowsOnly: true)
        } catch {
            let native = error as NSError
            if native.domain == SCStreamErrorDomain && native.code == SCStreamError.Code.userDeclined.rawValue {
                throw ICRIPError.message("macOS denied screen access. Open Settings → Privacy & Security → Screen & System Audio Recording. If ICRIP is already enabled, remove its old entry with −, add /Applications/ICRIP.app with +, enable it, then quit and reopen ICRIP. An older build's permission may belong to a different signature.")
            }
            // Connection/display failures are not permission denials.
            throw error
        }
    }

    static func openPrivacySettings() {
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_ScreenCapture") {
            NSWorkspace.shared.open(url)
        }
    }

    static func display(in content: SCShareableContent) throws -> SCDisplay {
        let point = NSEvent.mouseLocation
        let screen = NSScreen.screens.first { $0.frame.contains(point) } ?? NSScreen.main
        let id = (screen?.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber)?.uint32Value
        guard let display = content.displays.first(where: { $0.displayID == id }) ?? content.displays.first else {
            throw ICRIPError.message("No display is available.")
        }
        return display
    }

    static func screenshot() async throws -> Data {
        let available = try await content()
        let display = try display(in: available)
        let ownApps = available.applications.filter { $0.processID == ProcessInfo.processInfo.processIdentifier }
        // This only excludes ICRIP from ICRIP's own capture, not a meeting provider's capture.
        let filter = SCContentFilter(display: display, excludingApplications: ownApps, exceptingWindows: [])
        let config = SCStreamConfiguration()
        let scale = min(2.0, 2400.0 / Double(display.width))
        config.width = Int(Double(display.width) * scale)
        config.height = Int(Double(display.height) * scale)
        config.showsCursor = false
        let image = try await SCScreenshotManager.captureImage(contentFilter: filter, configuration: config)
        guard let data = NSBitmapImageRep(cgImage: image).representation(using: .png, properties: [:]) else {
            throw ICRIPError.message("Unable to encode the screenshot.")
        }
        return data
    }
}
