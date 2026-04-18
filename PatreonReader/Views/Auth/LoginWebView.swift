import SwiftUI
import WebKit

/// Presents Patreon's login page in a WKWebView.
/// When login completes (detected by URL change to patreon.com/home or similar),
/// cookies are bridged to URLSession and the sheet is dismissed.
struct LoginWebView: View {
    @Environment(\.dismiss) private var dismiss
    @StateObject private var coordinator = LoginCoordinator()

    var body: some View {
        NavigationStack {
            WebViewRepresentable(coordinator: coordinator)
                .navigationTitle("Sign in to Patreon")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Cancel") { dismiss() }
                    }
                }
                .overlay {
                    if coordinator.isLoading {
                        ProgressView()
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                            .background(.ultraThinMaterial)
                    }
                }
        }
        .onChange(of: coordinator.loginCompleted) { _, completed in
            if completed { dismiss() }
        }
    }
}

@MainActor
private final class LoginCoordinator: NSObject, ObservableObject, WKNavigationDelegate {
    @Published var isLoading = true
    @Published var loginCompleted = false

    let webView: WKWebView

    override init() {
        let config = WKWebViewConfiguration()
        config.websiteDataStore = WKWebsiteDataStore.default()
        webView = WKWebView(frame: .zero, configuration: config)
        super.init()
        webView.navigationDelegate = self

        let loginURL = URL(string: "https://www.patreon.com/login")!
        webView.load(URLRequest(url: loginURL))
    }

    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        isLoading = false
        checkIfLoggedIn(url: webView.url)
    }

    func webView(_ webView: WKWebView, didStartProvisionalNavigation navigation: WKNavigation!) {
        isLoading = true
    }

    func webView(_ webView: WKWebView, decidePolicyFor navigationAction: WKNavigationAction) async -> WKNavigationActionPolicy {
        if let url = navigationAction.request.url {
            checkIfLoggedIn(url: url)
        }
        return .allow
    }

    private func checkIfLoggedIn(url: URL?) {
        guard let url = url else { return }
        let path = url.absoluteString

        // Patreon redirects to /home or / after successful login
        let successPaths = ["/home", "patreon.com/browse", "patreon.com/user"]
        let isSuccess = successPaths.contains { path.contains($0) }
            && !path.contains("/login")

        if isSuccess && !loginCompleted {
            loginCompleted = true
            Task {
                await PatreonAuthService.shared.syncCookiesFromWebView(webView)
            }
        }
    }
}

private struct WebViewRepresentable: UIViewRepresentable {
    let coordinator: LoginCoordinator

    func makeUIView(context: Context) -> WKWebView {
        coordinator.webView
    }

    func updateUIView(_ uiView: WKWebView, context: Context) {}
}
