import SwiftUI
import SwiftData

@main
struct PatreonReaderApp: App {
    let container: ModelContainer

    init() {
        do {
            container = try ModelContainer(for: Book.self, Chapter.self, ReadingProgress.self)
        } catch {
            fatalError("Failed to create ModelContainer: \(error)")
        }
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                .modelContainer(container)
        }
    }
}
