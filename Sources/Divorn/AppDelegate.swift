import AppKit
import ServiceManagement

final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate, NSTextFieldDelegate {
    private var statusItem: NSStatusItem!
    private let hud = HUD()
    private var lastSpaceKey: String?
    // メニューを開いている間の、名前の編集欄とその対象
    private var nameField: NSTextField?
    private var editingSpaceKey: String?
    private var nameEditCancelled = false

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

        // いちばん上に、今のデスクトップの名前の編集欄を置く（開いたらすぐ打てる）
        if let current = spaces.first(where: \.isCurrent) {
            menu.addItem(makeNameFieldItem(for: current))
            menu.addItem(.separator())
        }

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

        let renameOther = NSMenuItem(title: "ほかのデスクトップの名前を変更", action: nil, keyEquivalent: "")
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

    // MARK: - メニューの中の名前の編集欄

    private func makeNameFieldItem(for space: Space) -> NSMenuItem {
        let container = NSView(frame: NSRect(x: 0, y: 0, width: 280, height: 58))

        let caption = NSTextField(labelWithString: space.desktopNumber.map { "デスクトップ \($0) の名前" } ?? "このデスクトップの名前")
        caption.font = .systemFont(ofSize: NSFont.smallSystemFontSize)
        caption.textColor = .secondaryLabelColor
        caption.frame = NSRect(x: 14, y: 34, width: 252, height: 16)

        let field = NameField(frame: NSRect(x: 14, y: 8, width: 252, height: 24))
        field.stringValue = NameStore.name(for: space)
        field.placeholderString = NameStore.defaultName(for: space)
        field.bezelStyle = .roundedBezel
        field.focusRingType = .default
        field.target = self
        field.action = #selector(nameFieldSubmitted(_:))
        field.delegate = self

        container.addSubview(caption)
        container.addSubview(field)

        nameField = field
        editingSpaceKey = space.key
        nameEditCancelled = false

        let item = NSMenuItem()
        item.view = container
        return item
    }

    func menuWillOpen(_ menu: NSMenu) {
        // メニューのウィンドウができてから、編集欄にカーソルを置いて全体を選ぶ
        // （そのまま打てば置き換わる）
        DispatchQueue.main.async { [weak self] in
            guard let field = self?.nameField, let window = field.window else { return }
            window.makeFirstResponder(field)
            field.currentEditor()?.selectAll(nil)
        }
    }

    func menuDidClose(_ menu: NSMenu) {
        // Enter を押さずに閉じても、打った名前は保存する（Esc のときだけ保存しない）
        commitNameField()
    }

    @objc private func nameFieldSubmitted(_ sender: NSTextField) {
        commitNameField()
        statusItem.menu?.cancelTracking()
    }

    private func commitNameField() {
        defer {
            nameField = nil
            editingSpaceKey = nil
            nameEditCancelled = false
        }
        guard let field = nameField, let key = editingSpaceKey, !nameEditCancelled,
              let space = Spaces.all().first(where: { $0.key == key }) else { return }
        if field.stringValue != NameStore.name(for: space) {
            NameStore.setName(field.stringValue, for: space)
        }
        refreshTitle()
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

    // Esc で閉じたときは、打った名前を保存しない
    func control(_ control: NSControl, textView: NSTextView, doCommandBy commandSelector: Selector) -> Bool {
        if commandSelector == #selector(NSResponder.cancelOperation(_:)) {
            nameEditCancelled = true
            statusItem.menu?.cancelTracking()
            return true
        }
        return false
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
