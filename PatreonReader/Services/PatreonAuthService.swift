import Foundation
import WebKit
import Combine

/// Manages Patreon session via cookie-based auth from WKWebView login.
/// After login, cookies are synced to URLSession's shared HTTPCookieStorage
/// so all API requests are automatically authenticated.
@MainActor
final class PatreonAuthService: ObservableObject {
    static let shared = PatreonAuthService()

    @Published var isLoggedIn = false
    @Published var currentUserId: String?

    private let sessionCookieName = "session_id"
    private let patreonDomain = ".patreon.com"
    private let defaults = UserDefaults.standard

    private init() {
        isLoggedIn = defaults.string(forKey: "patreon_user_id") != nil
        currentUserId = defaults.string(forKey: "patreon_user_id")
    }

    // MARK: - Cookie bridging

    /// Called after WKWebView login completes. Copies WKWebView cookies into
    /// URLSession's HTTPCookieStorage so URLSession requests are authenticated.
    func syncCookiesFromWebView(_ webView: WKWebView) async {
        let cookies = await webView.configuration.websiteDataStore.httpCookieStore.allCookies()
        let sessionCookies = cookies.filter { $0.domain.hasSuffix("patreon.com") }

        for cookie in sessionCookies {
            HTTPCookieStorage.shared.setCookie(cookie)
        }

        let hasSession = sessionCookies.contains { $0.name == sessionCookieName }
        if hasSession {
            await verifyLoginAndPersist()
        }
    }

    private func verifyLoginAndPersist() async {
        do {
            let user = try await fetchCurrentUser()
            currentUserId = user.id
            defaults.set(user.id, forKey: "patreon_user_id")
            isLoggedIn = true
        } catch {
            isLoggedIn = false
        }
    }

    private func fetchCurrentUser() async throws -> PatreonUser {
        let url = URL(string: "https://www.patreon.com/api/current_user")!
        var request = URLRequest(url: url)
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        request.setValue("https://www.patreon.com", forHTTPHeaderField: "Referer")

        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse, http.statusCode == 200 else {
            throw PatreonError.authFailed
        }

        let json = try JSONSerialization.jsonObject(with: data) as? [String: Any]
        guard let dataObj = json?["data"] as? [String: Any],
              let id = dataObj["id"] as? String else {
            throw PatreonError.authFailed
        }
        return PatreonUser(id: id)
    }

    // MARK: - Logout

    func logout() async {
        // Clear URLSession cookies
        if let cookies = HTTPCookieStorage.shared.cookies {
            for cookie in cookies where cookie.domain.hasSuffix("patreon.com") {
                HTTPCookieStorage.shared.deleteCookie(cookie)
            }
        }

        // Clear WKWebView cookies and data
        let dataStore = WKWebsiteDataStore.default()
        let types = WKWebsiteDataStore.allWebsiteDataTypes()
        let since = Date(timeIntervalSince1970: 0)
        await dataStore.removeData(ofTypes: types, modifiedSince: since)

        defaults.removeObject(forKey: "patreon_user_id")
        isLoggedIn = false
        currentUserId = nil
    }
}

struct PatreonUser {
    let id: String
}

enum PatreonError: LocalizedError {
    case authFailed
    case networkError(Error)
    case parseError
    case notLoggedIn

    var errorDescription: String? {
        switch self {
        case .authFailed: return "Authentication failed. Please log in again."
        case .networkError(let e): return "Network error: \(e.localizedDescription)"
        case .parseError: return "Failed to parse Patreon response."
        case .notLoggedIn: return "Not logged in to Patreon."
        }
    }
}
