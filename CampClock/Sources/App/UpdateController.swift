import AppKit
import Sparkle

struct UpdateMenuState: Equatable {
    var canCheck: Bool
    var hasPendingUpdate: Bool

    var title: String {
        hasPendingUpdate ? String(localized: "Install Update…") : String(localized: "Check for Updates…")
    }

    var isEnabled: Bool { canCheck }
    var showsBadge: Bool { hasPendingUpdate }
}

/// Sparkle 자동 업데이트. 하루에 한 번 확인하고 내려받아, 앱을 끌 때 설치한다.
/// Dock 없는 메뉴 막대 앱이라 예약 확인에서 찾은 새 버전은 창을 불쑥 띄우지 않고
/// 메뉴 막대 아이콘의 점과 메뉴 항목으로 조용히 알린다(Sparkle gentle reminders).
@MainActor
final class UpdateController: NSObject, SPUStandardUserDriverDelegate {
    private var controller: SPUStandardUpdaterController!
    private(set) var hasPendingUpdate = false {
        didSet { if hasPendingUpdate != oldValue { onChange?() } }
    }
    var onChange: (() -> Void)?

    override init() {
        super.init()
        controller = SPUStandardUpdaterController(startingUpdater: true, updaterDelegate: nil, userDriverDelegate: self)
    }

    var menuState: UpdateMenuState {
        UpdateMenuState(canCheck: controller.updater.canCheckForUpdates, hasPendingUpdate: hasPendingUpdate)
    }

    func checkForUpdates() {
        NSApp.activate(ignoringOtherApps: true)
        controller.checkForUpdates(nil)
    }

    // MARK: - SPUStandardUserDriverDelegate

    nonisolated var supportsGentleScheduledUpdateReminders: Bool { true }

    /// 사용자가 마침 이 앱을 보고 있을 때만 Sparkle 창을 바로 띄운다
    nonisolated func standardUserDriverShouldHandleShowingScheduledUpdate(_ update: SUAppcastItem, andInImmediateFocus immediateFocus: Bool) -> Bool {
        immediateFocus
    }

    nonisolated func standardUserDriverWillHandleShowingUpdate(_ handleShowingUpdate: Bool, forUpdate update: SUAppcastItem, state: SPUUserUpdateState) {
        MainActor.assumeIsolated {
            if !state.userInitiated, !handleShowingUpdate { hasPendingUpdate = true }
        }
    }

    nonisolated func standardUserDriverDidReceiveUserAttention(forUpdate update: SUAppcastItem) {
        MainActor.assumeIsolated { hasPendingUpdate = false }
    }

    nonisolated func standardUserDriverWillFinishUpdateSession() {
        MainActor.assumeIsolated { hasPendingUpdate = false }
    }
}
