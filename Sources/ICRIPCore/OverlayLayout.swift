import AppKit

public enum OverlayLayout {
    /// Prose wraps at a comfortable width. Code grows the panel until the display limit,
    /// then also wraps; no answer requires horizontal scrolling.
    public static func width(answer: String, tips: String, fontSize: Double, available: Double) -> Double {
        let maximum = max(1, available - 32)
        var desired = 520.0
        for (index, block) in answer.components(separatedBy: "```").enumerated() {
            if index % 2 == 1 {
                let font = NSFont.monospacedSystemFont(ofSize: fontSize - 1, weight: .regular)
                for line in block.components(separatedBy: "\n").dropFirst() {
                    let expanded = line.replacingOccurrences(of: "\t", with: "    ")
                    desired = max(desired, (expanded as NSString).size(withAttributes: [.font: font]).width + 92)
                }
            } else {
                desired = max(desired, proseWidth(block, fontSize: fontSize))
            }
        }
        desired = max(desired, proseWidth(tips, fontSize: fontSize))
        return min(maximum, ceil(desired))
    }

    private static func proseWidth(_ text: String, fontSize: Double) -> Double {
        let font = NSFont.systemFont(ofSize: fontSize)
        let measured = text.components(separatedBy: "\n").map { ($0 as NSString).size(withAttributes: [.font: font]).width }.max() ?? 0
        return min(760, measured + 56)
    }

    public static func scrollY(current: Double, document: Double, viewport: Double, direction: Int, flipped: Bool) -> Double {
        let delta = max(80, viewport * 0.7) * Double(direction) * (flipped ? 1 : -1)
        return min(max(0, document - viewport), max(0, current + delta))
    }
}
