import ScreenSaver
import WebKit

// 海洋 卡通風格001 螢幕保護程式：每次啟動隨機播放 20 個版本之一，之後每小時換一個。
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
        comp.queryItems = [URLQueryItem(name: "v", value: "\(Int.random(in: 1...20))"), URLQueryItem(name: "auto", value: "1")]
        let w = WKWebView(frame: bounds)
        w.autoresizingMask = [.width, .height]
        w.loadFileURL(comp.url!, allowingReadAccessTo: html.deletingLastPathComponent())
        addSubview(w)
        web = w
    }

    override var hasConfigureSheet: Bool { false }
    override var configureSheet: NSWindow? { nil }
}
