import AppKit

/// 메뉴 막대의 텐트 아이콘과 메뉴. 메뉴를 열 때마다 지금 상태로 다시 만든다.
@MainActor
final class StatusMenuController: NSObject, NSMenuDelegate {
    private let statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
    private let stage: StageWindowController
    private let login: LaunchAtLoginController
    private let updates: UpdateController

    init(stage: StageWindowController, login: LaunchAtLoginController, updates: UpdateController) {
        self.stage = stage
        self.login = login
        self.updates = updates
        super.init()
        updates.onChange = { [weak self] in self?.updateIcon() }
        updateIcon()
        let menu = NSMenu()
        menu.delegate = self
        menu.autoenablesItems = false
        statusItem.menu = menu
    }

    func menuNeedsUpdate(_ menu: NSMenu) {
        menu.removeAllItems()

        let onTop = item(String(localized: "Always on Top"), #selector(toggleOnTop))
        onTop.state = stage.mode == .onTop ? .on : .off
        menu.addItem(onTop)

        let lock = item(String(localized: "Lock Position"), #selector(toggleLock))
        lock.state = stage.isLocked ? .on : .off
        menu.addItem(lock)

        let size = NSMenuItem(title: String(localized: "Size"), action: nil, keyEquivalent: "")
        let sizes = NSMenu()
        for scale in StageGeometry.presetScales {
            let preset = item("\(Int(scale))×", #selector(chooseSize(_:)))
            preset.representedObject = scale
            preset.state = stage.matches(scale: scale) ? .on : .off
            sizes.addItem(preset)
        }
        size.submenu = sizes
        menu.addItem(size)

        let scenery = NSMenuItem(title: String(localized: "Scenery"), action: nil, keyEquivalent: "")
        let sceneries = NSMenu()
        let automatic = item(String(localized: "Automatic (by Season)"), #selector(chooseScenery(_:)))
        automatic.state = stage.scenery == nil ? .on : .off
        sceneries.addItem(automatic)
        sceneries.addItem(.separator())
        for season in StageSeason.allCases {
            let choice = item(Self.title(for: season), #selector(chooseScenery(_:)))
            choice.representedObject = season.rawValue
            choice.state = stage.scenery == season ? .on : .off
            sceneries.addItem(choice)
        }
        scenery.submenu = sceneries
        menu.addItem(scenery)
        menu.addItem(clockMenu())

        let state = login.menuState
        let launch = item(String(localized: "Launch at Login"), #selector(toggleLaunchAtLogin))
        launch.state = state.isOn ? .on : .off
        launch.isEnabled = state.isEnabled
        menu.addItem(launch)
        if state.showsApproval {
            menu.addItem(item(String(localized: "Approve Login Item…"), #selector(openLoginItems)))
        }
        if state.showsMoveHint {
            let hint = NSMenuItem(title: String(localized: "Move to Applications to launch at login"), action: nil, keyEquivalent: "")
            hint.isEnabled = false
            menu.addItem(hint)
        }

        menu.addItem(.separator())
        let update = updates.menuState
        let check = item(update.title, #selector(checkForUpdates))
        check.isEnabled = update.isEnabled
        menu.addItem(check)

        #if DEBUG
        menu.addItem(.separator())
        menu.addItem(previewMenu())
        #endif

        menu.addItem(.separator())
        menu.addItem(item(String(localized: "Quit"), #selector(quit), key: "q"))
    }

    private func item(_ title: String, _ action: Selector, key: String = "") -> NSMenuItem {
        let item = NSMenuItem(title: title, action: action, keyEquivalent: key)
        item.target = self
        return item
    }

    @objc private func toggleOnTop() {
        stage.mode = stage.mode == .onTop ? .desktop : .onTop
    }

    @objc private func toggleLock() {
        stage.isLocked.toggle()
    }

    @objc private func chooseSize(_ sender: NSMenuItem) {
        guard let scale = sender.representedObject as? CGFloat else { return }
        stage.setScale(scale)
    }

    /// 시계 모양: 회중시계, 그 아래 탁상시계 제목과 탁상시계 셋
    private func clockMenu() -> NSMenuItem {
        let root = NSMenuItem(title: String(localized: "Clock"), action: nil, keyEquivalent: "")
        let menu = NSMenu()
        menu.autoenablesItems = false
        for style in StageClockStyle.allCases {
            if style == .flip {
                menu.addItem(.separator())
                let header = NSMenuItem(title: String(localized: "Desk Clock"), action: nil, keyEquivalent: "")
                header.isEnabled = false
                menu.addItem(header)
            }
            let choice = item(Self.title(for: style), #selector(chooseClockStyle(_:)))
            choice.representedObject = style.rawValue
            choice.state = stage.clockStyle == style ? .on : .off
            choice.indentationLevel = style.isDesk ? 1 : 0
            menu.addItem(choice)
        }
        root.submenu = menu
        return root
    }

    @objc private func chooseClockStyle(_ sender: NSMenuItem) {
        guard let style = (sender.representedObject as? String).flatMap(StageClockStyle.init(rawValue:)) else { return }
        stage.clockStyle = style
    }

    private static func title(for style: StageClockStyle) -> String {
        switch style {
        case .pocket: String(localized: "Pocket Watch")
        case .flip: String(localized: "Flip")
        case .radio: String(localized: "Radio LCD")
        case .wood: String(localized: "Wood LED")
        }
    }

    @objc private func chooseScenery(_ sender: NSMenuItem) {
        stage.scenery = (sender.representedObject as? String).flatMap(StageSeason.init(rawValue:))
    }

    private static func title(for season: StageSeason) -> String {
        switch season {
        case .spring: String(localized: "Spring")
        case .summer: String(localized: "Summer")
        case .autumn: String(localized: "Autumn")
        case .winter: String(localized: "Winter")
        }
    }

    @objc private func toggleLaunchAtLogin() {
        do {
            try login.setEnabled(!login.menuState.isOn)
        } catch {
            let alert = NSAlert(error: error)
            NSApp.activate(ignoringOtherApps: true)
            alert.runModal()
        }
    }

    @objc private func checkForUpdates() {
        updates.checkForUpdates()
    }

    /// 텐트 아이콘. 예약 확인에서 찾은 새 버전이 있으면 오른쪽 위에 점을 찍는다.
    private func updateIcon() {
        guard let button = statusItem.button else { return }
        let base = NSImage(systemSymbolName: "tent", accessibilityDescription: "Camp Clock")
            ?? NSImage(systemSymbolName: "clock", accessibilityDescription: "Camp Clock")
        guard let base else { return }
        guard updates.menuState.showsBadge else {
            base.isTemplate = true
            button.image = base
            return
        }
        let size = NSSize(width: base.size.width + 4, height: base.size.height)
        let badged = NSImage(size: size, flipped: false) { rect in
            base.draw(in: NSRect(x: 0, y: 0, width: base.size.width, height: base.size.height))
            NSColor.black.setFill()
            NSBezierPath(ovalIn: NSRect(x: rect.maxX - 5, y: rect.maxY - 5, width: 5, height: 5)).fill()
            return true
        }
        badged.isTemplate = true
        badged.accessibilityDescription = String(localized: "Install Update…")
        button.image = badged
    }

    @objc private func openLoginItems() {
        login.openSystemSettings()
    }

    @objc private func quit() {
        NSApp.terminate(nil)
    }

    #if DEBUG
    /// 개발용 장면 미리보기: 시간대·계절 16조합과 지금 시각
    private func previewMenu() -> NSMenuItem {
        let root = NSMenuItem(title: "장면 미리보기", action: nil, keyEquivalent: "")
        let menu = NSMenu()
        let now = item("지금 시각", #selector(preview(_:)))
        menu.addItem(now)
        for season in ["spring", "summer", "autumn", "winter"] {
            menu.addItem(.separator())
            for time in ["morning", "afternoon", "dusk", "night"] {
                let scene = item("\(season) · \(time)", #selector(preview(_:)))
                scene.representedObject = [time, season]
                menu.addItem(scene)
            }
        }
        root.submenu = menu
        return root
    }

    @objc private func preview(_ sender: NSMenuItem) {
        let scene = sender.representedObject as? [String]
        stage.preview(time: scene?[0], season: scene?[1])
    }
    #endif
}
