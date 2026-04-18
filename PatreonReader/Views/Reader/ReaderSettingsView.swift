import SwiftUI

struct ReaderSettingsView: View {
    @Environment(\.dismiss) private var dismiss
    @StateObject private var settings = ReaderSettings.shared

    var body: some View {
        NavigationStack {
            Form {
                Section("Text Size") {
                    HStack {
                        Text("A").font(.caption)
                        Slider(value: $settings.fontSize, in: 13...28, step: 1)
                        Text("A").font(.title3)
                    }
                    Text("Size: \(Int(settings.fontSize))pt")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Section("Font") {
                    Picker("Font", selection: $settings.fontName) {
                        ForEach(settings.availableFonts, id: \.self) { name in
                            Text(name == "System" ? "System Default" : name)
                                .font(name == "System" ? .body : Font.custom(name, size: 16))
                                .tag(name)
                        }
                    }
                    .pickerStyle(.inline)
                    .labelsHidden()
                }

                Section("Line Spacing") {
                    Picker("Spacing", selection: $settings.lineSpacing) {
                        Text("Compact").tag(1.3)
                        Text("Normal").tag(1.5)
                        Text("Relaxed").tag(1.8)
                        Text("Airy").tag(2.1)
                    }
                    .pickerStyle(.segmented)
                }

                Section("Theme") {
                    HStack(spacing: 12) {
                        ForEach(ReaderTheme.all, id: \.name) { theme in
                            Button {
                                settings.themeName = theme.name
                            } label: {
                                VStack(spacing: 6) {
                                    RoundedRectangle(cornerRadius: 8)
                                        .fill(theme.background)
                                        .frame(height: 50)
                                        .overlay(
                                            Text("Aa")
                                                .font(.headline)
                                                .foregroundStyle(theme.text)
                                        )
                                        .overlay(
                                            RoundedRectangle(cornerRadius: 8)
                                                .stroke(settings.themeName == theme.name ? theme.accent : .clear, lineWidth: 2)
                                        )
                                    Text(theme.name)
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.vertical, 4)
                }
            }
            .navigationTitle("Reading Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }
}
