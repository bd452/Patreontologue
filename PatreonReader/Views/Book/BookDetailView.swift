import SwiftUI
import SwiftData

struct BookDetailView: View {
    let book: Book
    @Environment(\.modelContext) private var context
    @StateObject private var library = LibraryService.shared
    @State private var isSyncing = false
    @State private var errorMessage: String?

    private var sortedChapters: [Chapter] {
        book.chapters.sorted { $0.chapterIndex < $1.chapterIndex }
    }

    private var progress: ReadingProgress? {
        try? ProgressService.shared.progress(for: book.campaignId, context: context)
    }

    private var continueChapter: Chapter? {
        guard let p = progress, let chId = p.currentChapterId else { return sortedChapters.first }
        return sortedChapters.first { $0.postId == chId }
    }

    var body: some View {
        List {
            headerSection
            continueReadingSection
            chaptersSection
        }
        .listStyle(.insetGrouped)
        .navigationTitle(book.title)
        .navigationBarTitleDisplayMode(.large)
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                if isSyncing {
                    ProgressView()
                } else {
                    Button {
                        syncChapters()
                    } label: {
                        Image(systemName: "arrow.clockwise")
                    }
                }
            }
        }
        .alert("Error", isPresented: .constant(errorMessage != nil)) {
            Button("OK") { errorMessage = nil }
        } message: {
            Text(errorMessage ?? "")
        }
    }

    private var headerSection: some View {
        Section {
            HStack(alignment: .top, spacing: 16) {
                BookCoverView(book: book)
                    .frame(width: 90, height: 130)
                    .clipShape(RoundedRectangle(cornerRadius: 8))
                    .shadow(radius: 4)

                VStack(alignment: .leading, spacing: 6) {
                    Text(book.creatorName)
                        .font(.headline)
                    Text("\(sortedChapters.count) chapters")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    if let progress {
                        let fraction = ProgressService.shared.completionFraction(
                            for: book.campaignId, totalChapters: sortedChapters.count, context: context)
                        Text("\(Int(fraction * 100))% complete")
                            .font(.subheadline)
                            .foregroundStyle(.orange)
                        Text("Last read \(progress.lastReadAt.formatted(.relative(presentation: .named)))")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    if let synopsis = book.synopsis, !synopsis.isEmpty {
                        Text(synopsis)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .lineLimit(3)
                    }
                }
            }
            .padding(.vertical, 8)
        }
    }

    @ViewBuilder
    private var continueReadingSection: some View {
        if let chapter = continueChapter {
            Section {
                NavigationLink(destination: ReaderView(book: book, chapter: chapter, allChapters: sortedChapters)) {
                    Label {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Continue Reading")
                                .font(.headline)
                            Text("Chapter \(chapter.chapterIndex + 1): \(chapter.title)")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .lineLimit(1)
                        }
                    } icon: {
                        Image(systemName: "play.fill")
                            .foregroundStyle(.orange)
                    }
                }
            }
        }
    }

    private var chaptersSection: some View {
        Section("Chapters") {
            ForEach(sortedChapters) { chapter in
                if chapter.isAccessible {
                    NavigationLink(destination: ReaderView(book: book, chapter: chapter, allChapters: sortedChapters)) {
                        ChapterRowView(chapter: chapter, progress: progress)
                    }
                } else {
                    ChapterRowView(chapter: chapter, progress: progress)
                        .foregroundStyle(.secondary)
                }
            }
        }
    }

    private func syncChapters() {
        isSyncing = true
        Task {
            do {
                try await library.syncChapters(for: book, context: context)
            } catch {
                errorMessage = error.localizedDescription
            }
            isSyncing = false
        }
    }
}

private struct BookCoverView: View {
    let book: Book

    var body: some View {
        if let urlStr = book.coverImageURL ?? book.avatarImageURL, let url = URL(string: urlStr) {
            AsyncImage(url: url) { phase in
                if case .success(let img) = phase {
                    img.resizable().scaledToFill()
                } else {
                    placeholder
                }
            }
        } else {
            placeholder
        }
    }

    private var placeholder: some View {
        ZStack {
            LinearGradient(colors: [.orange.opacity(0.7), .brown], startPoint: .top, endPoint: .bottom)
            Text(book.title.prefix(2).uppercased())
                .font(.title.bold())
                .foregroundStyle(.white)
        }
    }
}
