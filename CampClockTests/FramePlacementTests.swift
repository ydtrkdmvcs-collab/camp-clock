import CoreGraphics
import Testing
@testable import CampClock

@Suite("창 위치")
struct FramePlacementTests {
    // 화면 좌표: 아래가 y=0. visibleFrame은 메뉴 막대·Dock을 뺀 영역이다.
    let main = CGRect(x: 0, y: 80, width: 1512, height: 870)
    let side = CGRect(x: 1512, y: 0, width: 1920, height: 1050)

    @Test("처음에는 주 모니터 오른쪽 아래(Dock 위)에 2배 크기로 뜬다")
    func defaultFrame() {
        let frame = FramePlacement.defaultFrame(in: main)
        #expect(frame.size == CGSize(width: 594, height: 96))
        #expect(frame.maxX == main.maxX - FramePlacement.margin)
        #expect(frame.minY == main.minY + FramePlacement.margin)
    }

    @Test("화면 안에 있는 저장된 위치는 그대로 쓴다")
    func keepsFrameInside() {
        let saved = CGRect(x: 1700, y: 300, width: 891, height: 144)
        #expect(FramePlacement.fit(saved, screens: [main, side], main: main) == saved)
    }

    @Test("화면 밖으로 삐져나간 창은 가장 많이 겹친 화면 안으로 들인다")
    func pullsBackInside() {
        let saved = CGRect(x: 1300, y: 60, width: 594, height: 96)
        let fitted = FramePlacement.fit(saved, screens: [main], main: main)
        #expect(fitted.size == saved.size)
        #expect(fitted.maxX == main.maxX)
        #expect(fitted.minY == main.minY)
    }

    @Test("저장한 모니터가 빠졌으면 주 모니터 기본 자리로 옮긴다")
    func disconnectedScreen() {
        let saved = CGRect(x: 2000, y: 300, width: 594, height: 96)
        #expect(FramePlacement.fit(saved, screens: [main], main: main) == FramePlacement.defaultFrame(in: main))
    }

    @Test("화면보다 넓은 창은 비율을 지켜 화면 너비로 줄인다")
    func shrinksToScreen() {
        let saved = CGRect(x: 0, y: 100, width: 2000, height: 2000 / StageGeometry.aspect)
        let fitted = FramePlacement.fit(saved, screens: [main], main: main)
        #expect(fitted.width == main.width)
        #expect(fitted.height == main.width / StageGeometry.aspect)
        #expect(main.contains(fitted))
    }

    @Test("크기 프리셋은 왼쪽 아래를 기준으로 바꾸고 화면 안으로 들인다")
    func applyPreset() {
        let current = FramePlacement.defaultFrame(in: main)
        let resized = FramePlacement.resize(current, toScale: 3, screens: [main], main: main)
        #expect(resized.size == CGSize(width: 891, height: 144))
        #expect(main.contains(resized))
    }
}
