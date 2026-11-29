import AppKit
import WebKit

/// 무대를 그리기만 하는 웹 화면. 마우스는 위에 덮인 StageInteractionView가 모두 받는다.
/// WKWebView는 자기 tracking area로 마우스 이동을 받아 커서를 화살표로 되돌리므로
/// 그 이벤트를 무시해 크기 조절 커서와 다투지 않게 한다.
final class StageWebView: WKWebView {
    override func hitTest(_ point: NSPoint) -> NSView? { nil }
    override func mouseMoved(with event: NSEvent) {}
    override func mouseEntered(with event: NSEvent) {}
    override func mouseExited(with event: NSEvent) {}
    override func cursorUpdate(with event: NSEvent) {}
    override func scrollWheel(with event: NSEvent) {}
}
