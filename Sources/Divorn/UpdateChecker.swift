import Foundation

/// GitHub の最新のリリースを見て、新しい版が出ていないか確かめる。
/// 入れ替えはしない（知らせるだけ。更新は brew upgrade か DMG で行ってもらう）。
/// 送るのはリリースの情報を取りに行く要求だけで、利用者の情報は何も送らない。
final class UpdateChecker {
    static let releasesPage = URL(string: "https://github.com/takumi8420/Divorn/releases/latest")!
    private static let api = URL(string: "https://api.github.com/repos/takumi8420/Divorn/releases/latest")!

    /// 新しい版が見つかったら、その版の番号（「0.1.6」など）。なければ nil
    private(set) var newerVersion: String?
    /// 確かめ終わったとき（メインスレッドで呼ぶ）
    var onChange: (() -> Void)?

    private var timer: Timer?

    static var currentVersion: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "0"
    }

    /// 起動時に確かめ、そのあと 1 日に 1 回確かめる
    func start() {
        check()
        timer = Timer.scheduledTimer(withTimeInterval: 24 * 60 * 60, repeats: true) { [weak self] _ in self?.check() }
    }

    func check() {
        var request = URLRequest(url: Self.api, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 20)
        request.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
        request.setValue("Divorn", forHTTPHeaderField: "User-Agent")
        URLSession.shared.dataTask(with: request) { [weak self] data, _, _ in
            // 通信できないときは何もしない（次の確認で拾う）
            guard let data,
                  let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                  let tag = json["tag_name"] as? String,
                  json["draft"] as? Bool != true, json["prerelease"] as? Bool != true else { return }
            let latest = tag.hasPrefix("v") ? String(tag.dropFirst()) : tag
            let newer = Self.isNewer(latest, than: Self.currentVersion) ? latest : nil
            DispatchQueue.main.async {
                guard let self, self.newerVersion != newer else { return }
                self.newerVersion = newer
                self.onChange?()
            }
        }.resume()
    }

    /// 「0.1.10」と「0.1.9」のような版の番号を、数として比べる
    static func isNewer(_ a: String, than b: String) -> Bool {
        let x = a.split(separator: ".").map { Int($0) ?? 0 }
        let y = b.split(separator: ".").map { Int($0) ?? 0 }
        for i in 0..<max(x.count, y.count) {
            let p = i < x.count ? x[i] : 0, q = i < y.count ? y[i] : 0
            if p != q { return p > q }
        }
        return false
    }
}
