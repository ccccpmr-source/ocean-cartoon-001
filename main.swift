import Cocoa
import WebKit
import ServiceManagement

// 海洋 卡通風格001：把 ocean.html 的動畫鋪在桌面圖示後面當動態桌布。

let scenes = ["sea": "淺海", "beach": "沙灘", "reef": "珊瑚礁"]
let tods = ["day": "正午", "dawn": "清晨", "dusk": "黃昏", "night": "月夜"]
let waves = ["幾乎無浪", "小波浪", "明顯海浪"]
// 順序必須和 ocean.html 裡的 VARS 一致
let vars: [(String, String, Int)] = [
    ("sea","day",1),("sea","day",0),("sea","day",2),("sea","dawn",0),("sea","dawn",1),("sea","dawn",2),
    ("sea","dusk",0),("sea","dusk",1),("sea","dusk",2),("beach","day",1),("beach","day",2),("beach","day",0),
    ("beach","dawn",1),("beach","dawn",0),("beach","dusk",1),("beach","dusk",2),("reef","day",1),("reef","dusk",0),
    ("sea","night",1),("beach","night",0)]
func vname(_ i: Int) -> String {
    let v = vars[i - 1]
    return String(format: "%02d　", i) + scenes[v.0]! + "・" + tods[v.1]! + "・" + waves[v.2]
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    var windows: [NSWindow] = []
    var status: NSStatusItem!
    var loginItem: NSMenuItem!
    var varItems: [NSMenuItem] = []
    let args = CommandLine.arguments
    func arg(_ k: String) -> String? {
        if let i = args.firstIndex(of: k), i + 1 < args.count { return args[i + 1] }
        return nil
    }
    var variant: Int {
        if let a = arg("--variant"), let n = Int(a) { return n }
        let n = UserDefaults.standard.integer(forKey: "variant")
        return (1...20).contains(n) ? n : 1
    }

    func applicationDidFinishLaunching(_ n: Notification) {
        build()
        NotificationCenter.default.addObserver(self, selector: #selector(build),
            name: NSApplication.didChangeScreenParametersNotification, object: nil)
        // 測試用：--variant N --snapshot 路徑，拍一張畫面後結束
        if let p = arg("--snapshot") {
            if args.contains("--click") {  // 測試用：模擬在畫面中間點一下
                DispatchQueue.main.asyncAfter(deadline: .now() + 3.2) {
                    (self.windows.first?.contentView as? WKWebView)?
                        .evaluateJavaScript("ripple(innerWidth*.55,innerHeight*.5)", completionHandler: nil)
                }
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 4) { self.snapshot(p) }
            return
        }
        // 桌布視窗不接收滑鼠，所以用全域監看取得點擊位置，轉給動畫畫漣漪
        NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown]) { [weak self] _ in self?.ripple() }
        status = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        status.button?.title = "🐟"
        let m = NSMenu()
        let head = NSMenuItem(title: "海洋 卡通風格001", action: nil, keyEquivalent: "")
        head.isEnabled = false
        m.addItem(head)
        m.addItem(.separator())
        for i in 1...20 {
            let it = NSMenuItem(title: vname(i), action: #selector(pick(_:)), keyEquivalent: "")
            it.target = self
            it.tag = i
            m.addItem(it)
            varItems.append(it)
        }
        m.addItem(.separator())
        let re = NSMenuItem(title: "重新產生場景", action: #selector(build), keyEquivalent: "")
        re.target = self
        m.addItem(re)
        loginItem = NSMenuItem(title: "登入時自動啟動", action: #selector(toggleLogin), keyEquivalent: "")
        loginItem.target = self
        m.addItem(loginItem)
        m.addItem(.separator())
        m.addItem(NSMenuItem(title: "關閉桌布", action: #selector(NSApplication.terminate(_:)), keyEquivalent: ""))
        status.menu = m
        if !UserDefaults.standard.bool(forKey: "loginOff"), SMAppService.mainApp.status != .enabled {
            try? SMAppService.mainApp.register()
        }
        refresh()
    }

    func refresh() {
        loginItem.state = SMAppService.mainApp.status == .enabled ? .on : .off
        let v = variant
        for it in varItems { it.state = it.tag == v ? .on : .off }
    }

    @objc func pick(_ s: NSMenuItem) {
        UserDefaults.standard.set(s.tag, forKey: "variant")
        build()
        refresh()
    }

    @objc func toggleLogin() {
        let on = SMAppService.mainApp.status == .enabled
        if on { try? SMAppService.mainApp.unregister() } else { try? SMAppService.mainApp.register() }
        UserDefaults.standard.set(on, forKey: "loginOff")
        refresh()
    }

    @objc func build() {
        windows.forEach { $0.orderOut(nil) }
        windows.removeAll()
        let html = Bundle.main.url(forResource: "ocean", withExtension: "html")!
        var comp = URLComponents(url: html, resolvingAgainstBaseURL: false)!
        comp.queryItems = [URLQueryItem(name: "v", value: "\(variant)")]
        for s in NSScreen.screens {
            let w = NSWindow(contentRect: s.frame, styleMask: .borderless, backing: .buffered, defer: false)
            // 比系統桌布高一層、比桌面圖示低
            w.level = NSWindow.Level(rawValue: Int(CGWindowLevelForKey(.desktopWindow)) + 1)
            w.collectionBehavior = [.canJoinAllSpaces, .stationary, .ignoresCycle]
            w.ignoresMouseEvents = true
            w.isOpaque = true
            w.hasShadow = false
            w.isReleasedWhenClosed = false
            let v = WKWebView(frame: NSRect(origin: .zero, size: s.frame.size))
            v.autoresizingMask = [.width, .height]
            v.loadFileURL(comp.url!, allowingReadAccessTo: html.deletingLastPathComponent())
            w.contentView = v
            w.setFrame(s.frame, display: true)
            w.orderFront(nil)
            windows.append(w)
        }
    }

    func ripple() {
        let p = NSEvent.mouseLocation
        for w in windows where w.frame.contains(p) {
            let js = "window.ripple&&ripple(\(p.x - w.frame.minX),\(w.frame.maxY - p.y))"
            (w.contentView as? WKWebView)?.evaluateJavaScript(js, completionHandler: nil)
        }
    }

    func snapshot(_ path: String) {
        guard let v = windows.first?.contentView as? WKWebView else { exit(2) }
        let cfg = WKSnapshotConfiguration()
        cfg.snapshotWidth = 1280
        v.takeSnapshot(with: cfg) { img, _ in
            if let t = img?.tiffRepresentation, let r = NSBitmapImageRep(data: t),
               let jpg = r.representation(using: .jpeg, properties: [.compressionFactor: 0.82]) {
                try? jpg.write(to: URL(fileURLWithPath: path))
                exit(0)
            }
            exit(3)
        }
    }
}

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.setActivationPolicy(.accessory)
app.run()
