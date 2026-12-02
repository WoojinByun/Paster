import AppKit
import SwiftUI

/// 마우스 추적 오버레이. 클릭은 아래 뷰로 그대로 보낸다 (hitTest 가 nil).
///
/// SwiftUI 의 onHover 와 달리 `onMove` 는 마우스를 실제로 움직였을 때만 불린다.
/// 키보드로 목록이 스크롤되거나 새 항목이 들어와 행이 멈춘 포인터 밑으로 지나가도 불리지 않는다.
/// 패널은 앱을 활성화하지 않으므로 `.activeAlways` 로 추적한다.
struct MouseTracker: NSViewRepresentable {
    var onMove: (() -> Void)?
    var onHoverChange: ((Bool) -> Void)?

    init(onMove: (() -> Void)? = nil, onHoverChange: ((Bool) -> Void)? = nil) {
        self.onMove = onMove
        self.onHoverChange = onHoverChange
    }

    func makeNSView(context: Context) -> TrackingView {
        let view = TrackingView()
        view.onMove = onMove
        view.onHoverChange = onHoverChange
        return view
    }

    func updateNSView(_ view: TrackingView, context: Context) {
        // 행 위치(index) 가 바뀌어도 최신 클로저를 쓰게 한다
        view.onMove = onMove
        view.onHoverChange = onHoverChange
    }

    final class TrackingView: NSView {
        var onMove: (() -> Void)?
        var onHoverChange: ((Bool) -> Void)?
        private var trackingArea: NSTrackingArea?

        override func updateTrackingAreas() {
            super.updateTrackingAreas()
            // .inVisibleRect 라 크기 · 스크롤이 바뀌어도 다시 만들 필요가 없다
            guard trackingArea == nil else { return }
            let area = NSTrackingArea(
                rect: .zero,
                options: [.mouseEnteredAndExited, .mouseMoved, .activeAlways, .inVisibleRect],
                owner: self
            )
            addTrackingArea(area)
            trackingArea = area
        }

        override func hitTest(_ point: NSPoint) -> NSView? { nil }

        override func mouseMoved(with event: NSEvent) {
            onMove?()
        }

        override func mouseEntered(with event: NSEvent) {
            onHoverChange?(true)
        }

        override func mouseExited(with event: NSEvent) {
            onHoverChange?(false)
        }
    }
}
