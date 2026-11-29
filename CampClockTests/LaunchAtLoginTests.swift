import Foundation
import Testing
@testable import CampClock

@MainActor
final class FakeLoginItemService: LoginItemService {
    var status: LoginItemStatus = .notRegistered
    var registerCount = 0
    var unregisterCount = 0
    var openedSettings = false
    var failRegister = false

    func register() throws {
        registerCount += 1
        if failRegister { throw NSError(domain: "test", code: 1) }
        status = .enabled
    }

    func unregister() throws {
        unregisterCount += 1
        status = .notRegistered
    }

    func openSystemSettings() { openedSettings = true }
}

@Suite("설치 위치")
struct InstallLocationTests {
    @Test("응용 프로그램 폴더에 있을 때만 로그인 항목으로 등록할 수 있다", arguments: [
        ("/Applications/CampClock.app", true),
        ("/Users/me/Applications/CampClock.app", true),
        ("/Volumes/Camp Clock/CampClock.app", false),
        ("/private/var/folders/x/AppTranslocation/ABC/d/CampClock.app", false),
        ("/Users/me/Downloads/CampClock.app", false),
        ("/Users/me/Library/Developer/Xcode/DerivedData/x/Build/Products/Debug/CampClock.app", false),
    ])
    func allows(path: String, expected: Bool) {
        #expect(InstallLocation.allowsLoginItem(bundlePath: path, home: "/Users/me") == expected)
    }
}

@Suite("로그인 시 시작")
@MainActor
struct LaunchAtLoginTests {
    func makeSettings() -> StageSettings {
        let name = "CampClockTests.\(UUID().uuidString)"
        return StageSettings(defaults: UserDefaults(suiteName: name)!)
    }

    @Test("응용 프로그램 폴더에서 처음 실행하면 한 번만 등록한다")
    func registersOnce() {
        let service = FakeLoginItemService()
        let settings = makeSettings()
        let controller = LaunchAtLoginController(service: service, settings: settings, locationAllowed: true)
        controller.registerOnFirstLaunch()
        try? controller.setEnabled(false)
        controller.registerOnFirstLaunch()
        #expect(service.registerCount == 1)
        #expect(service.status == .notRegistered)
    }

    @Test("다른 위치에서 실행하면 등록하지 않고 나중에 옮겨 실행할 때 등록한다")
    func waitsForApplicationsFolder() {
        let service = FakeLoginItemService()
        let settings = makeSettings()
        LaunchAtLoginController(service: service, settings: settings, locationAllowed: false).registerOnFirstLaunch()
        #expect(service.registerCount == 0)
        #expect(!settings.didAttemptLoginRegistration)
        LaunchAtLoginController(service: service, settings: settings, locationAllowed: true).registerOnFirstLaunch()
        #expect(service.registerCount == 1)
    }

    @Test("첫 등록이 실패해도 앱은 계속 뜨고 다시 시도하지 않는다")
    func registerFailure() {
        let service = FakeLoginItemService()
        service.failRegister = true
        let settings = makeSettings()
        LaunchAtLoginController(service: service, settings: settings, locationAllowed: true).registerOnFirstLaunch()
        #expect(settings.didAttemptLoginRegistration)
        #expect(service.status == .notRegistered)
    }

    @Test("메뉴 상태", arguments: [
        (LoginItemStatus.enabled, true, LoginMenuState(isOn: true, isEnabled: true, showsApproval: false, showsMoveHint: false)),
        (.notRegistered, true, LoginMenuState(isOn: false, isEnabled: true, showsApproval: false, showsMoveHint: false)),
        (.requiresApproval, true, LoginMenuState(isOn: true, isEnabled: true, showsApproval: true, showsMoveHint: false)),
        (.notRegistered, false, LoginMenuState(isOn: false, isEnabled: false, showsApproval: false, showsMoveHint: true)),
        (.enabled, false, LoginMenuState(isOn: true, isEnabled: true, showsApproval: false, showsMoveHint: false)),
    ])
    func menuState(status: LoginItemStatus, allowed: Bool, expected: LoginMenuState) {
        #expect(LoginMenuState.make(status: status, locationAllowed: allowed) == expected)
    }

    @Test("승인 필요 항목은 시스템 설정의 로그인 항목을 연다")
    func opensSettings() {
        let service = FakeLoginItemService()
        LaunchAtLoginController(service: service, settings: makeSettings(), locationAllowed: true).openSystemSettings()
        #expect(service.openedSettings)
    }
}
