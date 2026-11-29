import AppKit

/// 무대 위를 덮는 투명한 층. 마우스는 모두 여기서 받는다.
/// - 가장자리를 끌면 비율을 지키며 크기를 바꾼다.
/// - 안쪽을 3pt 넘게 끌면 창을 옮긴다.
/// - 그보다 짧은 클릭은 무대에 탭으로 넘긴다(다솜 점프).
final class StageInteractionView: NSView {
    /// 탭 위치(무대 왼쪽 위 기준 pt)
    var onTap: ((CGPoint) -> Void)?
    /// 끌어 옮기거나 크기를 바꾸는 중 창 프레임
    var onFrameChange: ((CGRect) -> Void)?
    /// 끌기가 끝났을 때(저장 시점)
    var onFrameCommit: (() -> Void)?
    /// 크기를 바꿀 때 넘을 수 없는 너비(창이 있는 화면 너비)
    var maxWidth: () -> CGFloat = { .greatestFiniteMagnitude }

    private enum Gesture {
        case pending(startMouse: CGPoint, startFrame: CGRect, localPoint: CGPoint)
        case moving(startMouse: CGPoint, startFrame: CGRect)
        case resizing(edges: ResizeGeometry.Edges, startMouse: CGPoint, startFrame: CGRect)
    }

    private static let dragThreshold: CGFloat = 3
    private var gesture: Gesture?
    private var trackingArea: NSTrackingArea?

    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
    override var isFlipped: Bool { false }

    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        if let trackingArea { removeTrackingArea(trackingArea) }
        let area = NSTrackingArea(
            rect: .zero,
            options: [.mouseMoved, .mouseEnteredAndExited, .cursorUpdate, .activeAlways, .inVisibleRect],
            owner: self
        )
        addTrackingArea(area)
        trackingArea = area
    }

    override func mouseMoved(with event: NSEvent) {
        guard gesture == nil else { return }
        hoverCursor(event).set()
    }

    override func mouseEntered(with event: NSEvent) {
        if gesture == nil { hoverCursor(event).set() }
    }

    override func cursorUpdate(with event: NSEvent) {
        if gesture == nil { hoverCursor(event).set() }
    }

    private func hoverCursor(_ event: NSEvent) -> NSCursor {
        cursor(for: ResizeGeometry.edges(at: convert(event.locationInWindow, from: nil), in: bounds))
    }

    override func mouseExited(with event: NSEvent) {
        if gesture == nil { NSCursor.arrow.set() }
    }

    override func mouseDown(with event: NSEvent) {
        guard let window else { return }
        let local = convert(event.locationInWindow, from: nil)
        let mouse = NSEvent.mouseLocation
        let edges = ResizeGeometry.edges(at: local, in: bounds)
        gesture = edges.isEmpty
            ? .pending(startMouse: mouse, startFrame: window.frame, localPoint: local)
            : .resizing(edges: edges, startMouse: mouse, startFrame: window.frame)
        if !edges.isEmpty { cursor(for: edges).set() }
    }

    override func mouseDragged(with event: NSEvent) {
        let mouse = NSEvent.mouseLocation
        switch gesture {
        case let .pending(startMouse, startFrame, _):
            if hypot(mouse.x - startMouse.x, mouse.y - startMouse.y) >= Self.dragThreshold {
                gesture = .moving(startMouse: startMouse, startFrame: startFrame)
                NSCursor.closedHand.set()
                mouseDragged(with: event)
            }
        case let .moving(startMouse, startFrame):
            NSCursor.closedHand.set()
            let origin = CGPoint(x: startFrame.minX + mouse.x - startMouse.x, y: startFrame.minY + mouse.y - startMouse.y)
            onFrameChange?(CGRect(origin: origin, size: startFrame.size))
        case let .resizing(edges, startMouse, startFrame):
            cursor(for: edges).set()  // 크기가 바뀌는 동안 다른 뷰가 커서를 되돌려도 다시 잡는다
            let delta = CGVector(dx: mouse.x - startMouse.x, dy: mouse.y - startMouse.y)
            onFrameChange?(ResizeGeometry.resized(startFrame, edges: edges, delta: delta, maxWidth: maxWidth()))
        case nil:
            break
        }
    }

    override func mouseUp(with event: NSEvent) {
        defer { gesture = nil }
        switch gesture {
        case let .pending(_, _, local):
            onTap?(CGPoint(x: local.x, y: bounds.height - local.y))
        case .moving, .resizing:
            onFrameCommit?()
            cursor(for: ResizeGeometry.edges(at: convert(event.locationInWindow, from: nil), in: bounds)).set()
        case nil:
            break
        }
    }

    private func cursor(for edges: ResizeGeometry.Edges) -> NSCursor {
        if edges.isEmpty { return .arrow }
        let horizontal = edges.contains(.left) || edges.contains(.right)
        let vertical = edges.contains(.top) || edges.contains(.bottom)
        if horizontal && vertical {
            if #available(macOS 15.0, *) {
                return .frameResize(position: Self.cornerPosition(edges), directions: .all)
            }
            return .crosshair
        }
        return horizontal ? .resizeLeftRight : .resizeUpDown
    }

    @available(macOS 15.0, *)
    private static func cornerPosition(_ edges: ResizeGeometry.Edges) -> NSCursor.FrameResizePosition {
        switch (edges.contains(.top), edges.contains(.left)) {
        case (true, true): .topLeft
        case (true, false): .topRight
        case (false, true): .bottomLeft
        case (false, false): .bottomRight
        }
    }
}
