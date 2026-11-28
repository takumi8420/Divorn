import AppKit
import ApplicationServices

/// デスクトップの切り替え。
/// 公開 API がないので、システム設定の「デスクトップ N へ切り替え」ショートカットを
/// キー入力として送る。そのショートカットが有効になっている必要がある。
enum Switcher {
    enum Failure: Error {
        case shortcutDisabled(Int)
        case noAccessibility
    }

    /// システム設定に登録されているショートカット（キーコードと修飾キー）を読む
    /// 「デスクトップ 1」は ID 118、以降 1 ずつ増える（16 まで）
    private static func shortcut(forDesktop n: Int) -> (keyCode: CGKeyCode, flags: CGEventFlags)? {
        guard (1...16).contains(n),
              let all = CFPreferencesCopyAppValue("AppleSymbolicHotKeys" as CFString,
                                                  "com.apple.symbolichotkeys" as CFString) as? [String: Any],
              let entry = all[String(117 + n)] as? [String: Any],
              (entry["enabled"] as? Bool) == true,
              let value = entry["value"] as? [String: Any],
              let params = value["parameters"] as? [Int], params.count == 3
        else { return nil }
        return (CGKeyCode(params[1]), CGEventFlags(rawValue: UInt64(params[2])))
    }

    static func hasAccessibility(prompt: Bool) -> Bool {
        let opts = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: prompt] as CFDictionary
        return AXIsProcessTrustedWithOptions(opts)
    }

    static func switchTo(desktop n: Int) -> Result<Void, Failure> {
        guard let sc = shortcut(forDesktop: n) else { return .failure(.shortcutDisabled(n)) }
        guard hasAccessibility(prompt: true) else { return .failure(.noAccessibility) }

        let src = CGEventSource(stateID: .hidSystemState)
        let down = CGEvent(keyboardEventSource: src, virtualKey: sc.keyCode, keyDown: true)
        let up = CGEvent(keyboardEventSource: src, virtualKey: sc.keyCode, keyDown: false)
        down?.flags = sc.flags
        up?.flags = sc.flags
        down?.post(tap: .cghidEventTap)
        up?.post(tap: .cghidEventTap)
        return .success(())
    }
}
