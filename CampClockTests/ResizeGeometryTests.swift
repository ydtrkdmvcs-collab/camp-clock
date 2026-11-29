import CoreGraphics
import Testing
@testable import CampClock

@Suite("가장자리 크기 조절")
struct ResizeGeometryTests {
    let bounds = CGRect(x: 0, y: 0, width: 594, height: 96)

    @Test("가장자리 6pt 안을 누르면 그 가장자리를 잡는다")
    func edgesAtPoint() {
        #expect(ResizeGeometry.edges(at: CGPoint(x: 590, y: 50), in: bounds) == [.right])
        #expect(ResizeGeometry.edges(at: CGPoint(x: 2, y: 50), in: bounds) == [.left])
        #expect(ResizeGeometry.edges(at: CGPoint(x: 300, y: 94), in: bounds) == [.top])
        #expect(ResizeGeometry.edges(at: CGPoint(x: 300, y: 1), in: bounds) == [.bottom])
        #expect(ResizeGeometry.edges(at: CGPoint(x: 592, y: 2), in: bounds) == [.right, .bottom])
        #expect(ResizeGeometry.edges(at: CGPoint(x: 300, y: 50), in: bounds).isEmpty)
    }

    let start = CGRect(x: 100, y: 100, width: 594, height: 96)

    @Test("오른쪽을 끌면 왼쪽 아래를 고정하고 비율대로 커진다")
    func dragRight() {
        let r = ResizeGeometry.resized(start, edges: [.right], delta: CGVector(dx: 297, dy: 0), maxWidth: 2000)
        #expect(r == CGRect(x: 100, y: 100, width: 891, height: 144))
    }

    @Test("왼쪽을 끌면 오른쪽 아래를 고정한다")
    func dragLeft() {
        let r = ResizeGeometry.resized(start, edges: [.left], delta: CGVector(dx: -297, dy: 0), maxWidth: 2000)
        #expect(r.maxX == start.maxX)
        #expect(r.minY == start.minY)
        #expect(r.width == 891)
    }

    @Test("아래를 끌면 위를 고정하고 높이에서 너비를 정한다")
    func dragBottom() {
        let r = ResizeGeometry.resized(start, edges: [.bottom], delta: CGVector(dx: 0, dy: -48), maxWidth: 2000)
        #expect(r.maxY == start.maxY)
        #expect(r.minX == start.minX)
        #expect(r.size == CGSize(width: 891, height: 144))
    }

    @Test("모서리는 더 크게 움직인 쪽을 따른다")
    func dragCorner() {
        let r = ResizeGeometry.resized(start, edges: [.right, .top], delta: CGVector(dx: 30, dy: 48), maxWidth: 2000)
        #expect(r.size == CGSize(width: 891, height: 144))
        #expect(r.origin == start.origin)
    }

    @Test("기준 크기보다 작게, 최대 너비보다 크게 만들 수 없다")
    func clamps() {
        let small = ResizeGeometry.resized(start, edges: [.right], delta: CGVector(dx: -1000, dy: 0), maxWidth: 2000)
        #expect(small.size == StageGeometry.baseSize)
        let big = ResizeGeometry.resized(start, edges: [.right], delta: CGVector(dx: 5000, dy: 0), maxWidth: 1200)
        #expect(big.width == 1200)
    }
}
