import AppKit
import SwiftUI

/// Lets a horizontal ScrollView also scroll with up/down movement: a mouse wheel, or an
/// up/down swipe on a trackpad or Magic Mouse. Sideways swipes already work natively.
/// Put it in the background of the ScrollView's content.
struct HorizontalWheelScroll: NSViewRepresentable {
    func makeNSView(context: Context) -> WheelView { WheelView() }
    func updateNSView(_ nsView: WheelView, context: Context) {}

    final class WheelView: NSView {
        private var monitor: Any?

        override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            if let monitor { NSEvent.removeMonitor(monitor) }
            monitor = nil
            guard window != nil else { return }
            monitor = NSEvent.addLocalMonitorForEvents(matching: .scrollWheel) { [weak self] event in
                self?.handle(event) ?? event
            }
        }

        override func hitTest(_ point: NSPoint) -> NSView? { nil }

        private func handle(_ event: NSEvent) -> NSEvent? {
            guard let sv = enclosingScrollView, let window, event.window === window else { return event }
            let p = sv.convert(event.locationInWindow, from: nil)
            guard sv.bounds.contains(p), abs(event.scrollingDeltaY) > abs(event.scrollingDeltaX) else { return event }
            let clip = sv.contentView
            let docWidth = sv.documentView?.frame.width ?? 0
            let maxX = max(0, docWidth - clip.bounds.width)
            guard maxX > 0 else { return event }
            let factor: CGFloat = event.hasPreciseScrollingDeltas ? 1 : 12
            var origin = clip.bounds.origin
            origin.x = min(max(origin.x - event.scrollingDeltaY * factor, 0), maxX)
            clip.scroll(to: origin)
            sv.reflectScrolledClipView(clip)
            return nil
        }

        deinit { if let monitor { NSEvent.removeMonitor(monitor) } }
    }
}
