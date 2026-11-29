import AppKit
import ServiceManagement

/// メニューバーの名前を押したときに出すパネルの中身。
/// メニュー（NSMenu）の中の入力欄では日本語の入力ができないため、ふつうのウィンドウであるポップオーバーにしている。
final class PanelController: NSViewController, NSTextFieldDelegate {
    /// デスクトップ N へ切り替えたいとき
    var onSwitch: ((Int) -> Void)?
    /// パネルを閉じたいとき
    var onRequestClose: (() -> Void)?
    /// 名前が変わったとき（メニューバーの表示を直す）
    var onNamesChanged: (() -> Void)?
    /// Mission Control に名前を重ねる設定が変わったとき
    var onOverlayChanged: ((Bool) -> Void)?
    /// 新しい版の番号（あればパネルに知らせを出す）
    var newerVersion: String?

    private let caption = NSTextField(labelWithString: "")
    let field = NameField()
    private let list = NSStackView()
    private let hudCheck = NSButton(checkboxWithTitle: "切り替え時に名前を表示", target: nil, action: nil)
    private let loginCheck = NSButton(checkboxWithTitle: "ログイン時に起動", target: nil, action: nil)
    private let overlayCheck = NSButton(checkboxWithTitle: "Mission Control に名前を重ねる（試作）", target: nil, action: nil)
    private let warnButton = NSButton(title: "⚠︎ デスクトップの自動並べ替えがオンです", target: nil, action: nil)
    private let updateButton = NSButton(title: "", target: nil, action: nil)
    private let versionLabel = NSTextField(labelWithString: "")

    private var editingKey: String?
    private var cancelled = false

    private let width: CGFloat = 300

    override func loadView() {
        caption.font = .systemFont(ofSize: NSFont.smallSystemFontSize)
        caption.textColor = .secondaryLabelColor

        field.font = .systemFont(ofSize: 15)
        field.bezelStyle = .roundedBezel
        field.delegate = self
        field.target = self
        field.action = #selector(fieldSubmitted)

        let listHeader = NSTextField(labelWithString: "デスクトップ")
        listHeader.font = .systemFont(ofSize: NSFont.smallSystemFontSize)
        listHeader.textColor = .secondaryLabelColor

        list.orientation = .vertical
        list.alignment = .leading
        list.spacing = 0

        hudCheck.target = self
        hudCheck.action = #selector(toggleHUD)
        loginCheck.target = self
        loginCheck.action = #selector(toggleLogin)
        overlayCheck.target = self
        overlayCheck.action = #selector(toggleOverlay)
        warnButton.isBordered = false
        warnButton.contentTintColor = .systemOrange
        warnButton.target = self
        warnButton.action = #selector(openMissionControlSettings)

        updateButton.isBordered = false
        updateButton.contentTintColor = .systemBlue
        updateButton.target = self
        updateButton.action = #selector(openReleases)
        updateButton.toolTip = "Homebrew で入れた場合は、ターミナルで brew upgrade --cask divorn を実行すると更新できます"
        versionLabel.font = .systemFont(ofSize: NSFont.smallSystemFontSize)
        versionLabel.textColor = .tertiaryLabelColor
        versionLabel.stringValue = "版 \(UpdateChecker.currentVersion)"

        let quit = NSButton(title: "Divorn を終了", target: NSApp, action: #selector(NSApplication.terminate(_:)))
        quit.isBordered = false
        quit.contentTintColor = .secondaryLabelColor
        quit.font = .systemFont(ofSize: NSFont.smallSystemFontSize)

        let stack = NSStackView(views: [
            caption, field,
            separator(),
            listHeader, list,
            separator(),
            hudCheck, overlayCheck, loginCheck, warnButton, updateButton,
            separator(),
            footer(quit),
        ])
        stack.orientation = .vertical
        stack.alignment = .leading
        stack.spacing = 6
        stack.edgeInsets = NSEdgeInsets(top: 14, left: 14, bottom: 10, right: 14)
        stack.setCustomSpacing(10, after: field)
        stack.translatesAutoresizingMaskIntoConstraints = false

        let root = NSView()
        root.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.leadingAnchor.constraint(equalTo: root.leadingAnchor),
            stack.trailingAnchor.constraint(equalTo: root.trailingAnchor),
            stack.topAnchor.constraint(equalTo: root.topAnchor),
            stack.bottomAnchor.constraint(equalTo: root.bottomAnchor),
            root.widthAnchor.constraint(equalToConstant: width),
            field.widthAnchor.constraint(equalToConstant: width - 28),
            list.widthAnchor.constraint(equalToConstant: width - 28),
        ])
        view = root
    }

    /// 終了のボタンと、今の版の番号を横に並べる
    private func footer(_ quit: NSButton) -> NSView {
        let row = NSStackView(views: [quit, NSView(), versionLabel])
        row.orientation = .horizontal
        row.translatesAutoresizingMaskIntoConstraints = false
        row.widthAnchor.constraint(equalToConstant: width - 28).isActive = true
        return row
    }

    private func separator() -> NSView {
        let box = NSBox()
        box.boxType = .separator
        box.translatesAutoresizingMaskIntoConstraints = false
        box.widthAnchor.constraint(equalToConstant: width - 28).isActive = true
        return box
    }

    // MARK: - 中身の更新

    /// 開く前に呼ぶ。今のデスクトップを編集の対象にして、一覧を作り直す
    func reload() {
        _ = view
        cancelled = false
        let spaces = Spaces.all()
        if let current = spaces.first(where: \.isCurrent) {
            startEditing(current)
        }
        rebuildList(spaces)
        hudCheck.state = Prefs.showHUD ? .on : .off
        overlayCheck.state = Prefs.overlayMissionControl ? .on : .off
        loginCheck.state = SMAppService.mainApp.status == .enabled ? .on : .off
        let mru = (UserDefaults(suiteName: "com.apple.dock")?.object(forKey: "mru-spaces") as? Bool) ?? true
        warnButton.isHidden = !mru
        updateButton.isHidden = newerVersion == nil
        updateButton.title = "⬆︎ 新しい版 \(newerVersion ?? "") が出ています"
        view.layoutSubtreeIfNeeded()
        preferredContentSize = view.fittingSize
    }

    private func startEditing(_ space: Space) {
        editingKey = space.key
        caption.stringValue = space.desktopNumber.map { "デスクトップ \($0) の名前" } ?? "このデスクトップの名前"
        field.stringValue = NameStore.name(for: space)
        field.placeholderString = NameStore.defaultName(for: space)
    }

    private func rebuildList(_ spaces: [Space]) {
        list.arrangedSubviews.forEach { $0.removeFromSuperview() }
        for space in spaces {
            let name = NameStore.name(for: space)
            let title: String
            if let n = space.desktopNumber {
                title = "\(space.isCurrent ? "✓" : "  ")  \(n).  \(name)"
            } else {
                title = "      \(name)（フルスクリーン）"
            }
            let go = NSButton(title: title, target: self, action: #selector(switchClicked(_:)))
            go.isBordered = false
            go.alignment = .left
            go.contentTintColor = .labelColor
            go.font = .systemFont(ofSize: 13, weight: space.isCurrent ? .semibold : .regular)
            go.tag = space.desktopNumber ?? 0
            go.isEnabled = space.desktopNumber != nil
            go.toolTip = space.desktopNumber.map { "デスクトップ \($0) へ切り替える" }

            let edit = NSButton(image: NSImage(systemSymbolName: "pencil", accessibilityDescription: "名前を変更")!,
                                target: self, action: #selector(editClicked(_:)))
            edit.isBordered = false
            edit.contentTintColor = .secondaryLabelColor
            edit.identifier = NSUserInterfaceItemIdentifier(space.key)
            edit.toolTip = "この名前を変更"
            edit.isHidden = space.isFullscreen

            let row = NSStackView(views: [go, NSView(), edit])
            row.orientation = .horizontal
            row.translatesAutoresizingMaskIntoConstraints = false
            row.heightAnchor.constraint(equalToConstant: 24).isActive = true
            row.widthAnchor.constraint(equalToConstant: width - 28).isActive = true
            list.addArrangedSubview(row)
        }
    }

    // MARK: - 入力欄

    /// 入力欄にカーソルを置き、名前全体を選ぶ（そのまま打てば置き換わる）
    func focusField() {
        view.window?.makeFirstResponder(field)
        field.currentEditor()?.selectAll(nil)
    }

    /// 打った名前を保存する。Esc で閉じたときは保存しない
    func commit() {
        guard !cancelled, let key = editingKey,
              let space = Spaces.all().first(where: { $0.key == key }) else { return }
        if field.stringValue != NameStore.name(for: space) {
            NameStore.setName(field.stringValue, for: space)
            onNamesChanged?()
        }
    }

    @objc private func fieldSubmitted() {
        // 変換中の Enter は確定に使われ、ここには来ない
        commit()
        onRequestClose?()
    }

    func control(_ control: NSControl, textView: NSTextView, doCommandBy commandSelector: Selector) -> Bool {
        if commandSelector == #selector(NSResponder.cancelOperation(_:)) {
            cancelled = true
            onRequestClose?()
            return true
        }
        return false
    }

    // MARK: - ボタン

    @objc private func switchClicked(_ sender: NSButton) {
        guard sender.tag > 0 else { return }
        commit()
        onSwitch?(sender.tag)
    }

    @objc private func editClicked(_ sender: NSButton) {
        guard let key = sender.identifier?.rawValue,
              let space = Spaces.all().first(where: { $0.key == key }) else { return }
        commit()
        rebuildList(Spaces.all())
        startEditing(space)
        focusField()
    }

    @objc private func toggleHUD() {
        Prefs.showHUD = hudCheck.state == .on
    }

    @objc private func toggleOverlay() {
        Prefs.overlayMissionControl = overlayCheck.state == .on
        onOverlayChanged?(Prefs.overlayMissionControl)
        if Prefs.overlayMissionControl, !Switcher.hasAccessibility(prompt: true) {
            Alerts.show("アクセシビリティの許可が必要です",
                        "Mission Control のラベルの位置を読むために使います。システム設定 → プライバシーとセキュリティ → アクセシビリティ で Divorn をオンにしてください。",
                        openURL: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility")
        }
    }

    @objc private func toggleLogin() {
        do {
            if loginCheck.state == .on {
                try SMAppService.mainApp.register()
            } else {
                try SMAppService.mainApp.unregister()
            }
        } catch {
            loginCheck.state = SMAppService.mainApp.status == .enabled ? .on : .off
            Alerts.show("ログイン項目を変更できませんでした", error.localizedDescription)
        }
    }

    @objc private func openReleases() {
        onRequestClose?()
        NSWorkspace.shared.open(UpdateChecker.releasesPage)
    }

    @objc private func openMissionControlSettings() {
        onRequestClose?()
        NSWorkspace.shared.open(URL(string: "x-apple.systempreferences:com.apple.Desktop-Settings.extension")!)
    }
}
