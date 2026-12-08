import Foundation
import Vision
import ImageIO
import CoreText

/// Extract screen text locally so screenshots never need to leave ICRIP.
enum ScreenText {
    @MainActor private static var preparation: Task<Void, Never>?
    @MainActor static func prepare() -> Task<Void, Never> {
        if let preparation { return preparation }
        let task = Task.detached {
            guard let context = CGContext(data: nil, width: 300, height: 80, bitsPerComponent: 8, bytesPerRow: 1200,
                space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return }
            context.setFillColor(CGColor(gray: 1, alpha: 1)); context.fill(CGRect(x: 0, y: 0, width: 300, height: 80))
            context.textPosition = CGPoint(x: 20, y: 30)
            let font = CTFontCreateWithName("Helvetica" as CFString, 24, nil)
            let line = CTLineCreateWithAttributedString(NSAttributedString(string: "ICRIP", attributes: [NSAttributedString.Key(kCTFontAttributeName as String): font]) as CFAttributedString)
            CTLineDraw(line, context)
            guard let image = context.makeImage() else { return }
            let request = VNRecognizeTextRequest(); request.recognitionLevel = .accurate
            try? VNImageRequestHandler(cgImage: image).perform([request])
        }
        preparation = task
        return task
    }

    static func read(_ image: Data) throws -> String {
        let request = VNRecognizeTextRequest()
        request.recognitionLevel = .accurate
        request.usesLanguageCorrection = false
        try VNImageRequestHandler(data: image).perform([request])
        return (request.results ?? []).compactMap { result in
            guard let candidate = result.topCandidates(1).first, candidate.confidence >= 0.3 else { return nil }
            return candidate.string
        }.joined(separator: "\n")
    }
}
