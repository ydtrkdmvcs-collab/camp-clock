import Testing
@testable import CampClock

@Suite("업데이트 메뉴")
struct UpdateMenuStateTests {
    @Test("기다리는 새 버전이 없으면 '업데이트 확인…'")
    func idle() {
        let state = UpdateMenuState(canCheck: true, hasPendingUpdate: false)
        #expect(state.title == String(localized: "Check for Updates…"))
        #expect(state.isEnabled)
        #expect(!state.showsBadge)
    }

    @Test("예약 확인에서 찾은 새 버전이 있으면 메뉴와 아이콘으로 조용히 알린다")
    func pending() {
        let state = UpdateMenuState(canCheck: true, hasPendingUpdate: true)
        #expect(state.title == String(localized: "Install Update…"))
        #expect(state.isEnabled)
        #expect(state.showsBadge)
    }

    @Test("확인이 진행 중이면 누를 수 없다")
    func busy() {
        #expect(!UpdateMenuState(canCheck: false, hasPendingUpdate: false).isEnabled)
    }
}
