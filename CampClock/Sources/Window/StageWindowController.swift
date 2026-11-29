import AppKit
import WebKit

/// 무대 창 하나를 맡는다: 웹 무대 로드, 확대, 모드·잠금, 위치 기억, 화면 변화, 애니메이션 정지.
@MainActor
final class StageWindowController: NSObject, WKNavigationDelegate {
    private let settings: StageSettings
    private let panel: StagePanel
    private let container = NSView()
    private let webView: StageWebView
    private let interaction = StageInteractionView()
    private var isLoaded = false
    private var gate = AnimationGate(isVisible: true, isScreenLocked: false, areDisplaysAsleep: false)
    private var lastPaused: Bool?
    private var observers: [NSObjectProtocol] = []
    private var lastTermination = Date.distantPast
    private var reloadDelay: TimeInterval = 0

    init(settings: StageSettings) {
        self.settings = settings
        let main = NSScreen.main?.visibleFrame ?? CGRect(x: 0, y: 0, width: 1440, height: 900)
        let frame = settings.savedFrame.map { FramePlacement.fit($0, screens: Self.screenFrames(), main: main) }
            ?? FramePlacement.defaultFrame(in: main)
        panel = StagePanel(frame: frame)

        let config = WKWebViewConfiguration()
        config.suppressesIncrementalRendering = true
        webView = StageWebView(frame: .zero, configuration: config)
        super.init()

        buildViews()
        webView.navigationDelegate = self
        if let page = Bundle.main.url(forResource: "stage", withExtension: "html", subdirectory: "stage") {
            webView.loadFileURL(page, allowingReadAccessTo: page.deletingLastPathComponent())
        }
        applyAppearance()
        applyZoom()
        observe()
    }

    func show() {
        panel.orderFrontRegardless()
    }

    // MARK: - 메뉴에서 바꾸는 값

    var mode: WindowMode {
        get { settings.mode }
        set { settings.mode = newValue; applyAppearance() }
    }

    var isLocked: Bool {
        get { settings.isLocked }
        set { settings.isLocked = newValue; applyAppearance() }
    }

    /// 지금 크기가 이 배율 프리셋과 같은지
    func matches(scale: CGFloat) -> Bool {
        abs(panel.frame.width - StageGeometry.size(scale: scale).width) < 0.5
    }

    func setScale(_ scale: CGFloat) {
        let frame = FramePlacement.resize(panel.frame, toScale: scale, screens: Self.screenFrames(), main: mainFrame)
        setFrame(frame)
        saveFrame()
    }

    /// 풍경 선택. nil이면 자동(계절 따라)
    var scenery: StageSeason? {
        get { settings.scenery }
        set { settings.scenery = newValue; applyScene() }
    }

    /// 시계 모양(회중시계 또는 탁상시계 셋)
    var clockStyle: StageClockStyle {
        get { settings.clockStyle }
        set { settings.clockStyle = newValue; applyClockStyle() }
    }

    private func applyClockStyle() {
        evaluate("stage.setClockStyle('\(settings.clockStyle.rawValue)')")
    }

    /// Debug 장면 미리보기. 둘 다 nil이면 미리보기를 끝내고 풍경 선택으로 돌아간다.
    func preview(time: String?, season: String?) {
        previewScene = time == nil && season == nil ? nil : (time, season)
        applyScene()
    }

    private var previewScene: (time: String?, season: String?)?

    private func applyScene() {
        let time = previewScene?.time
        let season = previewScene?.season ?? settings.scenery?.rawValue
        let arg = { (value: String?) in value.map { "'\($0)'" } ?? "null" }
        evaluate("stage.setScene(\(arg(time)), \(arg(season)))")
    }

    // MARK: - 화면 구성

    private static let stageColor = NSColor(red: 0x1b / 255, green: 0x24 / 255, blue: 0x38 / 255, alpha: 1)

    private func buildViews() {
        container.wantsLayer = true
        container.layer?.backgroundColor = Self.stageColor.cgColor
        // 가려졌던 창이 드러날 때 WebKit 기본 회색 바탕이 비치지 않게 한다
        webView.underPageBackgroundColor = Self.stageColor
        container.layer?.masksToBounds = true
        container.autoresizingMask = [.width, .height]
        panel.contentView = container

        webView.frame = container.bounds
        webView.autoresizingMask = [.width, .height]
        webView.alphaValue = 0  // 첫 장면이 그려지기 전의 흰 바탕을 숨긴다
        container.addSubview(webView)

        interaction.frame = container.bounds
        interaction.autoresizingMask = [.width, .height]
        interaction.onTap = { [weak self] point in self?.tap(point) }
        interaction.onFrameChange = { [weak self] frame in self?.setFrame(frame) }
        interaction.onFrameCommit = { [weak self] in self?.saveFrame() }
        interaction.maxWidth = { [weak self] in
            self?.panel.screen?.visibleFrame.width ?? .greatestFiniteMagnitude
        }
        container.addSubview(interaction)
    }

    private var mainFrame: CGRect {
        NSScreen.main?.visibleFrame ?? panel.frame
    }

    private static func screenFrames() -> [CGRect] {
        NSScreen.screens.map(\.visibleFrame)
    }

    private func setFrame(_ frame: CGRect) {
        panel.setFrame(frame, display: true)
        applyZoom()
    }

    private func saveFrame() {
        settings.savedFrame = panel.frame
    }

    private func applyAppearance() {
        panel.apply(WindowAppearance.make(mode: settings.mode, locked: settings.isLocked))
    }

    /// 무대는 기준 크기로 배치하고 창 너비만큼 통째로 키운다. 모서리도 같은 비율로 둥글린다.
    private func applyZoom() {
        let width = panel.frame.width
        webView.pageZoom = StageGeometry.zoom(forWidth: width)
        container.layer?.cornerRadius = 6 * StageGeometry.zoom(forWidth: width)
        guard isLoaded else { return }
        let ratio = StageGeometry.pixelRatio(forWidth: width, backingScale: panel.backingScaleFactor)
        evaluate("stage.setPixelRatio(\(ratio))")
    }

    private func tap(_ point: CGPoint) {
        let zoom = StageGeometry.zoom(forWidth: panel.frame.width)
        evaluate("stage.tap(\(point.x / zoom), \(point.y / zoom))")
    }

    private func evaluate(_ script: String) {
        guard isLoaded else { return }
        webView.evaluateJavaScript(script, completionHandler: nil)
    }

    // MARK: - 정지·재개

    private func updateGate(_ change: (inout AnimationGate) -> Void) {
        change(&gate)
        let paused = gate.isPaused
        guard paused != lastPaused else { return }
        lastPaused = paused
        evaluate("stage.setPaused(\(paused))")
    }

    private func observe() {
        let center = NotificationCenter.default
        let workspace = NSWorkspace.shared.notificationCenter
        let distributed = DistributedNotificationCenter.default()

        observers.append(center.addObserver(forName: NSWindow.didChangeOcclusionStateNotification, object: panel, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated {
                guard let self else { return }
                let visible = self.panel.occlusionState.contains(.visible)
                self.updateGate { $0.isVisible = visible }
            }
        })
        observers.append(center.addObserver(forName: NSWindow.didChangeBackingPropertiesNotification, object: panel, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { self?.applyZoom() }
        })
        // 모니터가 빠지거나 해상도가 바뀌면 화면 안으로 다시 들인다
        observers.append(center.addObserver(forName: NSApplication.didChangeScreenParametersNotification, object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated {
                guard let self else { return }
                self.setFrame(FramePlacement.fit(self.panel.frame, screens: Self.screenFrames(), main: self.mainFrame))
                self.saveFrame()
            }
        })
        observers.append(workspace.addObserver(forName: NSWorkspace.screensDidSleepNotification, object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { self?.updateGate { $0.areDisplaysAsleep = true } }
        })
        observers.append(workspace.addObserver(forName: NSWorkspace.screensDidWakeNotification, object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated {
                self?.updateGate { $0.areDisplaysAsleep = false }
                self?.evaluate("stage.refresh()")
            }
        })
        observers.append(workspace.addObserver(forName: NSWorkspace.didWakeNotification, object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { self?.evaluate("stage.refresh()") }
        })
        observers.append(distributed.addObserver(forName: .init("com.apple.screenIsLocked"), object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { self?.updateGate { $0.isScreenLocked = true } }
        })
        observers.append(distributed.addObserver(forName: .init("com.apple.screenIsUnlocked"), object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated {
                self?.updateGate { $0.isScreenLocked = false }
                self?.evaluate("stage.refresh()")
            }
        })
    }

    // MARK: - WKNavigationDelegate

    nonisolated func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
        NSLog("CampClock: stage load failed: %@", String(describing: error))
    }

    nonisolated func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
        NSLog("CampClock: stage load failed: %@", String(describing: error))
    }

    /// 웹 프로세스가 죽으면 무대를 다시 띄운다. 곧바로 계속 죽으면 CPU를 태우지 않도록 간격을 늘린다.
    nonisolated func webViewWebContentProcessDidTerminate(_ webView: WKWebView) {
        MainActor.assumeIsolated {
            isLoaded = false
            let now = Date()
            reloadDelay = now.timeIntervalSince(lastTermination) < 10 ? min(max(reloadDelay * 2, 1), 300) : 0
            lastTermination = now
            NSLog("CampClock: stage web process terminated, reloading in %.0fs", reloadDelay)
            DispatchQueue.main.asyncAfter(deadline: .now() + reloadDelay) { [weak self] in
                self?.webView.reload()
            }
        }
    }

    nonisolated func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        NSLog("CampClock: stage loaded")
        MainActor.assumeIsolated {
            isLoaded = true
            applyZoom()
            #if DEBUG
            // 개발용: 실행 인자 -debugPreviewTime afternoon 으로 시간대를 고정해 화면을 확인한다
            if let time = UserDefaults.standard.string(forKey: "debugPreviewTime") { previewScene = (time, nil) }
            #endif
            applyScene()
            applyClockStyle()
            lastPaused = nil
            updateGate { _ in }
            NSAnimationContext.runAnimationGroup { context in
                context.duration = 0.25
                self.webView.animator().alphaValue = 1
            }
        }
    }
}
