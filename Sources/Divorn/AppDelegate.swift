import AppKit
import ServiceManagement

final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate {
    private var statusItem: NSStatusItem!
    private let hud = HUD()
    private var lastSpaceKey: String?

    func applicationDidFinishLaunching(_ notification: Notification) {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        let menu = NSMenu()
        menu.delegate = self
        statusItem.menu = menu

        NSWorkspace.shared.notificationCenter.addObserver(
            self, selector: #selector(spaceDidChange),
            name: NSWorkspace.activeSpaceDidChangeNotification, object: nil)

        lastSpaceKey = Spaces.current()?.key
        refreshTitle()
    }

    // MARK: - デスクトップの変化

    @objc private func spaceDidChange() {
        // 通知直後はまだ情報が古いことがあるので少し待ってから読む
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) { [self] in
            guard let space = Spaces.current() else { return }
            refreshTitle()
            if space.key != lastSpaceKey, Prefs.showHUD {
                hud.show(NameStore.name(for: space))
            }
            lastSpaceKey = space.key
        }
    }

    private func refreshTitle() {
        guard let button = statusItem.button else { return }
        if let space = Spaces.current() {
            button.title = NameStore.name(for: space)
        } else {
            button.title = "Divorn"
        }
    }

    // MARK: - メニュー（開くたびに作り直す）

    func menuNeedsUpdate(_ menu: NSMenu) {
        menu.removeAllItems()
        let spaces = Spaces.all()

        let header = NSMenuItem(title: "デスクトップ", action: nil, keyEquivalent: "")
        header.isEnabled = false
        menu.addItem(header)

        for space in spaces {
            let label: String
            if let n = space.desktopNumber {
                label = "\(n).  \(NameStore.name(for: space))"
            } else {
                label = "     \(NameStore.name(for: space))（フルスクリーン）"
            }
            let item = NSMenuItem(title: label, action: #selector(switchToSpace(_:)), keyEquivalent: "")
            item.target = self
            item.state = space.isCurrent ? .on : .off
            item.representedObject = space.desktopNumber
            item.isEnabled = space.desktopNumber != nil
            menu.addItem(item)
        }

        menu.addItem(.separator())

        let rename = NSMenuItem(title: "このデスクトップの名前を変更…", action: #selector(renameCurrent), keyEquivalent: "r")
        rename.target = self
        menu.addItem(rename)

        let renameOther = NSMenuItem(title: "名前を変更", action: nil, keyEquivalent: "")
        let sub = NSMenu()
        for space in spaces where !space.isFullscreen {
            let item = NSMenuItem(title: "\(space.desktopNumber ?? 0).  \(NameStore.name(for: space))",
                                  action: #selector(renameFromMenu(_:)), keyEquivalent: "")
            item.target = self
            item.representedObject = space.key
            sub.addItem(item)
        }
        renameOther.submenu = sub
        menu.addItem(renameOther)

        menu.addItem(.separator())

        let hudItem = NSMenuItem(title: "切り替え時に名前を表示", action: #selector(toggleHUD), keyEquivalent: "")
        hudItem.target = self
        hudItem.state = Prefs.showHUD ? .on : .off
        menu.addItem(hudItem)

        let login = NSMenuItem(title: "ログイン時に起動", action: #selector(toggleLogin), keyEquivalent: "")
        login.target = self
        login.state = SMAppService.mainApp.status == .enabled ? .on : .off
        menu.addItem(login)

        if (UserDefaults(suiteName: "com.apple.dock")?.object(forKey: "mru-spaces") as? Bool) ?? true {
            let warn = NSMenuItem(title: "⚠︎ デスクトップの自動並べ替えがオンです", action: #selector(openMissionControlSettings), keyEquivalent: "")
            warn.target = self
            menu.addItem(warn)
        }

        menu.addItem(.separator())
        menu.addItem(NSMenuItem(title: "Divorn を終了", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q"))
    }

    // MARK: - アクション

    @objc private func switchToSpace(_ sender: NSMenuItem) {
        guard let n = sender.representedObject as? Int else { return }
        // メニューが閉じきってからキーを送る
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) { [self] in
            switch Switcher.switchTo(desktop: n) {
            case .success: break
            case .failure(.shortcutDisabled(let n)):
                showAlert(
                    "「デスクトップ \(n)へ切り替え」のショートカットがオフになっています",
                    "システム設定 → キーボード → キーボードショートカット → Mission Control で、" +
                    "「デスクトップ 1〜\(max(n, 2))へ切り替え」にチェックを入れてください。\nDivorn はそのショートカットを使って切り替えます。",
                    openURL: "x-apple.systempreferences:com.apple.Keyboard-Settings.extension")
            case .failure(.noAccessibility):
                showAlert(
                    "アクセシビリティの許可が必要です",
                    "システム設定 → プライバシーとセキュリティ → アクセシビリティ で Divorn をオンにしてください。\n" +
                    "（アプリを作り直すと許可が外れることがあります。その場合は一度削除して追加し直してください）",
                    openURL: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility")
            }
        }
    }

    @objc private func renameCurrent() {
        guard let space = Spaces.current() else { return }
        rename(space)
    }

    @objc private func renameFromMenu(_ sender: NSMenuItem) {
        guard let key = sender.representedObject as? String,
              let space = Spaces.all().first(where: { $0.key == key }) else { return }
        rename(space)
    }

    private func rename(_ space: Space) {
        NSApp.activate(ignoringOtherApps: true)
        let alert = NSAlert()
        alert.messageText = "デスクトップの名前"
        alert.informativeText = space.desktopNumber.map { "デスクトップ \($0) の名前を入力してください。空にすると元に戻ります。" } ?? ""
        let field = NSTextField(frame: NSRect(x: 0, y: 0, width: 260, height: 24))
        field.stringValue = NameStore.name(for: space)
        field.placeholderString = NameStore.defaultName(for: space)
        alert.accessoryView = field
        alert.addButton(withTitle: "保存")
        alert.addButton(withTitle: "キャンセル")
        alert.window.initialFirstResponder = field
        if alert.runModal() == .alertFirstButtonReturn {
            NameStore.setName(field.stringValue, for: space)
            refreshTitle()
        }
    }

    @objc private func toggleHUD() {
        Prefs.showHUD.toggle()
    }

    @objc private func toggleLogin() {
        do {
            if SMAppService.mainApp.status == .enabled {
                try SMAppService.mainApp.unregister()
            } else {
                try SMAppService.mainApp.register()
            }
        } catch {
            showAlert("ログイン項目を変更できませんでした", error.localizedDescription, openURL: nil)
        }
    }

    @objc private func openMissionControlSettings() {
        NSWorkspace.shared.open(URL(string: "x-apple.systempreferences:com.apple.Desktop-Settings.extension")!)
    }

    private func showAlert(_ title: String, _ message: String, openURL: String?) {
        NSApp.activate(ignoringOtherApps: true)
        let alert = NSAlert()
        alert.messageText = title
        alert.informativeText = message
        if openURL != nil {
            alert.addButton(withTitle: "設定を開く")
            alert.addButton(withTitle: "閉じる")
        }
        if alert.runModal() == .alertFirstButtonReturn, let s = openURL, let url = URL(string: s) {
            NSWorkspace.shared.open(url)
        }
    }
}
