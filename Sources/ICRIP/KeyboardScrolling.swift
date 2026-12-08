import AppKit
import SwiftUI
import ICRIPCore

@MainActor final class KeyboardScrolling {
    weak var main: NSScrollView?
    weak var tips: NSScrollView?

    func scroll(direction: Int, conversation: Bool = false) {
        guard let scroll = conversation ? tips : main, let document = scroll.documentView else { return }
        let clip = scroll.contentView
        let y = OverlayLayout.scrollY(current: clip.bounds.minY, document: document.frame.height,
                                      viewport: clip.bounds.height, direction: direction, flipped: document.isFlipped)
        clip.scroll(to: NSPoint(x: clip.bounds.minX, y: y))
        scroll.reflectScrolledClipView(clip)
    }
}

/// Own the native scroll view instead of depending on SwiftUI's private view hierarchy.
struct KeyboardScrollView<Content: View>: NSViewRepresentable {
    let scrolling: KeyboardScrolling
    let conversation: Bool
    let onHeight: ((CGFloat) -> Void)?
    let content: Content
    init(scrolling: KeyboardScrolling, conversation: Bool = false, onHeight: ((CGFloat) -> Void)? = nil,
         @ViewBuilder content: () -> Content) {
        self.scrolling = scrolling; self.conversation = conversation; self.onHeight = onHeight; self.content = content()
    }
    func makeNSView(context: Context) -> HostedScrollView { HostedScrollView() }
    func updateNSView(_ view: HostedScrollView, context: Context) {
        if conversation { scrolling.tips = view } else { scrolling.main = view }
        view.onHeight = onHeight
        view.render = { width in AnyView(content.frame(width: width, alignment: .leading).fixedSize(horizontal: false, vertical: true).preferredColorScheme(.dark)) }
        view.updateDocument(force: true)
    }
}

final class HostedScrollView: NSScrollView {
    var render: ((CGFloat) -> AnyView)?
    var onHeight: ((CGFloat) -> Void)?
    private let host = NSHostingView(rootView: AnyView(EmptyView()))
    private var lastWidth: CGFloat = -1
    private var lastHeight: CGFloat = -1
    private var updating = false

    init() {
        super.init(frame: .zero)
        drawsBackground = false; borderType = .noBorder
        hasVerticalScroller = true; hasHorizontalScroller = false
        autohidesScrollers = true; scrollerStyle = .overlay
        host.sizingOptions = [.intrinsicContentSize]
        host.isFlipped = true
        documentView = host
    }
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }
    override func layout() { super.layout(); updateDocument(force: false) }

    func updateDocument(force: Bool) {
        guard !updating, let render else { return }
        let width = max(1, contentView.bounds.width)
        guard force || abs(width - lastWidth) > 0.5 else { return }
        updating = true
        defer { updating = false }
        lastWidth = width
        host.rootView = render(width)
        host.frame.size.width = width
        let height = ceil(host.fittingSize.height)
        host.setFrameSize(NSSize(width: width, height: height))
        let origin = contentView.bounds.origin
        contentView.scroll(to: NSPoint(x: 0, y: min(max(0, origin.y), max(0, height - contentView.bounds.height))))
        reflectScrolledClipView(contentView)
        if abs(height - lastHeight) > 0.5 {
            lastHeight = height
            let notify = onHeight
            DispatchQueue.main.async { notify?(height) }
        }
    }
}
