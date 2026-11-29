# 무대는 WKWebView 안에서 세션 패널의 웹 코드로 그린다

무대는 iTerm2 세션 패널(`~/Documents/code/iterm2-session-panel`의 `panel.html`, commit `f1c1f44`)에서 이미 canvas·SVG·PNG로 완성돼 있었다. 그래서 Swift(AppKit)는 창·메뉴 막대·로그인 항목만 맡고, 무대는 그 웹 코드를 복사해 WKWebView에서 그대로 돌린다. 두 저장소는 코드를 공유하지 않으며, 패널 무대를 고쳐도 여기에는 자동으로 반영되지 않는다.

## 검토한 대안

- **SwiftUI + SpriteKit으로 다시 쓰기**: 전력 효율은 가장 좋지만 하늘·불·반딧불이·계절 효과 그리기 약 400줄을 옮겨야 하고, 두 구현의 모습이 조금씩 어긋난다.
- **Electron / Tauri**: 웹 코드는 그대로 쓰지만 시계 하나에 앱이 무겁고(Electron), 바탕화면 층에 두려면 결국 macOS 네이티브 API를 따로 불러야 한다(Tauri).
- **두 저장소가 같은 stage.js를 공유**: 패널은 그림을 data URI로 HTML에 넣고 택배·말풍선 같은 패널 전용 기능이 섞여 있어, 연결 비용이 복사 관리보다 크다.

## 결과

- 무대는 항상 기준 크기(297×48 CSS px)로 배치하고 `WKWebView.pageZoom`으로 통째로 키운다. 캔버스 해상도는 pageZoom만으로 올라가지 않을 수 있어 앱이 `화면 배율 × 확대 배율`을 `stage.setPixelRatio`로 직접 알린다.
- 마우스는 웹 화면 위의 투명한 네이티브 층이 모두 받는다. 짧은 클릭만 `stage.tap`으로 넘겨 다솜을 점프시킨다.
- App Sandbox를 켠 상태에서 WebKit 웹 프로세스가 시작하자마자 죽어서 `com.apple.security.network.client`를 넣었다. 무대는 네트워크를 쓰지 않는다.
- 바탕화면에서 크게 띄우면 픽셀 아트가 깍두기로 보여서, 패널의 픽셀 아트 원본(`design/stage-source`)을 구도·포즈는 그대로 두고 매끈한 일러스트로 다시 그렸다(`design/scenery-smooth`, `design/mascot`, `design/flowers/*-smooth`). 그림은 기준의 6배로 만들어(`tools/build_stage_art.py`) 항상 부드럽게 줄여 그리고, 코드로 그리는 불·계절 효과·구름·별도 곡선과 원으로 그린다. 이제 패널 무대와는 그림체가 다르다.
- 봄·여름 들꽃은 풍경 그림을 다시 그리지 않고 따로 만든 덤불 그림을 무대 코드가 들판에 얹는다. 풍경 그림 네 장의 구도(텐트·모닥불·땅 높이)를 지키기 위해서다.
