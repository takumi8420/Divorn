import AppKit

// 動作確認用: Divorn --dump で検出したデスクトップ一覧を表示して終了
if CommandLine.arguments.contains("--dump") {
    for s in Spaces.all() {
        print("\(s.isCurrent ? "*" : " ") #\(s.desktopNumber.map(String.init) ?? "-") \(NameStore.name(for: s))  key=\(s.key) fullscreen=\(s.isFullscreen)")
    }
    exit(0)
}

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.setActivationPolicy(.accessory) // Dock に出さないメニューバー専用アプリ
app.run()
