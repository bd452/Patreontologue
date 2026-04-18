import Foundation
import SwiftData

@Model
final class Chapter {
    @Attribute(.unique) var postId: String
    var campaignId: String
    var title: String
    var content: String?        // Full HTML content
    var teaserText: String?     // Preview text for locked posts
    var publishedAt: Date
    var postURL: String
    var isAccessible: Bool      // Whether the user can read this post
    var chapterIndex: Int       // Sort order (ascending by date)
    var wordCount: Int

    @Relationship(inverse: \Book.chapters) var book: Book?

    init(
        postId: String,
        campaignId: String,
        title: String,
        content: String? = nil,
        teaserText: String? = nil,
        publishedAt: Date,
        postURL: String,
        isAccessible: Bool = false,
        chapterIndex: Int = 0,
        wordCount: Int = 0
    ) {
        self.postId = postId
        self.campaignId = campaignId
        self.title = title
        self.content = content
        self.teaserText = teaserText
        self.publishedAt = publishedAt
        self.postURL = postURL
        self.isAccessible = isAccessible
        self.chapterIndex = chapterIndex
        self.wordCount = wordCount
    }
}
