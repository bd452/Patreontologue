import SwiftUI
import WebKit

struct ReaderView: View {
    let book: Book
    let chapter: Chapter
    let allChapters: [Chapter]

    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @StateObject private var settings = ReaderSettings.shared
    @State private var showSettings = false
    @State private var showChapterPicker = false
    @State private var isLoadingContent = false
    @State private var currentScrollOffset: Double = 0
    @State private var currentChapter: Chapter

    init(book: Book, chapter: Chapter, allChapters: [Chapter]) {
        self.book = book
        self.chapter = chapter
        self.allChapters = allChapters
        _currentChapter = State(initialValue: chapter)
    }

    private var previousChapter: Chapter? {
        guard currentChapter.chapterIndex > 0 else { return nil }
        return allChapters.first { $0.chapterIndex == currentChapter.chapterIndex - 1 }
    }

    private var nextChapter: Chapter? {
        allChapters.first { $0.chapterIndex == currentChapter.chapterIndex + 1 }
    }

    var body: some View {
        ZStack(alignment: .bottom) {
            settings.theme.background.ignoresSafeArea()

            VStack(spacing: 0) {
                chapterHeader
                Divider().opacity(0.3)
                readerContent
            }

            navigationBar
        }
        .navigationBarBackButtonHidden(true)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button {
                    saveProgress()
                    dismiss()
                } label: {
                    Image(systemName: "chevron.left")
                        .foregroundStyle(settings.theme.accent)
                }
            }
            ToolbarItem(placement: .primaryAction) {
                HStack {
                    Button {
                        showChapterPicker = true
                    } label: {
                        Image(systemName: "list.bullet")
                            .foregroundStyle(settings.theme.accent)
                    }
                    Button {
                        showSettings = true
                    } label: {
                        Image(systemName: "textformat.size")
                            .foregroundStyle(settings.theme.accent)
                    }
                }
            }
        }
        .sheet(isPresented: $showSettings) {
            ReaderSettingsView()
        }
        .sheet(isPresented: $showChapterPicker) {
            ChapterPickerView(allChapters: allChapters, current: currentChapter) { selected in
                navigateTo(selected)
            }
        }
        .task(id: currentChapter.postId) {
            await loadContentIfNeeded()
            restoreProgress()
        }
        .onChange(of: currentChapter.postId) { _, _ in
            saveProgress()
        }
    }

    private var chapterHeader: some View {
        VStack(spacing: 4) {
            Text(book.title)
                .font(.caption)
                .foregroundStyle(settings.theme.text.opacity(0.5))
            Text("Chapter \(currentChapter.chapterIndex + 1): \(currentChapter.title)")
                .font(.subheadline.bold())
                .foregroundStyle(settings.theme.text)
                .multilineTextAlignment(.center)
                .lineLimit(2)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(settings.theme.background)
    }

    @ViewBuilder
    private var readerContent: some View {
        if !currentChapter.isAccessible {
            lockedContent
        } else if isLoadingContent {
            ProgressView()
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(settings.theme.background)
        } else if let html = currentChapter.content {
            ReaderWebView(
                html: html,
                settings: settings,
                onScrollChange: { offset in
                    currentScrollOffset = offset
                    saveProgress()
                },
                onReadComplete: {
                    try? ProgressService.shared.markComplete(
                        campaignId: book.campaignId,
                        chapterId: currentChapter.postId,
                        context: context
                    )
                }
            )
            .background(settings.theme.background)
        } else {
            Text("Content not available.")
                .foregroundStyle(settings.theme.text.opacity(0.6))
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }

    private var lockedContent: some View {
        VStack(spacing: 20) {
            Image(systemName: "lock.fill")
                .font(.system(size: 48))
                .foregroundStyle(settings.theme.accent)

            Text("Patron Only")
                .font(.title2.bold())
                .foregroundStyle(settings.theme.text)

            if let teaser = currentChapter.teaserText {
                Text(teaser)
                    .font(.body)
                    .foregroundStyle(settings.theme.text.opacity(0.7))
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 32)
            }

            Text("Pledge to \(book.creatorName) on Patreon to read this chapter.")
                .font(.caption)
                .foregroundStyle(settings.theme.text.opacity(0.5))
                .multilineTextAlignment(.center)
                .padding(.horizontal, 32)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(settings.theme.background)
    }

    private var navigationBar: some View {
        HStack {
            Button {
                if let prev = previousChapter { navigateTo(prev) }
            } label: {
                Label("Previous", systemImage: "chevron.left")
                    .font(.subheadline)
            }
            .disabled(previousChapter == nil)
            .foregroundStyle(previousChapter == nil ? settings.theme.text.opacity(0.3) : settings.theme.accent)

            Spacer()

            Text("\(currentChapter.chapterIndex + 1) / \(allChapters.count)")
                .font(.caption)
                .foregroundStyle(settings.theme.text.opacity(0.5))

            Spacer()

            Button {
                if let next = nextChapter { navigateTo(next) }
            } label: {
                Label("Next", systemImage: "chevron.right")
                    .labelStyle(.titleAndIcon).environment(\.layoutDirection, .rightToLeft)
                    .font(.subheadline)
            }
            .disabled(nextChapter == nil)
            .foregroundStyle(nextChapter == nil ? settings.theme.text.opacity(0.3) : settings.theme.accent)
        }
        .padding(.horizontal, 24)
        .padding(.vertical, 12)
        .background(.ultraThinMaterial)
    }

    // MARK: - Navigation & Progress

    private func navigateTo(_ chapter: Chapter) {
        saveProgress()
        currentChapter = chapter
        currentScrollOffset = 0
    }

    private func saveProgress() {
        try? ProgressService.shared.saveProgress(
            campaignId: book.campaignId,
            chapterId: currentChapter.postId,
            chapterIndex: currentChapter.chapterIndex,
            scrollOffset: currentScrollOffset,
            context: context
        )
    }

    private func restoreProgress() {
        guard let p = try? ProgressService.shared.progress(for: book.campaignId, context: context),
              p.currentChapterId == currentChapter.postId else { return }
        currentScrollOffset = p.scrollOffset
    }

    private func loadContentIfNeeded() async {
        guard currentChapter.isAccessible && currentChapter.content == nil else { return }
        isLoadingContent = true
        do {
            _ = try await LibraryService.shared.fetchChapterContent(currentChapter)
        } catch {
            // Content stays nil; UI shows fallback
        }
        isLoadingContent = false
    }
}
