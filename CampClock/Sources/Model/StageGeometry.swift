import CoreGraphics

/// 무대 크기. 무대는 항상 기준 크기로 배치하고 창 너비에 맞춰 통째로 확대한다.
enum StageGeometry {
    /// 패널 무대와 같은 1배 크기(pt). 풍경 그림(594×96 px)의 절반이다.
    static let baseSize = CGSize(width: 297, height: 48)
    /// 풍경 그림의 가로:세로. 창은 이 비율을 벗어나지 않는다.
    static let aspect: CGFloat = 594.0 / 96.0
    static let presetScales: [CGFloat] = [1, 2, 3]
    static let defaultScale: CGFloat = 2

    static func size(scale: CGFloat) -> CGSize {
        size(forWidth: baseSize.width * scale)
    }

    static func size(forWidth width: CGFloat) -> CGSize {
        CGSize(width: width, height: width / aspect)
    }

    static func zoom(forWidth width: CGFloat) -> CGFloat {
        width / baseSize.width
    }

    /// 캔버스 해상도 배율 = 화면 배율 × 확대 배율
    static func pixelRatio(forWidth width: CGFloat, backingScale: CGFloat) -> CGFloat {
        zoom(forWidth: width) * backingScale
    }

    static func clampedWidth(_ width: CGFloat, maxWidth: CGFloat) -> CGFloat {
        max(baseSize.width, min(width, maxWidth))
    }
}
