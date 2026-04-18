import SwiftUI

struct ChapterRowView: View {
    let chapter: Chapter
    let progress: ReadingProgress?

    private var isCompleted: Bool {
        progress?.completedChapterIds.contains(chapter.postId) ?? false
    }

    private var isCurrent: Bool {
        progress?.currentChapterId == chapter.postId
    }

    var body: some View {
        HStack(spacing: 12) {
            // Chapter number / status indicator
            ZStack {
                Circle()
                    .fill(circleColor)
                    .frame(width: 32, height: 32)
                if isCompleted {
                    Image(systemName: "checkmark")
                        .font(.caption.bold())
                        .foregroundStyle(.white)
                } else {
                    Text("\(chapter.chapterIndex + 1)")
                        .font(.caption.bold())
                        .foregroundStyle(isCurrent ? .white : .secondary)
                }
            }

            VStack(alignment: .leading, spacing: 3) {
                Text(chapter.title)
                    .font(.body)
                    .lineLimit(2)
                    .foregroundStyle(chapter.isAccessible ? .primary : .secondary)

                HStack(spacing: 8) {
                    Text(chapter.publishedAt.formatted(date: .abbreviated, time: .omitted))
                        .font(.caption)
                        .foregroundStyle(.secondary)

                    if chapter.wordCount > 0 {
                        Text("·")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        Text("\(HTMLCleaner.estimatedMinutes(fromHTML: "")) min") // use wordCount fallback
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }

                    if !chapter.isAccessible {
                        Text("·")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        Label("Patron only", systemImage: "lock.fill")
                            .font(.caption)
                            .foregroundStyle(.orange)
                    }
                }
            }

            Spacer()
        }
        .padding(.vertical, 2)
    }

    private var circleColor: Color {
        if isCompleted { return .green }
        if isCurrent { return .orange }
        return Color(.systemFill)
    }
}
