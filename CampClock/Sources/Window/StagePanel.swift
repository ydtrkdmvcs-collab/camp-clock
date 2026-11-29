import AppKit

/// 테두리·제목 막대 없는 무대 창. 눌러도 앱이 앞으로 나오거나 다른 앱의 포커스를 빼앗지 않는다.
/// 이동·크기 조절은 StageInteractionView가 직접 한다.
final class StagePanel: NSPanel {
    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }

    init(frame: CGRect) {
        super.init(contentRect: frame, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        backgroundColor = .clear
        isOpaque = false
        isMovable = false
        hidesOnDeactivate = false
        isReleasedWhenClosed = false
        isExcludedFromWindowsMenu = true
        acceptsMouseMovedEvents = true
        animationBehavior = .none
        title = "Camp Clock"
    }

    func apply(_ appearance: WindowAppearance) {
        level = NSWindow.Level(rawValue: appearance.level)
        collectionBehavior = appearance.collectionBehavior
        hasShadow = appearance.hasShadow
        ignoresMouseEvents = appearance.ignoresMouseEvents
        invalidateShadow()
    }
}
