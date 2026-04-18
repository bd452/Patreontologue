import SwiftUI

struct ReaderTheme: Equatable {
    let name: String
    let background: Color
    let text: Color
    let accent: Color
}

extension ReaderTheme {
    static let light = ReaderTheme(
        name: "Light",
        background: Color(red: 0.98, green: 0.97, blue: 0.94),
        text: .black,
        accent: Color(red: 0.55, green: 0.27, blue: 0.07)
    )
    static let dark = ReaderTheme(
        name: "Dark",
        background: Color(red: 0.12, green: 0.12, blue: 0.13),
        text: Color(red: 0.87, green: 0.87, blue: 0.87),
        accent: Color(red: 0.9, green: 0.7, blue: 0.4)
    )
    static let sepia = ReaderTheme(
        name: "Sepia",
        background: Color(red: 0.95, green: 0.90, blue: 0.78),
        text: Color(red: 0.28, green: 0.20, blue: 0.10),
        accent: Color(red: 0.6, green: 0.35, blue: 0.1)
    )

    static let all: [ReaderTheme] = [.light, .sepia, .dark]
}

/// User-configurable reading preferences, persisted in UserDefaults.
final class ReaderSettings: ObservableObject {
    static let shared = ReaderSettings()
    private init() {}

    @AppStorage("reader_font_size") var fontSize: Double = 18
    @AppStorage("reader_theme_name") var themeName: String = "Light"
    @AppStorage("reader_font_name") var fontName: String = "Georgia"
    @AppStorage("reader_line_spacing") var lineSpacing: Double = 1.5

    var theme: ReaderTheme {
        ReaderTheme.all.first { $0.name == themeName } ?? .light
    }

    var font: Font {
        Font.custom(fontName, size: fontSize)
    }

    var availableFonts: [String] {
        ["Georgia", "Palatino", "Times New Roman", "Helvetica Neue", "System"]
    }
}
