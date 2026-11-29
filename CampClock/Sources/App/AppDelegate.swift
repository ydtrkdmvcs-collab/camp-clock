import AppKit

@main
@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private var stage: StageWindowController?
    private var menu: StatusMenuController?
    private var updates: UpdateController?

    static func main() {
        let app = NSApplication.shared
        let delegate = AppDelegate()
        app.delegate = delegate
        app.setActivationPolicy(.accessory)
        // NSApplication.delegate는 약한 참조라 run()이 끝날 때까지 붙잡아 둔다
        withExtendedLifetime(delegate) { app.run() }
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        // 단위 테스트가 앱을 호스트로 띄울 때는 창과 메뉴를 만들지 않는다
        guard ProcessInfo.processInfo.environment["XCTestConfigurationFilePath"] == nil else { return }

        let settings = StageSettings()
        let login = LaunchAtLoginController(
            service: SystemLoginItemService(),
            settings: settings,
            locationAllowed: InstallLocation.current
        )
        login.registerOnFirstLaunch()

        if !BackgroundCursor.enable() { NSLog("CampClock: background cursor unavailable") }
        let stage = StageWindowController(settings: settings)
        stage.show()
        self.stage = stage
        let updates = UpdateController()
        self.updates = updates
        menu = StatusMenuController(stage: stage, login: login, updates: updates)
    }
}
