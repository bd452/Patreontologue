import Foundation
import SwiftData

@Model
final class ReadingProgress {
    @Attribute(.unique) var campaignId: String
    var currentChapterId: String?
    var currentChapterIndex: Int
    var scrollOffset: Double   // 0.0–1.0 fraction through the chapter
    var lastReadAt: Date
    var completedChapterIds: [String]

    init(campaignId: String) {
        self.campaignId = campaignId
        self.currentChapterId = nil
        self.currentChapterIndex = 0
        self.scrollOffset = 0
        self.lastReadAt = Date()
        self.completedChapterIds = []
    }

    var completionFraction: Double {
        // Needs total chapter count from outside; useful for UI when passed in
        0
    }

    func markChapterComplete(_ chapterId: String) {
        if !completedChapterIds.contains(chapterId) {
            completedChapterIds.append(chapterId)
        }
        lastReadAt = Date()
    }

    func update(chapterId: String, chapterIndex: Int, scrollOffset: Double) {
        currentChapterId = chapterId
        currentChapterIndex = chapterIndex
        self.scrollOffset = scrollOffset
        lastReadAt = Date()
    }
}
