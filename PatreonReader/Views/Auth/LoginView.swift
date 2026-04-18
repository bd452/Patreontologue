import SwiftUI

struct LoginView: View {
    @State private var showWebLogin = false

    var body: some View {
        VStack(spacing: 32) {
            Spacer()

            VStack(spacing: 12) {
                Image(systemName: "book.fill")
                    .font(.system(size: 64))
                    .foregroundStyle(.orange)

                Text("Patreontologue")
                    .font(.largeTitle.bold())

                Text("Read Patreon posts as books")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            VStack(spacing: 16) {
                Button {
                    showWebLogin = true
                } label: {
                    Label("Sign in with Patreon", systemImage: "person.fill")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(Color.orange)
                        .foregroundStyle(.white)
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                }

                Text("Your credentials are entered directly on Patreon's website and are never stored by this app.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal)
            }
            .padding(.horizontal, 24)
            .padding(.bottom, 40)
        }
        .sheet(isPresented: $showWebLogin) {
            LoginWebView()
        }
    }
}
