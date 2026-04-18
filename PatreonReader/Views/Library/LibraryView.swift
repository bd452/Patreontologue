import SwiftUI
import SwiftData

struct LibraryView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \Book.addedAt, order: .reverse) private var books: [Book]
    @StateObject private var auth = PatreonAuthService.shared
    @StateObject private var library = LibraryService.shared
    @State private var showAddBook = false
    @State private var errorMessage: String?

    var body: some View {
        NavigationStack {
            Group {
                if books.isEmpty {
                    emptyState
                } else {
                    bookGrid
                }
            }
            .navigationTitle("Library")
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button {
                        showAddBook = true
                    } label: {
                        Image(systemName: "plus")
                    }
                }
                ToolbarItem(placement: .secondaryAction) {
                    Button("Sign Out", role: .destructive) {
                        Task { await auth.logout() }
                    }
                }
            }
            .sheet(isPresented: $showAddBook) {
                AddBookView()
            }
            .alert("Error", isPresented: .constant(errorMessage != nil)) {
                Button("OK") { errorMessage = nil }
            } message: {
                Text(errorMessage ?? "")
            }
            .refreshable {
                await library.syncAllBooks(context: context)
            }
        }
    }

    private var bookGrid: some View {
        ScrollView {
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 160), spacing: 20)], spacing: 24) {
                ForEach(books) { book in
                    NavigationLink(destination: BookDetailView(book: book)) {
                        BookCardView(book: book)
                    }
                    .buttonStyle(.plain)
                    .contextMenu {
                        Button("Sync Chapters") {
                            Task {
                                do {
                                    try await library.syncChapters(for: book, context: context)
                                } catch {
                                    errorMessage = error.localizedDescription
                                }
                            }
                        }
                        Button("Remove from Library", role: .destructive) {
                            context.delete(book)
                        }
                    }
                }
            }
            .padding(20)
        }
    }

    private var emptyState: some View {
        VStack(spacing: 20) {
            Image(systemName: "books.vertical")
                .font(.system(size: 60))
                .foregroundStyle(.orange.opacity(0.8))

            Text("No Books Yet")
                .font(.title2.bold())

            Text("Add a Patreon creator to start reading their posts as a book.")
                .font(.body)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 40)

            Button("Add Creator") { showAddBook = true }
                .buttonStyle(.borderedProminent)
                .tint(.orange)
        }
    }
}
