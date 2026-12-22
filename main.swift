import Cocoa
import WebKit
import ServiceManagement

// 海洋 卡通風格001：把 ocean.html 的動畫鋪在桌面圖示後面當動態桌布。

let scenes = ["sea": "淺海", "beach": "沙灘", "reef": "珊瑚礁"]
let tods = ["day": "正午", "dawn": "清晨", "dusk": "黃昏", "night": "月夜"]
let waves = ["幾乎無浪", "小波浪", "明顯海浪", "巨浪"]
let weathers = [("", "晴天"), ("rain", "下雨天"), ("typhoon", "颱風天")]
// 順序必須和 ocean.html 裡的 VARS 一致（第 4 欄是天氣）
let vars: [(String, String, Int, String)] = [
    ("sea","day",1,""),("sea","day",0,""),("sea","day",2,""),("sea","dawn",0,""),("sea","dawn",1,""),("sea","dawn",2,""),
    ("sea","dusk",0,""),("sea","dusk",1,""),("sea","dusk",2,""),("beach","day",1,""),("beach","day",2,""),("beach","day",0,""),
    ("beach","dawn",1,""),("beach","dawn",0,""),("beach","dusk",1,""),("beach","dusk",2,""),("reef","day",1,""),("reef","dusk",0,""),
    ("sea","night",1,""),("beach","night",0,""),
    ("sea","day",1,"rain"),("sea","day",0,"rain"),("sea","dawn",1,"rain"),("sea","dusk",1,"rain"),("sea","night",1,"rain"),
    ("beach","day",1,"rain"),("beach","day",2,"rain"),("beach","dawn",0,"rain"),("beach","dusk",1,"rain"),("reef","day",1,"rain"),
    ("sea","day",3,"typhoon"),("sea","dawn",3,"typhoon"),("sea","dusk",3,"typhoon"),("beach","day",3,"typhoon"),("beach","dawn",3,"typhoon"),
    ("beach","dusk",3,"typhoon"),("reef","day",3,"typhoon"),("reef","dusk",3,"typhoon"),("sea","night",3,"typhoon"),("beach","night",3,"typhoon")]
func vname(_ i: Int) -> String {
    let v = vars[i - 1]
    let w = weathers.first { $0.0 == v.3 }!
    return String(format: "%02d　", i) + scenes[v.0]! + "・" + tods[v.1]! + "・" + waves[v.2] + (v.3.isEmpty ? "" : "・" + w.1)
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    var windows: [NSWindow] = []
    var status: NSStatusItem!
    var loginItem: NSMenuItem!
    var hourlyItem: NSMenuItem!
    var hourly: Timer?
    var varItems: [NSMenuItem] = []
    var groupItems: [NSMenuItem] = []
    let args = CommandLine.arguments
    func arg(_ k: String) -> String? {
        if let i = args.firstIndex(of: k), i + 1 < args.count { return args[i + 1] }
        return nil
    }
    var variant: Int {
        if let a = arg("--variant"), let n = Int(a) { return n }
        let n = UserDefaults.standard.integer(forKey: "variant")
        return (1...vars.count).contains(n) ? n : 1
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
            if let code = arg("--eval") {  // 測試用：拍照前執行一段程式並印出結果
                DispatchQueue.main.asyncAfter(deadline: .now() + (Double(arg("--wait") ?? "") ?? 4) - 0.3) {
                    (self.windows.first?.contentView as? WKWebView)?.evaluateJavaScript(code) { r, e in
                        print("eval:", r ?? "nil", e?.localizedDescription ?? "")
                    }
                }
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + (Double(arg("--wait") ?? "") ?? 4)) { self.snapshot(p) }
            return
        }
        // 桌布視窗不接收滑鼠，所以用全域監看取得點擊位置，轉給動畫畫漣漪
        NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown, .leftMouseDragged, .leftMouseUp]) { [weak self] e in
            switch e.type {
            case .leftMouseDown: self?.mouse("ripple", andGrab: true)
            case .leftMouseDragged: self?.mouse("dragTo")
            default: self?.js("window.drop&&drop()")
            }
        }
        status = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        status.button?.title = "🐟"
        let m = NSMenu()
        let head = NSMenuItem(title: "海洋 卡通風格001", action: nil, keyEquivalent: "")
        head.isEnabled = false
        m.addItem(head)
        m.addItem(.separator())
        // 版本依天氣分成子選單：晴天、下雨天、颱風天
        for (key, title) in weathers {
            let ids = (1...vars.count).filter { vars[$0 - 1].3 == key }
            guard let a = ids.first, let b = ids.last else { continue }
            let sub = NSMenu()
            for i in ids {
                let it = NSMenuItem(title: vname(i), action: #selector(pick(_:)), keyEquivalent: "")
                it.target = self
                it.tag = i
                sub.addItem(it)
                varItems.append(it)
            }
            let g = NSMenuItem(title: String(format: "%@（%02d–%02d）", title, a, b), action: nil, keyEquivalent: "")
            g.submenu = sub
            m.addItem(g)
            groupItems.append(g)
        }
        m.addItem(.separator())
        let re = NSMenuItem(title: "重新產生場景", action: #selector(load), keyEquivalent: "")
        re.target = self
        m.addItem(re)
        loginItem = NSMenuItem(title: "登入時自動啟動", action: #selector(toggleLogin), keyEquivalent: "")
        loginItem.target = self
        m.addItem(loginItem)
        hourlyItem = NSMenuItem(title: "每小時自動換版本", action: #selector(toggleHourly), keyEquivalent: "")
        hourlyItem.target = self
        m.addItem(hourlyItem)
        hourly = Timer.scheduledTimer(withTimeInterval: 3600, repeats: true) { [weak self] _ in self?.rotate() }
        hourly?.tolerance = 60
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
        hourlyItem.state = UserDefaults.standard.bool(forKey: "hourlyOff") ? .off : .on
        let v = variant
        for it in varItems { it.state = it.tag == v ? .on : .off }
        for g in groupItems { g.state = g.submenu?.items.contains { $0.tag == v } == true ? .on : .off }
    }

    @objc func pick(_ s: NSMenuItem) {
        UserDefaults.standard.set(s.tag, forKey: "variant")
        load()
        refresh()
    }

    /// 每小時換成另一個隨機版本（選單可關）
    func rotate() {
        if UserDefaults.standard.bool(forKey: "hourlyOff") { return }
        var n = Int.random(in: 1...vars.count)
        while n == variant { n = Int.random(in: 1...vars.count) }
        UserDefaults.standard.set(n, forKey: "variant")
        load()
        refresh()
    }

    @objc func toggleHourly() {
        UserDefaults.standard.set(!UserDefaults.standard.bool(forKey: "hourlyOff"), forKey: "hourlyOff")
        refresh()
    }

    @objc func toggleLogin() {
        let on = SMAppService.mainApp.status == .enabled
        if on { try? SMAppService.mainApp.unregister() } else { try? SMAppService.mainApp.register() }
        UserDefaults.standard.set(on, forKey: "loginOff")
        refresh()
    }

    @objc func build() {
        windows.forEach { $0.contentView = nil; $0.close() }
        windows.removeAll()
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
            w.contentView = v
            w.setFrame(s.frame, display: true)
            if arg("--snapshot") != nil { w.alphaValue = 0 }  // 測試拍照時視窗全透明，不蓋住使用者的桌面
            w.orderFront(nil)
            windows.append(w)
        }
        load()
    }

    /// 換版本只在原本的視窗裡重新載入。每次都重建視窗的話，舊動畫的程序可能留著不走，每小時多積一份
    @objc func load() {
        let html = Bundle.main.url(forResource: "ocean", withExtension: "html")!
        var comp = URLComponents(url: html, resolvingAgainstBaseURL: false)!
        comp.queryItems = [URLQueryItem(name: "v", value: "\(variant)")]
        for w in windows {
            (w.contentView as? WKWebView)?.loadFileURL(comp.url!, allowingReadAccessTo: html.deletingLastPathComponent())
        }
    }

    func js(_ code: String) {
        for w in windows { (w.contentView as? WKWebView)?.evaluateJavaScript(code, completionHandler: nil) }
    }

    /// 游標位置上面是否蓋著一般的應用程式視窗（蓋著就不算點在桌布上）
    func coveredByAppWindow(_ p: NSPoint) -> Bool {
        guard let primary = NSScreen.screens.first,
              let list = CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements], kCGNullWindowID) as? [[String: Any]]
        else { return false }
        let q = CGPoint(x: p.x, y: primary.frame.maxY - p.y)
        for info in list {
            guard (info[kCGWindowLayer as String] as? Int) == 0,
                  ((info[kCGWindowAlpha as String] as? Double) ?? 1) > 0.01,
                  let b = info[kCGWindowBounds as String] as? NSDictionary,
                  let r = CGRect(dictionaryRepresentation: b) else { continue }
            if r.contains(q) { return true }
        }
        return false
    }

    /// 把滑鼠位置換成頁面座標後呼叫動畫裡的函式；按下時若點在別的視窗上就略過
    func mouse(_ fn: String, andGrab: Bool = false) {
        let p = NSEvent.mouseLocation
        if andGrab && coveredByAppWindow(p) { return }
        for w in windows where w.frame.contains(p) {
            let xy = "\(p.x - w.frame.minX),\(w.frame.maxY - p.y)"
            let code = andGrab ? "window.ripple&&(ripple(\(xy)),grab(\(xy)))" : "window.\(fn)&&\(fn)(\(xy))"
            (w.contentView as? WKWebView)?.evaluateJavaScript(code, completionHandler: nil)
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
