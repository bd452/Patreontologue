import Foundation

/// Produces a self-contained HTML document styled for the reader,
/// wrapping raw Patreon post HTML with typography CSS.
struct HTMLCleaner {
    static func styledDocument(
        html: String,
        fontSize: Double,
        fontName: String,
        lineSpacing: Double,
        backgroundColor: String,
        textColor: String,
        accentColor: String
    ) -> String {
        let safeFontName = fontName == "System" ? "-apple-system, BlinkMacSystemFont, sans-serif" : "\"\(fontName)\", Georgia, serif"

        return """
        <!DOCTYPE html>
        <html>
        <head>
        <meta name="viewport" content="width=device-width, initial-scale=1.0, maximum-scale=1.0">
        <style>
          * { box-sizing: border-box; margin: 0; padding: 0; }
          body {
            font-family: \(safeFontName);
            font-size: \(fontSize)px;
            line-height: \(lineSpacing);
            background-color: \(backgroundColor);
            color: \(textColor);
            padding: 24px 20px 80px;
            word-spacing: 0.05em;
            -webkit-font-smoothing: antialiased;
          }
          p { margin-bottom: 1em; }
          h1, h2, h3 {
            font-weight: bold;
            margin-bottom: 0.75em;
            margin-top: 1.5em;
            color: \(accentColor);
          }
          h1 { font-size: \(fontSize * 1.6)px; }
          h2 { font-size: \(fontSize * 1.35)px; }
          h3 { font-size: \(fontSize * 1.15)px; }
          a { color: \(accentColor); text-decoration: none; }
          img { max-width: 100%; height: auto; border-radius: 4px; margin: 1em 0; }
          blockquote {
            border-left: 3px solid \(accentColor);
            padding-left: 16px;
            margin: 1em 0;
            opacity: 0.85;
            font-style: italic;
          }
          hr { border: none; border-top: 1px solid \(accentColor)44; margin: 2em 0; }
          ul, ol { padding-left: 1.5em; margin-bottom: 1em; }
          li { margin-bottom: 0.4em; }
          em { font-style: italic; }
          strong { font-weight: bold; }
        </style>
        </head>
        <body>
        \(html)
        </body>
        </html>
        """
    }

    /// Estimates reading time in minutes from raw HTML.
    static func estimatedMinutes(fromHTML html: String) -> Int {
        let text = html.replacingOccurrences(of: "<[^>]+>", with: "", options: .regularExpression)
        let words = text.split { $0.isWhitespace }.count
        return max(1, words / 238) // ~238 wpm average reading speed
    }
}
