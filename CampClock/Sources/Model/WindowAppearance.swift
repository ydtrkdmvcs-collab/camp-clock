import AppKit

/// 바탕화면 모드: 바탕화면 아이콘 바로 위 층에 붙박여 다른 창에 가려진다.
/// 항상 위 모드: 모든 일반 창 위에 뜬다. 전체 화면 앱 위에는 뜨지 않는다.
enum WindowMode: String, Sendable {
    case desktop
    case onTop
}

struct WindowAppearance: Equatable {
    var level: Int
    var collectionBehavior: NSWindow.CollectionBehavior
    var hasShadow: Bool
    /// 위치 잠금: 클릭이 창을 통과해 아래로 간다
    var ignoresMouseEvents: Bool

    static func make(mode: WindowMode, locked: Bool) -> WindowAppearance {
        let behavior: NSWindow.CollectionBehavior = [.canJoinAllSpaces, .stationary, .ignoresCycle]
        switch mode {
        case .desktop:
            return WindowAppearance(
                level: Int(CGWindowLevelForKey(.desktopIconWindow)) + 1,
                collectionBehavior: behavior,
                hasShadow: false,
                ignoresMouseEvents: locked
            )
        case .onTop:
            return WindowAppearance(
                level: NSWindow.Level.floating.rawValue,
                collectionBehavior: behavior,
                hasShadow: true,
                ignoresMouseEvents: locked
            )
        }
    }
}

/// 보이지 않거나 화면이 잠겼거나 디스플레이가 잠들면 애니메이션을 멈춘다.
struct AnimationGate: Equatable {
    var isVisible: Bool
    var isScreenLocked: Bool
    var areDisplaysAsleep: Bool

    var isPaused: Bool { !isVisible || isScreenLocked || areDisplaysAsleep }
}
