import SwiftUI

struct ContentView: View {
    @StateObject private var auth = PatreonAuthService.shared

    var body: some View {
        Group {
            if auth.isLoggedIn {
                LibraryView()
            } else {
                LoginView()
            }
        }
        .animation(.easeInOut(duration: 0.3), value: auth.isLoggedIn)
    }
}
