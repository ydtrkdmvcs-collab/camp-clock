import CoreGraphics
import Foundation

/// 풍경으로 고를 수 있는 계절. 이름은 무대 코드(stage-logic.js의 SEASONS)와 같아야 한다.
enum StageSeason: String, CaseIterable, Sendable {
    case spring, summer, autumn, winter
}


/// 무대에 세울 시계 모양. 이름은 무대 코드(stage-logic.js의 CLOCK_STYLES)와 같아야 한다.
enum StageClockStyle: String, CaseIterable, Sendable {
    /// 회중시계(기본)
    case pocket
    /// 탁상시계: 플립, 라디오 LCD, 나무 LED
    case flip, radio, wood

    var isDesk: Bool { self != .pocket }
}

/// 사용자 설정. 모두 UserDefaults에 둔다.
final class StageSettings {
    private enum Key {
        static let mode = "windowMode"
        static let locked = "positionLocked"
        static let frame = "windowFrame"
        static let didAttemptLogin = "didAttemptLoginRegistration"
        static let scenery = "scenery"
        static let clockStyle = "clockStyle"
    }

    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    var mode: WindowMode {
        get { defaults.string(forKey: Key.mode).flatMap(WindowMode.init(rawValue:)) ?? .desktop }
        set { defaults.set(newValue.rawValue, forKey: Key.mode) }
    }

    var isLocked: Bool {
        get { defaults.bool(forKey: Key.locked) }
        set { defaults.set(newValue, forKey: Key.locked) }
    }

    var savedFrame: CGRect? {
        get {
            guard let values = defaults.array(forKey: Key.frame) as? [Double], values.count == 4 else { return nil }
            return CGRect(x: values[0], y: values[1], width: values[2], height: values[3])
        }
        set {
            guard let rect = newValue else { return defaults.removeObject(forKey: Key.frame) }
            defaults.set([rect.minX, rect.minY, rect.width, rect.height].map(Double.init), forKey: Key.frame)
        }
    }

    /// 풍경 선택. nil이면 자동(이 Mac의 날짜로 계절을 정함)
    var scenery: StageSeason? {
        get { defaults.string(forKey: Key.scenery).flatMap(StageSeason.init(rawValue:)) }
        set { defaults.set(newValue?.rawValue, forKey: Key.scenery) }
    }

    /// 시계 모양. 처음과 모르는 값은 회중시계
    var clockStyle: StageClockStyle {
        get { defaults.string(forKey: Key.clockStyle).flatMap(StageClockStyle.init(rawValue:)) ?? .pocket }
        set { defaults.set(newValue.rawValue, forKey: Key.clockStyle) }
    }

    /// 로그인 시 시작을 처음 한 번 켜 봤는지. 사용자가 끈 뒤에는 다시 켜지 않는다.
    var didAttemptLoginRegistration: Bool {
        get { defaults.bool(forKey: Key.didAttemptLogin) }
        set { defaults.set(newValue, forKey: Key.didAttemptLogin) }
    }
}
