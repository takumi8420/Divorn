import AppKit

enum Alerts {
    static func show(_ title: String, _ message: String, openURL: String? = nil) {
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

    static func switchFailed(_ failure: Switcher.Failure) {
        switch failure {
        case .shortcutDisabled(let n):
            show("「デスクトップ \(n)へ切り替え」のショートカットがオフになっています",
                 "システム設定 → キーボード → キーボードショートカット → Mission Control で、" +
                 "「デスクトップ 1〜\(max(n, 2))へ切り替え」にチェックを入れてください。\nDivorn はそのショートカットを使って切り替えます。",
                 openURL: "x-apple.systempreferences:com.apple.Keyboard-Settings.extension")
        case .noAccessibility:
            show("アクセシビリティの許可が必要です",
                 "システム設定 → プライバシーとセキュリティ → アクセシビリティ で Divorn をオンにしてください。\n" +
                 "（アプリを作り直すと許可が外れることがあります。その場合は一度削除して追加し直してください）",
                 openURL: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility")
        }
    }
}
