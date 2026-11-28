import AppKit

// macOS には「今どのデスクトップ（操作スペース）にいるか」を取る公開 API がないため、
// WhichSpace や Spaceman と同じく CoreGraphics の非公開関数を使う。
// App Store には出せないが、自分用のアプリなら問題なく動く。
@_silgen_name("CGSMainConnectionID")
private func CGSMainConnectionID() -> Int32

@_silgen_name("CGSGetActiveSpace")
private func CGSGetActiveSpace(_ cid: Int32) -> Int

@_silgen_name("CGSCopyManagedDisplaySpaces")
private func CGSCopyManagedDisplaySpaces(_ cid: Int32) -> CFArray

struct Space: Equatable {
    /// 名前を保存するためのキー（再起動しても変わらない uuid）
    let key: String
    /// Mission Control 上の通し番号（「デスクトップ N」の N）。フルスクリーンは nil
    let desktopNumber: Int?
    let managedID: Int
    let isFullscreen: Bool
    let isCurrent: Bool
}

enum Spaces {
    /// 全ディスプレイのデスクトップを Mission Control の並び順で返す
    static func all() -> [Space] {
        let cid = CGSMainConnectionID()
        let active = CGSGetActiveSpace(cid)
        guard let displays = CGSCopyManagedDisplaySpaces(cid) as? [[String: Any]] else { return [] }

        var result: [Space] = []
        var number = 0
        for display in displays {
            let displayID = display["Display Identifier"] as? String ?? "Main"
            let spaces = display["Spaces"] as? [[String: Any]] ?? []
            for (i, s) in spaces.enumerated() {
                let managedID = s["ManagedSpaceID"] as? Int ?? s["id64"] as? Int ?? 0
                let type = s["type"] as? Int ?? 0
                let uuid = s["uuid"] as? String ?? ""
                let fullscreen = type == 4
                if !fullscreen { number += 1 }
                // 最初のデスクトップは uuid が空のことがあるのでディスプレイ単位のキーにする
                let key = uuid.isEmpty ? "\(displayID)#\(i)" : uuid
                result.append(Space(
                    key: key,
                    desktopNumber: fullscreen ? nil : number,
                    managedID: managedID,
                    isFullscreen: fullscreen,
                    isCurrent: managedID == active
                ))
            }
        }
        return result
    }

    static func current() -> Space? {
        all().first(where: \.isCurrent)
    }
}
