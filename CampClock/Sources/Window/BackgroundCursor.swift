import CoreGraphics
import Darwin
import Foundation

/// Camp Clock은 앞에 나오지 않는 메뉴 막대 앱이라, 창 서버가 이 앱의 커서 변경을 무시한다.
/// 무대 가장자리에서 크기 조절 커서를 보여 주려고 창 서버 연결에 "배경에서도 커서 설정" 속성을 켠다.
/// 공개 API가 없어 비공개 함수를 이름으로 찾는다. 못 찾으면 아무것도 하지 않는다(커서만 바뀌지 않는다).
enum BackgroundCursor {
    private typealias MainConnection = @convention(c) () -> Int32
    private typealias SetProperty = @convention(c) (Int32, Int32, CFString, CFTypeRef) -> Int32

    @discardableResult
    static func enable() -> Bool {
        guard let mainSymbol = dlsym(UnsafeMutableRawPointer(bitPattern: -2), "CGSMainConnectionID"),
              let setSymbol = dlsym(UnsafeMutableRawPointer(bitPattern: -2), "CGSSetConnectionProperty")
        else { return false }
        let main = unsafeBitCast(mainSymbol, to: MainConnection.self)
        let set = unsafeBitCast(setSymbol, to: SetProperty.self)
        let connection = main()
        return set(connection, connection, "SetsCursorInBackground" as CFString, kCFBooleanTrue) == 0
    }
}
