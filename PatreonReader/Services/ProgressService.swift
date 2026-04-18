import Foundation
import SwiftData

/// Manages per-book reading progress, persisted via SwiftData.
@MainActor
final class ProgressService {
    static let shared = ProgressService()
    private init() {}

    func progress(for campaignId: String, context: ModelContext) throws -> ReadingProgress {
        let existing = try context.fetch(FetchDescriptor<ReadingProgress>(
            predicate: #Predicate { $0.campaignId == campaignId }
        ))
        if let p = existing.first { return p }

        let p = ReadingProgress(campaignId: campaignId)
        context.insert(p)
        return p
    }

    func saveProgress(
        campaignId: String,
        chapterId: String,
        chapterIndex: Int,
        scrollOffset: Double,
        context: ModelContext
    ) throws {
        let p = try progress(for: campaignId, context: context)
        p.update(chapterId: chapterId, chapterIndex: chapterIndex, scrollOffset: scrollOffset)
        try context.save()
    }

    func markComplete(campaignId: String, chapterId: String, context: ModelContext) throws {
        let p = try progress(for: campaignId, context: context)
        p.markChapterComplete(chapterId)
        try context.save()
    }

    func completionFraction(for campaignId: String, totalChapters: Int, context: ModelContext) -> Double {
        guard totalChapters > 0,
              let p = try? progress(for: campaignId, context: context) else { return 0 }
        return Double(p.completedChapterIds.count) / Double(totalChapters)
    }
}
