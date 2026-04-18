import SwiftUI

struct ChapterPickerView: View {
    let allChapters: [Chapter]
    let current: Chapter
    let onSelect: (Chapter) -> Void

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List(allChapters) { chapter in
                Button {
                    onSelect(chapter)
                    dismiss()
                } label: {
                    HStack {
                        VStack(alignment: .leading, spacing: 3) {
                            Text("Chapter \(chapter.chapterIndex + 1)")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            Text(chapter.title)
                                .font(.body)
                                .foregroundStyle(chapter.isAccessible ? .primary : .secondary)
                                .lineLimit(2)
                        }
                        Spacer()
                        if chapter.postId == current.postId {
                            Image(systemName: "speaker.wave.2.fill")
                                .foregroundStyle(.orange)
                                .font(.caption)
                        }
                        if !chapter.isAccessible {
                            Image(systemName: "lock.fill")
                                .foregroundStyle(.secondary)
                                .font(.caption)
                        }
                    }
                }
                .disabled(!chapter.isAccessible)
            }
            .navigationTitle("Chapters")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") { dismiss() }
                }
            }
        }
    }
}
