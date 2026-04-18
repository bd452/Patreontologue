import Foundation
import SwiftData

/// Coordinates between PatreonAPIService and the local SwiftData store.
@MainActor
final class LibraryService: ObservableObject {
    static let shared = LibraryService()
    private init() {}

    @Published var isSyncing = false
    @Published var syncError: String?

    // MARK: - Add book by campaign URL

    func addBook(from creatorURL: String, context: ModelContext) async throws -> Book {
        let campaignId = try await resolveCampaignId(from: creatorURL)

        // Check if already in library
        let existing = try context.fetch(FetchDescriptor<Book>(
            predicate: #Predicate { $0.campaignId == campaignId }
        ))
        if let book = existing.first { return book }

        let campaigns = try await PatreonAPIService.shared.fetchFollowedCampaigns()
        guard let campaign = campaigns.first(where: { $0.id == campaignId }) else {
            throw LibraryError.campaignNotFound
        }

        let book = Book(
            campaignId: campaign.id,
            creatorName: campaign.name,
            title: campaign.name,
            coverImageURL: campaign.coverURL,
            avatarImageURL: campaign.avatarURL,
            creatorURL: campaign.creatorURL,
            synopsis: campaign.summary,
            postCount: campaign.postCount
        )
        context.insert(book)
        return book
    }

    // MARK: - Sync chapters

    func syncChapters(for book: Book, context: ModelContext) async throws {
        isSyncing = true
        syncError = nil
        defer { isSyncing = false }

        let posts = try await PatreonAPIService.shared.fetchAllPosts(campaignId: book.campaignId)

        // Fetch existing chapter IDs to avoid duplicates
        let existingIds = Set(book.chapters.map { $0.postId })

        for (index, post) in posts.enumerated() {
            if existingIds.contains(post.id) {
                // Update accessibility in case patron status changed
                if let chapter = book.chapters.first(where: { $0.postId == post.id }) {
                    chapter.isAccessible = post.isAccessible
                    if post.isAccessible, let content = post.content {
                        chapter.content = content
                    }
                }
            } else {
                let chapter = Chapter(
                    postId: post.id,
                    campaignId: book.campaignId,
                    title: post.title,
                    content: post.content,
                    teaserText: post.teaserText,
                    publishedAt: post.publishedAt,
                    postURL: post.postURL,
                    isAccessible: post.isAccessible,
                    chapterIndex: index,
                    wordCount: post.wordCount
                )
                book.chapters.append(chapter)
            }
        }

        // Re-index all chapters in sorted order
        let sorted = book.chapters.sorted { $0.publishedAt < $1.publishedAt }
        for (i, chapter) in sorted.enumerated() {
            chapter.chapterIndex = i
        }

        book.lastSyncedAt = Date()
        book.postCount = posts.count
        try context.save()
    }

    /// Fetches full content for a chapter that wasn't loaded during list sync.
    func fetchChapterContent(_ chapter: Chapter) async throws -> String {
        let post = try await PatreonAPIService.shared.fetchPost(postId: chapter.postId)
        guard let content = post.content else {
            throw LibraryError.contentNotAccessible
        }
        chapter.content = content
        return content
    }

    // MARK: - Sync all books

    func syncAllBooks(context: ModelContext) async {
        isSyncing = true
        defer { isSyncing = false }

        do {
            let books = try context.fetch(FetchDescriptor<Book>())
            for book in books {
                try await syncChapters(for: book, context: context)
            }
        } catch {
            syncError = error.localizedDescription
        }
    }

    // MARK: - Helpers

    private func resolveCampaignId(from url: String) async throws -> String {
        // Try to extract from URL like patreon.com/creatorname
        // We load the creator's page and find their campaign ID from the API response
        let cleanURL = url.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleanURL.isEmpty else { throw LibraryError.invalidURL }

        // Use the user's followed campaigns as a lookup — they most likely follow this creator
        let campaigns = try await PatreonAPIService.shared.fetchFollowedCampaigns()
        let normalized = cleanURL.lowercased()

        if let match = campaigns.first(where: { $0.creatorURL.lowercased().contains(normalized) || normalized.contains($0.creatorURL.lowercased()) }) {
            return match.id
        }
        throw LibraryError.campaignNotFound
    }
}

enum LibraryError: LocalizedError {
    case campaignNotFound
    case contentNotAccessible
    case invalidURL

    var errorDescription: String? {
        switch self {
        case .campaignNotFound: return "Creator not found. Make sure you follow them on Patreon."
        case .contentNotAccessible: return "This post is not accessible with your current pledge."
        case .invalidURL: return "Invalid Patreon URL."
        }
    }
}
