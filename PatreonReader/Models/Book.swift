import Foundation
import SwiftData

@Model
final class Book {
    @Attribute(.unique) var campaignId: String
    var creatorName: String
    var title: String
    var coverImageURL: String?
    var avatarImageURL: String?
    var creatorURL: String
    var synopsis: String?
    var postCount: Int
    var addedAt: Date
    var lastSyncedAt: Date?

    @Relationship(deleteRule: .cascade) var chapters: [Chapter] = []

    init(
        campaignId: String,
        creatorName: String,
        title: String,
        coverImageURL: String? = nil,
        avatarImageURL: String? = nil,
        creatorURL: String,
        synopsis: String? = nil,
        postCount: Int = 0
    ) {
        self.campaignId = campaignId
        self.creatorName = creatorName
        self.title = title
        self.coverImageURL = coverImageURL
        self.avatarImageURL = avatarImageURL
        self.creatorURL = creatorURL
        self.synopsis = synopsis
        self.postCount = postCount
        self.addedAt = Date()
    }
}
