import AppKit

final class AppDelegate: NSObject, NSApplicationDelegate, NSPopoverDelegate {
    private var statusItem: NSStatusItem!
    private let hud = HUD()
    private let panel = PanelController()
    private let popover = NSPopover()
    private let overlay = MissionControlOverlay()
    private let updates = UpdateChecker()
    private var lastSpaceKey: String?

    func applicationDidFinishLaunching(_ notification: Notification) {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        statusItem.button?.target = self
        statusItem.button?.action = #selector(togglePanel)

        popover.behavior = .transient
        popover.animates = false
        popover.contentViewController = panel
        popover.delegate = self

        panel.onRequestClose = { [weak self] in self?.popover.performClose(nil) }
        panel.onNamesChanged = { [weak self] in self?.refreshTitle() }
        panel.onSwitch = { [weak self] n in
            self?.popover.performClose(nil)
            // パネルが閉じきってからキーを送る
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
                if case .failure(let failure) = Switcher.switchTo(desktop: n) {
                    Alerts.switchFailed(failure)
                }
            }
        }

        NSWorkspace.shared.notificationCenter.addObserver(
            self, selector: #selector(spaceDidChange),
            name: NSWorkspace.activeSpaceDidChangeNotification, object: nil)

        lastSpaceKey = Spaces.current()?.key
        refreshTitle()

        overlay.isEnabled = Prefs.overlayMissionControl
        overlay.start()
        panel.onOverlayChanged = { [weak self] on in self?.overlay.isEnabled = on }

        // 新しい版が出ていたら、パネルに知らせを出す
        updates.onChange = { [weak self] in self?.panel.newerVersion = self?.updates.newerVersion }
        updates.start()
    }

    // MARK: - デスクトップの変化

    @objc private func spaceDidChange() {
        // 通知直後はまだ情報が古いことがあるので少し待ってから読む
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) { [self] in
            guard let space = Spaces.current() else { return }
            if popover.isShown { popover.performClose(nil) }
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

    // MARK: - パネル

    @objc private func togglePanel() {
        if popover.isShown {
            popover.performClose(nil)
            return
        }
        guard let button = statusItem.button else { return }
        panel.reload()
        // 入力（日本語の変換を含む）を受けるため、アプリを前に出してから開く
        NSApp.activate(ignoringOtherApps: true)
        popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
        popover.contentViewController?.view.window?.makeKey()
        panel.focusField()
    }

    func popoverDidClose(_ notification: Notification) {
        // Enter を押さずに閉じても、打った名前は保存する（Esc のときだけ保存しない）
        panel.commit()
        refreshTitle()
    }
}
