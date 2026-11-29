import Foundation
import ServiceManagement

enum LoginItemStatus: Sendable {
    case enabled
    case notRegistered
    case requiresApproval
}

@MainActor
protocol LoginItemService: AnyObject {
    var status: LoginItemStatus { get }
    func register() throws
    func unregister() throws
    func openSystemSettings()
}

@MainActor
final class SystemLoginItemService: LoginItemService {
    private let service = SMAppService.mainApp

    var status: LoginItemStatus {
        switch service.status {
        case .enabled: .enabled
        case .requiresApproval: .requiresApproval
        case .notRegistered, .notFound: .notRegistered
        @unknown default: .notRegistered
        }
    }

    func register() throws { try service.register() }
    func unregister() throws { try service.unregister() }
    func openSystemSettings() { SMAppService.openSystemSettingsLoginItems() }
}

/// DMG 안, App Translocation, 다운로드 폴더, Xcode 빌드 폴더에서 등록하면 그 경로가 로그인 항목에 남는다.
/// 그래서 응용 프로그램 폴더에 있을 때만 등록한다.
enum InstallLocation {
    static func allowsLoginItem(bundlePath: String, home: String) -> Bool {
        let folders = ["/Applications/", home + "/Applications/"]
        return folders.contains { bundlePath.hasPrefix($0) }
    }

    static var current: Bool {
        allowsLoginItem(bundlePath: Bundle.main.bundlePath, home: NSHomeDirectory())
    }
}

struct LoginMenuState: Equatable, Sendable {
    var isOn: Bool
    var isEnabled: Bool
    var showsApproval: Bool
    var showsMoveHint: Bool

    static func make(status: LoginItemStatus, locationAllowed: Bool) -> LoginMenuState {
        switch status {
        case .enabled:
            LoginMenuState(isOn: true, isEnabled: true, showsApproval: false, showsMoveHint: false)
        case .requiresApproval:
            LoginMenuState(isOn: true, isEnabled: true, showsApproval: true, showsMoveHint: false)
        case .notRegistered:
            LoginMenuState(isOn: false, isEnabled: locationAllowed, showsApproval: false, showsMoveHint: !locationAllowed)
        }
    }
}

@MainActor
final class LaunchAtLoginController {
    private let service: LoginItemService
    private let settings: StageSettings
    private let locationAllowed: Bool

    init(service: LoginItemService, settings: StageSettings, locationAllowed: Bool) {
        self.service = service
        self.settings = settings
        self.locationAllowed = locationAllowed
    }

    var menuState: LoginMenuState {
        LoginMenuState.make(status: service.status, locationAllowed: locationAllowed)
    }

    /// 처음부터 함께 시작하도록 첫 실행에 한 번 켠다. 실패해도 앱은 그대로 뜬다.
    func registerOnFirstLaunch() {
        guard locationAllowed, !settings.didAttemptLoginRegistration else { return }
        settings.didAttemptLoginRegistration = true
        try? service.register()
    }

    func setEnabled(_ enabled: Bool) throws {
        settings.didAttemptLoginRegistration = true
        if enabled { try service.register() } else { try service.unregister() }
    }

    func openSystemSettings() {
        service.openSystemSettings()
    }
}
