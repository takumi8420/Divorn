import AppKit

/// デスクトップの名前を UserDefaults に保存する
enum NameStore {
    private static let key = "spaceNames"

    static func name(for space: Space) -> String {
        if let saved = (UserDefaults.standard.dictionary(forKey: key) as? [String: String])?[space.key],
           !saved.isEmpty {
            return saved
        }
        return defaultName(for: space)
    }

    static func defaultName(for space: Space) -> String {
        if space.isFullscreen {
            return NSWorkspace.shared.frontmostApplication?.localizedName ?? "フルスクリーン"
        }
        return "デスクトップ \(space.desktopNumber ?? 0)"
    }

    static func setName(_ name: String, for space: Space) {
        var names = (UserDefaults.standard.dictionary(forKey: key) as? [String: String]) ?? [:]
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        names[space.key] = trimmed.isEmpty ? nil : trimmed
        UserDefaults.standard.set(names, forKey: key)
    }
}

enum Prefs {
    static var showHUD: Bool {
        get { UserDefaults.standard.object(forKey: "showHUD") as? Bool ?? true }
        set { UserDefaults.standard.set(newValue, forKey: "showHUD") }
    }

    /// Mission Control のラベルに名前を重ねる（試作）
    static var overlayMissionControl: Bool {
        get { UserDefaults.standard.object(forKey: "overlayMissionControl") as? Bool ?? true }
        set { UserDefaults.standard.set(newValue, forKey: "overlayMissionControl") }
    }
}
