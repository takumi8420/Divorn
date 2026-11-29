import AppKit
import ApplicationServices

/// Mission Control の上部に並ぶ「デスクトップ1」などのラベルの上に、Divorn で付けた名前を重ねて表示する（試作）。
///
/// macOS にはこのラベルを書き換える方法がないため、Dock のアクセシビリティの情報から
/// 各ラベルの位置と大きさを読み、その真上に自前の小さなウィンドウを置いて覆う。
/// アクセシビリティの許可が要る。Dock の中身の構成（mc → mc.display → mc.spaces.list）は
/// 公開された仕様ではないので、macOS のアップデートで効かなくなることがある。
final class MissionControlOverlay {
    private var dockApp: AXUIElement?
    private var dockPID: pid_t = 0
    private var observer: AXObserver?
    private var slowTimer: Timer?
    private var fastTimer: Timer?
    private var labels: [NSPanel] = []

    var isEnabled: Bool = true {
        didSet { if !isEnabled { stopTracking() } }
    }

    func start() {
        attachToDock()
        // Dock の通知を受けられなかったときの備えとして、ゆっくり見張る
        slowTimer = Timer(timeInterval: 0.4, repeats: true) { [weak self] _ in self?.checkOpen() }
        RunLoop.main.add(slowTimer!, forMode: .common)

        // Dock が再起動したら付け直す
        NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.didLaunchApplicationNotification, object: nil, queue: .main
        ) { [weak self] note in
            let app = note.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication
            if app?.bundleIdentifier == "com.apple.dock" { self?.attachToDock() }
        }
    }

    // MARK: - Dock を見張る

    private func attachToDock() {
        guard let dock = NSRunningApplication.runningApplications(withBundleIdentifier: "com.apple.dock").first else { return }
        dockPID = dock.processIdentifier
        let app = AXUIElementCreateApplication(dockPID)
        AXUIElementSetMessagingTimeout(app, 0.25)
        dockApp = app

        // Mission Control の開閉で Dock が出す通知（非公開。受けられなくても、ゆっくりの見張りで拾う）
        var obs: AXObserver?
        let callback: AXObserverCallback = { _, _, _, refcon in
            guard let refcon else { return }
            let me = Unmanaged<MissionControlOverlay>.fromOpaque(refcon).takeUnretainedValue()
            DispatchQueue.main.async { me.checkOpen() }
        }
        guard AXObserverCreate(dockPID, callback, &obs) == .success, let obs else { return }
        let refcon = Unmanaged.passUnretained(self).toOpaque()
        for name in ["AXExposeShowAllWindows", "AXExposeShowFrontWindows", "AXExposeShowDesktop", "AXExposeExit"] {
            AXObserverAddNotification(obs, app, name as CFString, refcon)
        }
        CFRunLoopAddSource(CFRunLoopGetMain(), AXObserverGetRunLoopSource(obs), .commonModes)
        observer = obs
    }

    /// Mission Control が開いているか確かめ、開いていれば位置を細かく追う
    private func checkOpen() {
        guard isEnabled, AXIsProcessTrusted(), let dockApp else {
            stopTracking()
            return
        }
        if missionControlElement(dockApp) != nil {
            if fastTimer == nil {
                fastTimer = Timer(timeInterval: 1.0 / 30.0, repeats: true) { [weak self] _ in self?.update() }
                RunLoop.main.add(fastTimer!, forMode: .common)
            }
            update()
        } else {
            stopTracking()
        }
    }

    private func stopTracking() {
        fastTimer?.invalidate()
        fastTimer = nil
        labels.forEach { $0.orderOut(nil) }
    }

    // MARK: - 位置を読んで重ねる

    private func update() {
        guard let dockApp, let mc = missionControlElement(dockApp) else {
            stopTracking()
            return
        }
        // 各ディスプレイのスペースバーのボタン（デスクトップの並び順）
        // 畳まれているとき、ボタンの位置はスペースバーの高さぶん上（画面の外）にずれて返ってくるので、その高さも持っておく
        let buttons = children(mc)
            .filter { identifier($0) == "mc.display" }
            .flatMap { display -> [(AXUIElement, CGFloat)] in
                guard let list = find(display, id: "mc.spaces.list") else { return [] }
                let barHeight = find(display, id: "mc.spaces").flatMap(frame)?.height ?? 72
                return children(list).filter { role($0) == kAXButtonRole as String }.map { ($0, barHeight) }
            }
        let spaces = Spaces.all()
        guard buttons.count == spaces.count else {
            labels.forEach { $0.orderOut(nil) }
            return
        }

        var used = 0
        for ((button, barHeight), space) in zip(buttons, spaces) {
            // 見た目をそろえるため、名前を付けていないデスクトップにも札を被せる
            guard let rect = frame(button), rect.width > 0 else { continue }
            let label = labelWindow(at: used)
            used += 1
            // 本物のラベルの文字（「デスクトップ2」やアプリ名）。隠すのに要る幅を出すのにも使う
            let original = value(button, kAXTitleAttribute) as? String ?? "デスクトップ \(space.desktopNumber ?? 0)"
            // フルスクリーンで名前がないときは、macOS の出すアプリ名をそのまま使う
            let custom = NameStore.name(for: space) != NameStore.defaultName(for: space)
            let name = custom ? NameStore.name(for: space) : (space.isFullscreen ? original : NameStore.defaultName(for: space))
            place(label, name: name, original: original,
                  over: labelRect(for: rect, barHeight: barHeight), isCurrent: space.isCurrent)
        }
        for i in used..<labels.count { labels[i].orderOut(nil) }
    }

    /// ボタンの枠から、本物のラベル（「デスクトップ1」などの文字）がある場所を出す。
    /// スペースバーが畳まれているときはボタン＝ラベル（ただし位置はバーの高さぶん上にずれて返る）。
    /// 広がっているときはボタン＝サムネイルで、ラベルはその下（下端から 3〜23pt ほど）に描かれる
    private func labelRect(for button: CGRect, barHeight: CGFloat) -> CGRect {
        guard button.height > 32 else {
            // 畳まれているとき：返ってくる位置はバーの高さぶん上にずれている
            return button.minY < 0 ? button.offsetBy(dx: 0, dy: barHeight) : button
        }
        // サムネイルの下の文字より少し下に置く（ユーザーの依頼で下げた）
        return CGRect(x: button.minX, y: button.maxY + 6, width: button.width, height: 20)
    }

    /// 画面の左上を原点とするアクセシビリティの座標を、AppKit の座標（左下が原点）に直して置く
    /// 札は、自分の名前と本物のラベルの文字の、広いほうに合わせた最小の大きさにする（本物の文字がはみ出さない幅）
    /// バーが畳まれているとき、今のデスクトップには macOS が明るい枠を描く。小さな札だと枠がはみ出して
    /// ずれて見えるので、今のデスクトップだけは枠ごと覆い、明るめの色にして「今いる」ことを示す
    private func place(_ panel: NSPanel, name: String, original: String, over axRect: CGRect, isCurrent: Bool) {
        guard let field = panel.contentView?.subviews.first as? NSTextField else { return }
        if field.stringValue != name { field.stringValue = name }
        let primaryHeight = NSScreen.screens.first?.frame.height ?? 0
        let originalWidth = (original as NSString).size(withAttributes: [.font: NSFont.systemFont(ofSize: 13)]).width
        var width = ceil(max(field.intrinsicContentSize.width, originalWidth) + 14)
        var height: CGFloat = 22
        let coversHighlight = isCurrent && axRect.height > 22 && axRect.height <= 32
        if coversHighlight {
            width = max(width, axRect.width + 20)  // macOS の枠はボタンの枠より左右に 8pt ほど広い
            height = axRect.height + 4
        }
        let x = axRect.midX - width / 2
        let y = primaryHeight - axRect.midY - height / 2
        let target = NSRect(x: x, y: y, width: width, height: height)
        let color = NSColor(white: coversHighlight ? 0.32 : 0.12, alpha: 1.0).cgColor
        if let layer = panel.contentView?.layer, layer.backgroundColor != color {
            layer.backgroundColor = color
            layer.cornerRadius = coversHighlight ? 9 : 6
        }
        if panel.frame != target { panel.setFrame(target, display: true) }
        if !panel.isVisible { panel.orderFrontRegardless() }
    }

    private func labelWindow(at index: Int) -> NSPanel {
        if index < labels.count { return labels[index] }
        let panel = NSPanel(contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel],
                            backing: .buffered, defer: true)
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = false
        panel.ignoresMouseEvents = true  // 押したら下の本物のラベルに届く
        panel.level = NSWindow.Level(rawValue: Int(CGWindowLevelForKey(.assistiveTechHighWindow)))
        panel.collectionBehavior = [.canJoinAllSpaces, .stationary, .fullScreenAuxiliary, .ignoresCycle]

        let bg = NSView()
        bg.wantsLayer = true
        // 透けると下の「デスクトップ2」などの文字が見えてしまうので、不透明にする
        bg.layer?.backgroundColor = NSColor(white: 0.12, alpha: 1.0).cgColor
        bg.layer?.cornerRadius = 6
        let field = NSTextField(labelWithString: "")
        field.font = .systemFont(ofSize: 12, weight: .medium)
        field.textColor = .white
        field.alignment = .center
        field.translatesAutoresizingMaskIntoConstraints = false
        bg.addSubview(field)
        NSLayoutConstraint.activate([
            field.centerXAnchor.constraint(equalTo: bg.centerXAnchor),
            field.centerYAnchor.constraint(equalTo: bg.centerYAnchor),
        ])
        panel.contentView = bg
        labels.append(panel)
        return panel
    }

    // MARK: - アクセシビリティの小道具

    private func missionControlElement(_ app: AXUIElement) -> AXUIElement? {
        children(app).first { identifier($0) == "mc" }
    }

    private func find(_ element: AXUIElement, id: String, depth: Int = 0) -> AXUIElement? {
        if identifier(element) == id { return element }
        guard depth < 4 else { return nil }
        for child in children(element) {
            if let hit = find(child, id: id, depth: depth + 1) { return hit }
        }
        return nil
    }

    private func value(_ e: AXUIElement, _ attr: String) -> AnyObject? {
        var v: AnyObject?
        return AXUIElementCopyAttributeValue(e, attr as CFString, &v) == .success ? v : nil
    }

    private func children(_ e: AXUIElement) -> [AXUIElement] {
        value(e, kAXChildrenAttribute) as? [AXUIElement] ?? []
    }

    private func identifier(_ e: AXUIElement) -> String? {
        value(e, kAXIdentifierAttribute) as? String
    }

    private func role(_ e: AXUIElement) -> String? {
        value(e, kAXRoleAttribute) as? String
    }

    private func frame(_ e: AXUIElement) -> CGRect? {
        guard let p = value(e, kAXPositionAttribute), let s = value(e, kAXSizeAttribute) else { return nil }
        var point = CGPoint.zero, size = CGSize.zero
        AXValueGetValue(p as! AXValue, .cgPoint, &point)
        AXValueGetValue(s as! AXValue, .cgSize, &size)
        return CGRect(origin: point, size: size)
    }
}
