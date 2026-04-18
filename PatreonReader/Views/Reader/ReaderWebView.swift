import SwiftUI
import WebKit

/// WKWebView wrapper that renders styled HTML and reports scroll progress.
struct ReaderWebView: UIViewRepresentable {
    let html: String
    let settings: ReaderSettings
    let onScrollChange: (Double) -> Void
    let onReadComplete: () -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator(onScrollChange: onScrollChange, onReadComplete: onReadComplete)
    }

    func makeUIView(context: Context) -> WKWebView {
        let config = WKWebViewConfiguration()
        config.userContentController.add(context.coordinator, name: "scrollHandler")

        let webView = WKWebView(frame: .zero, configuration: config)
        webView.scrollView.showsVerticalScrollIndicator = false
        webView.scrollView.showsHorizontalScrollIndicator = false
        webView.backgroundColor = UIColor.clear
        webView.isOpaque = false
        webView.scrollView.backgroundColor = UIColor.clear
        context.coordinator.webView = webView

        loadContent(into: webView)
        return webView
    }

    func updateUIView(_ webView: WKWebView, context: Context) {
        // Reload if settings changed
        if context.coordinator.lastLoadedHTML != html || context.coordinator.lastTheme != settings.themeName {
            context.coordinator.lastLoadedHTML = html
            context.coordinator.lastTheme = settings.themeName
            loadContent(into: webView)
        }
    }

    private func loadContent(into webView: WKWebView) {
        let theme = settings.theme
        let bgHex = theme.background.toHex()
        let textHex = theme.text.toHex()
        let accentHex = theme.accent.toHex()

        let styledHTML = HTMLCleaner.styledDocument(
            html: html,
            fontSize: settings.fontSize,
            fontName: settings.fontName,
            lineSpacing: settings.lineSpacing,
            backgroundColor: bgHex,
            textColor: textHex,
            accentColor: accentHex
        )

        // Inject scroll tracking JS
        let scrollJS = """
        window.addEventListener('scroll', function() {
            var scrollTop = window.scrollY;
            var docHeight = document.documentElement.scrollHeight - window.innerHeight;
            var fraction = docHeight > 0 ? scrollTop / docHeight : 0;
            window.webkit.messageHandlers.scrollHandler.postMessage(fraction);
        }, { passive: true });
        """

        webView.loadHTMLString(styledHTML + "<script>\(scrollJS)</script>", baseURL: URL(string: "https://www.patreon.com"))
    }

    final class Coordinator: NSObject, WKScriptMessageHandler {
        let onScrollChange: (Double) -> Void
        let onReadComplete: () -> Void
        weak var webView: WKWebView?
        var lastLoadedHTML: String = ""
        var lastTheme: String = ""
        private var hasCompletedRead = false

        init(onScrollChange: @escaping (Double) -> Void, onReadComplete: @escaping () -> Void) {
            self.onScrollChange = onScrollChange
            self.onReadComplete = onReadComplete
        }

        func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) {
            guard message.name == "scrollHandler",
                  let fraction = message.body as? Double else { return }

            onScrollChange(fraction)

            if fraction > 0.9 && !hasCompletedRead {
                hasCompletedRead = true
                onReadComplete()
            }
        }
    }
}

// MARK: - Color hex helper

extension Color {
    func toHex() -> String {
        let uiColor = UIColor(self)
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        uiColor.getRed(&r, green: &g, blue: &b, alpha: &a)
        return String(format: "#%02X%02X%02X", Int(r * 255), Int(g * 255), Int(b * 255))
    }
}
