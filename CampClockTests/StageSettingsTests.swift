import CoreGraphics
import Foundation
import Testing
@testable import CampClock

@Suite("설정 저장")
struct StageSettingsTests {
    func makeDefaults() -> UserDefaults {
        let name = "CampClockTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: name)!
        defaults.removePersistentDomain(forName: name)
        return defaults
    }

    @Test("처음에는 바탕화면 모드, 잠금 없음, 저장된 위치 없음")
    func defaults() {
        let settings = StageSettings(defaults: makeDefaults())
        #expect(settings.mode == .desktop)
        #expect(!settings.isLocked)
        #expect(settings.savedFrame == nil)
        #expect(!settings.didAttemptLoginRegistration)
    }

    @Test("바꾼 값은 다시 만들어도 남는다")
    func persists() {
        let defaults = makeDefaults()
        let settings = StageSettings(defaults: defaults)
        settings.mode = .onTop
        settings.isLocked = true
        settings.savedFrame = CGRect(x: 10, y: 20, width: 594, height: 96)
        settings.didAttemptLoginRegistration = true

        let reloaded = StageSettings(defaults: defaults)
        #expect(reloaded.mode == .onTop)
        #expect(reloaded.isLocked)
        #expect(reloaded.savedFrame == CGRect(x: 10, y: 20, width: 594, height: 96))
        #expect(reloaded.didAttemptLoginRegistration)
    }
}

@Suite("풍경 선택")
struct SceneryChoiceTests {
    func makeSettings() -> (StageSettings, UserDefaults) {
        let name = "CampClockTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: name)!
        return (StageSettings(defaults: defaults), defaults)
    }

    @Test("처음에는 자동(이 Mac의 날짜로 계절을 정함)")
    func automaticByDefault() {
        #expect(makeSettings().0.scenery == nil)
    }

    @Test("고른 계절은 다시 실행해도 남고, 자동으로 되돌릴 수 있다")
    func persists() {
        let (settings, defaults) = makeSettings()
        settings.scenery = .winter
        #expect(StageSettings(defaults: defaults).scenery == .winter)
        settings.scenery = nil
        #expect(StageSettings(defaults: defaults).scenery == nil)
    }

    @Test("모르는 값이 저장돼 있으면 자동으로 본다")
    func unknownValue() {
        let (settings, defaults) = makeSettings()
        defaults.set("monsoon", forKey: "scenery")
        #expect(settings.scenery == nil)
    }

    @Test("계절 이름은 무대 코드(stage-logic.js)와 같다")
    func matchesStageLogic() throws {
        #expect(StageSeason.allCases.map(\.rawValue) == ["spring", "summer", "autumn", "winter"])
        let url = try #require(Bundle(for: StageSettings.self).url(forResource: "stage-logic", withExtension: "js", subdirectory: "stage"))
        let source = try String(contentsOf: url, encoding: .utf8)
        #expect(source.contains(#"var SEASONS = ["spring", "summer", "autumn", "winter"];"#))
    }
}


@Suite("시계 모양")
struct ClockStyleTests {
    func makeSettings() -> (StageSettings, UserDefaults) {
        let name = "CampClockTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: name)!
        return (StageSettings(defaults: defaults), defaults)
    }

    @Test("처음에는 회중시계")
    func pocketByDefault() {
        #expect(makeSettings().0.clockStyle == .pocket)
    }

    @Test("고른 시계는 다시 실행해도 남는다")
    func persists() {
        let (settings, defaults) = makeSettings()
        settings.clockStyle = .radio
        #expect(StageSettings(defaults: defaults).clockStyle == .radio)
        settings.clockStyle = .pocket
        #expect(StageSettings(defaults: defaults).clockStyle == .pocket)
    }

    @Test("모르는 값이 저장돼 있으면 회중시계로 본다")
    func unknownValue() {
        let (settings, defaults) = makeSettings()
        defaults.set("cuckoo", forKey: "clockStyle")
        #expect(settings.clockStyle == .pocket)
    }

    @Test("회중시계 하나와 탁상시계 셋, 탁상시계만 탁상시계로 묶인다")
    func deskStyles() {
        #expect(StageClockStyle.allCases == [.pocket, .flip, .radio, .wood])
        #expect(StageClockStyle.allCases.filter(\.isDesk) == [.flip, .radio, .wood])
    }

    @Test("시계 이름은 무대 코드(stage-logic.js)와 같다")
    func matchesStageLogic() throws {
        #expect(StageClockStyle.allCases.map(\.rawValue) == ["pocket", "flip", "radio", "wood"])
        let url = try #require(Bundle(for: StageSettings.self).url(forResource: "stage-logic", withExtension: "js", subdirectory: "stage"))
        let source = try String(contentsOf: url, encoding: .utf8)
        #expect(source.contains(#"var CLOCK_STYLES = ["pocket", "flip", "radio", "wood"];"#))
    }
}
