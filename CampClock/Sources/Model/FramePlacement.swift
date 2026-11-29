import CoreGraphics

/// 창 자리 정하기. 화면 사각형은 모두 visibleFrame(메뉴 막대·Dock 제외, 아래가 y=0)이다.
enum FramePlacement {
    static let margin: CGFloat = 20

    /// 처음 자리: 주 모니터 오른쪽 아래(Dock 위), 2배 크기
    static func defaultFrame(in screen: CGRect) -> CGRect {
        let width = StageGeometry.clampedWidth(
            StageGeometry.size(scale: StageGeometry.defaultScale).width,
            maxWidth: screen.width - margin * 2
        )
        let size = StageGeometry.size(forWidth: width)
        return CGRect(
            x: screen.maxX - margin - size.width,
            y: screen.minY + margin,
            width: size.width,
            height: size.height
        )
    }

    /// 저장된 자리를 지금 화면에 맞춘다. 어느 화면과도 겹치지 않으면(모니터가 빠짐) 주 모니터 기본 자리로 옮긴다.
    static func fit(_ frame: CGRect, screens: [CGRect], main: CGRect) -> CGRect {
        guard let screen = bestScreen(for: frame, in: screens) else {
            return defaultFrame(in: main)
        }
        let width = StageGeometry.clampedWidth(frame.width, maxWidth: screen.width)
        let size = StageGeometry.size(forWidth: width)
        let x = min(max(frame.minX, screen.minX), screen.maxX - size.width)
        let y = min(max(frame.minY, screen.minY), screen.maxY - size.height)
        return CGRect(x: x, y: y, width: size.width, height: size.height)
    }

    /// 크기 프리셋: 왼쪽 아래를 기준으로 크기를 바꾼 뒤 화면 안으로 들인다.
    static func resize(_ frame: CGRect, toScale scale: CGFloat, screens: [CGRect], main: CGRect) -> CGRect {
        let size = StageGeometry.size(scale: scale)
        return fit(CGRect(origin: frame.origin, size: size), screens: screens, main: main)
    }

    static func bestScreen(for frame: CGRect, in screens: [CGRect]) -> CGRect? {
        screens
            .map { ($0, area($0.intersection(frame))) }
            .filter { $0.1 > 0 }
            .max { $0.1 < $1.1 }?
            .0
    }

    private static func area(_ rect: CGRect) -> CGFloat {
        rect.isNull ? 0 : rect.width * rect.height
    }
}
