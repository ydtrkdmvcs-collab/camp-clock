import AppKit
import Testing
@testable import CampClock

@Suite("창 모드")
struct WindowAppearanceTests {
    @Test("바탕화면 모드는 바탕화면 아이콘 바로 위 층에 그림자 없이 붙박인다")
    func desktop() {
        let a = WindowAppearance.make(mode: .desktop, locked: false)
        #expect(a.level == Int(CGWindowLevelForKey(.desktopIconWindow)) + 1)
        #expect(a.collectionBehavior.contains(.canJoinAllSpaces))
        #expect(a.collectionBehavior.contains(.stationary))
        #expect(!a.hasShadow)
        #expect(!a.ignoresMouseEvents)
    }

    @Test("항상 위 모드는 일반 창 위에 그림자와 함께 뜨고 전체 화면 앱 위에는 뜨지 않는다")
    func onTop() {
        let a = WindowAppearance.make(mode: .onTop, locked: false)
        #expect(a.level == NSWindow.Level.floating.rawValue)
        #expect(a.collectionBehavior.contains(.canJoinAllSpaces))
        #expect(!a.collectionBehavior.contains(.fullScreenAuxiliary))
        #expect(a.hasShadow)
    }

    @Test("위치 잠금은 두 모드 모두에서 클릭을 통과시킨다", arguments: [WindowMode.desktop, .onTop])
    func locked(mode: WindowMode) {
        #expect(WindowAppearance.make(mode: mode, locked: true).ignoresMouseEvents)
    }
}

@Suite("애니메이션 정지")
struct AnimationGateTests {
    @Test("보이고, 잠기지 않고, 디스플레이가 깨어 있을 때만 움직인다")
    func paused() {
        #expect(!AnimationGate(isVisible: true, isScreenLocked: false, areDisplaysAsleep: false).isPaused)
        #expect(AnimationGate(isVisible: false, isScreenLocked: false, areDisplaysAsleep: false).isPaused)
        #expect(AnimationGate(isVisible: true, isScreenLocked: true, areDisplaysAsleep: false).isPaused)
        #expect(AnimationGate(isVisible: true, isScreenLocked: false, areDisplaysAsleep: true).isPaused)
    }
}
