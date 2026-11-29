import CoreGraphics
import Testing
@testable import CampClock

@Suite("무대 크기")
struct StageGeometryTests {
    @Test("기준 크기는 패널 무대와 같은 297×48이고 풍경 그림 비율을 따른다")
    func baseSize() {
        #expect(StageGeometry.baseSize == CGSize(width: 297, height: 48))
        let expected: CGFloat = 594.0 / 96.0
        #expect(StageGeometry.aspect == expected)
    }

    @Test("배율 프리셋은 기준 크기를 똑같이 키운다", arguments: [(1.0, 297.0, 48.0), (2.0, 594.0, 96.0), (3.0, 891.0, 144.0)])
    func presetSize(scale: Double, width: Double, height: Double) {
        #expect(StageGeometry.size(scale: scale) == CGSize(width: width, height: height))
    }

    @Test("너비가 정해지면 높이는 비율로 정해진다")
    func sizeForWidth() {
        #expect(StageGeometry.size(forWidth: 445.5) == CGSize(width: 445.5, height: 72))
    }

    @Test("확대 배율은 창 너비 ÷ 기준 너비")
    func zoom() {
        #expect(StageGeometry.zoom(forWidth: 594) == 2)
        #expect(StageGeometry.zoom(forWidth: 297) == 1)
    }

    @Test("캔버스 해상도 배율은 화면 배율 × 확대 배율")
    func pixelRatio() {
        #expect(StageGeometry.pixelRatio(forWidth: 594, backingScale: 2) == 4)
    }

    @Test("너비는 기준 너비보다 작아지지 않고 화면 너비를 넘지 않는다")
    func clampWidth() {
        #expect(StageGeometry.clampedWidth(100, maxWidth: 1000) == 297)
        #expect(StageGeometry.clampedWidth(1500, maxWidth: 1000) == 1000)
        #expect(StageGeometry.clampedWidth(500, maxWidth: 1000) == 500)
    }
}
