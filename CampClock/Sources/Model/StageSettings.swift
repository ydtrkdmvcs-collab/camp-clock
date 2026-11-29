import CoreGraphics
import Foundation

/// 풍경으로 고를 수 있는 계절. 이름은 무대 코드(stage-logic.js의 SEASONS)와 같아야 한다.
enum StageSeason: String, CaseIterable, Sendable {
    case spring, summer, autumn, winter
}

/// 사용자 설정. 모두 UserDefaults에 둔다.
final class StageSettings {
    private enum Key {
        static let mode = "windowMode"
        static let locked = "positionLocked"
        static let frame = "windowFrame"
        static let didAttemptLogin = "didAttemptLoginRegistration"
        static let scenery = "scenery"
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

    /// 로그인 시 시작을 처음 한 번 켜 봤는지. 사용자가 끈 뒤에는 다시 켜지 않는다.
    var didAttemptLoginRegistration: Bool {
        get { defaults.bool(forKey: Key.didAttemptLogin) }
        set { defaults.set(newValue, forKey: Key.didAttemptLogin) }
    }
}
