import ScreenSaver
import WebKit

// 海洋 卡通風格001 螢幕保護程式：每次啟動隨機播放一個版本，之後每小時換一個（版本由 ocean.html 自己挑）。
@objc(OceanSaverView)
final class OceanSaverView: ScreenSaverView {
    private var web: WKWebView?

    override init?(frame: NSRect, isPreview: Bool) {
        super.init(frame: frame, isPreview: isPreview)
        setup()
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        setup()
    }

    private func setup() {
        wantsLayer = true
        layer?.backgroundColor = NSColor(red: 0.16, green: 0.65, blue: 0.74, alpha: 1).cgColor
        let bundle = Bundle(for: OceanSaverView.self)
        guard let html = bundle.url(forResource: "ocean", withExtension: "html"),
              var comp = URLComponents(url: html, resolvingAgainstBaseURL: false) else { return }
        comp.queryItems = [URLQueryItem(name: "auto", value: "1")]
        let w = WKWebView(frame: bounds)
        w.autoresizingMask = [.width, .height]
        // 系統把螢幕保護程式的視窗一律回報成「被遮住」，網頁元件因此認定畫面沒人看得到，
        // 載入後幾秒就把動畫暫停（畫面只剩不會動的底色）。關掉這項判斷，動畫才會跑。
        let sel = Selector(("_setWindowOcclusionDetectionEnabled:"))
        if w.responds(to: sel) {
            typealias Setter = @convention(c) (AnyObject, Selector, Bool) -> Void
            unsafeBitCast(w.method(for: sel), to: Setter.self)(w, sel, false)
        }
        w.loadFileURL(comp.url!, allowingReadAccessTo: html.deletingLastPathComponent())
        addSubview(w)
        web = w
        // 螢幕保護程式結束後，系統不會收掉承載它的程序，每啟動一次就多留一份動畫在背景。
        // 收到「即將結束」的通知就自己結束，下次啟動由系統重新開一份乾淨的。
        DistributedNotificationCenter.default().addObserver(self, selector: #selector(willStop),
            name: Notification.Name("com.apple.screensaver.willstop"), object: nil)
    }

    @objc private func willStop() {
        exit(0)
    }

    override var hasConfigureSheet: Bool { false }
    override var configureSheet: NSWindow? { nil }
}
