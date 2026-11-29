import CoreGraphics

/// 테두리 없는 창의 가장자리 크기 조절. 비율을 지키며 잡은 가장자리의 반대편을 고정한다.
/// 좌표는 AppKit 기준(아래가 y=0)이다.
enum ResizeGeometry {
    struct Edges: OptionSet, Hashable, Sendable {
        let rawValue: Int
        static let left = Edges(rawValue: 1 << 0)
        static let right = Edges(rawValue: 1 << 1)
        static let top = Edges(rawValue: 1 << 2)
        static let bottom = Edges(rawValue: 1 << 3)
    }

    /// 가장자리로 치는 두께(pt). 1배(높이 48pt)에서도 가운데에 끌어 옮길 자리가 남는다.
    static let edgeThickness: CGFloat = 6

    static func edges(at point: CGPoint, in bounds: CGRect) -> Edges {
        var edges: Edges = []
        if point.x <= bounds.minX + edgeThickness { edges.insert(.left) }
        if point.x >= bounds.maxX - edgeThickness { edges.insert(.right) }
        if point.y <= bounds.minY + edgeThickness { edges.insert(.bottom) }
        if point.y >= bounds.maxY - edgeThickness { edges.insert(.top) }
        return edges
    }

    /// delta는 마우스를 누른 뒤 움직인 거리(화면 좌표)다.
    static func resized(_ start: CGRect, edges: Edges, delta: CGVector, maxWidth: CGFloat) -> CGRect {
        var fromX: CGFloat = 0
        if edges.contains(.right) { fromX = delta.dx }
        if edges.contains(.left) { fromX = -delta.dx }
        var fromY: CGFloat = 0
        if edges.contains(.top) { fromY = delta.dy * StageGeometry.aspect }
        if edges.contains(.bottom) { fromY = -delta.dy * StageGeometry.aspect }
        let change = abs(fromX) >= abs(fromY) ? fromX : fromY

        let width = StageGeometry.clampedWidth(start.width + change, maxWidth: maxWidth)
        let size = StageGeometry.size(forWidth: width)
        let x = edges.contains(.left) ? start.maxX - size.width : start.minX
        let y = edges.contains(.bottom) ? start.maxY - size.height : start.minY
        return CGRect(x: x, y: y, width: size.width, height: size.height)
    }
}
