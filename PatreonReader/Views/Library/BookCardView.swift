import SwiftUI
import SwiftData

struct BookCardView: View {
    let book: Book
    @Environment(\.modelContext) private var context

    private var progress: ReadingProgress? {
        try? ProgressService.shared.progress(for: book.campaignId, context: context)
    }

    private var completionFraction: Double {
        guard book.chapters.count > 0 else { return 0 }
        return ProgressService.shared.completionFraction(
            for: book.campaignId,
            totalChapters: book.chapters.count,
            context: context
        )
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            coverImage
                .frame(height: 200)
                .clipped()

            VStack(alignment: .leading, spacing: 6) {
                Text(book.title)
                    .font(.subheadline.bold())
                    .lineLimit(2)

                Text(book.creatorName)
                    .font(.caption)
                    .foregroundStyle(.secondary)

                HStack {
                    Text("\(book.chapters.count) chapters")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                    Spacer()
                    if completionFraction > 0 {
                        Text("\(Int(completionFraction * 100))%")
                            .font(.caption2.bold())
                            .foregroundStyle(.orange)
                    }
                }

                if completionFraction > 0 {
                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            RoundedRectangle(cornerRadius: 2)
                                .fill(Color.secondary.opacity(0.2))
                                .frame(height: 3)
                            RoundedRectangle(cornerRadius: 2)
                                .fill(Color.orange)
                                .frame(width: geo.size.width * completionFraction, height: 3)
                        }
                    }
                    .frame(height: 3)
                }
            }
            .padding(12)
        }
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .shadow(color: .black.opacity(0.08), radius: 4, y: 2)
    }

    @ViewBuilder
    private var coverImage: some View {
        if let urlStr = book.coverImageURL ?? book.avatarImageURL,
           let url = URL(string: urlStr) {
            AsyncImage(url: url) { phase in
                switch phase {
                case .success(let image):
                    image.resizable().scaledToFill()
                default:
                    placeholderCover
                }
            }
        } else {
            placeholderCover
        }
    }

    private var placeholderCover: some View {
        ZStack {
            LinearGradient(
                colors: [.orange.opacity(0.7), .brown.opacity(0.8)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            Text(book.title.prefix(2).uppercased())
                .font(.system(size: 48, weight: .bold))
                .foregroundStyle(.white)
        }
    }
}
