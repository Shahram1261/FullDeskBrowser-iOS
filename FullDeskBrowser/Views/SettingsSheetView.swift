import SwiftUI

struct SettingsSheetView: View {
    @ObservedObject var store: BrowserStore
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                Section("Standard für neue Tabs") {
                    Toggle("Standardmäßig Desktop-Modus", isOn: $store.defaultConfig.desktopMode)
                        .tint(AppTheme.accentCyan)

                    Picker("Auflösung", selection: $store.defaultConfig.resolution) {
                        ForEach(DesktopResolution.allCases) { res in
                            Text(res.label).tag(res)
                        }
                    }

                    Picker("Plattform", selection: $store.defaultConfig.platform) {
                        ForEach(DesktopPlatform.allCases) { platform in
                            Text(platform.label).tag(platform)
                        }
                    }
                }

                Section("Desktop-Verhalten") {
                    Toggle("Mobile URLs automatisch umschreiben", isOn: $store.rewriteMobileUrls)
                        .tint(AppTheme.accentCyan)
                    Text("Leitet z. B. m.youtube.com, de.m.wikipedia.org, m.orf.at oder m.derstandard.at automatisch auf die Desktop-Version um.")
                        .font(.footnote)
                        .foregroundColor(AppTheme.textSecondary)
                }

                Section("Virtuelle Maus / Trackpad") {
                    VStack(alignment: .leading, spacing: 6) {
                        HStack {
                            Text("Empfindlichkeit")
                            Spacer()
                            Text(String(format: "%.1f×", store.trackpadSensitivity))
                                .foregroundColor(AppTheme.accentCyan)
                                .fontWeight(.semibold)
                        }
                        Slider(value: $store.trackpadSensitivity, in: 0.8...3.0, step: 0.1)
                            .tint(AppTheme.accentCyan)
                    }
                }

                Section("Suche") {
                    Picker("Suchmaschine", selection: $store.searchEngine) {
                        ForEach(SearchEngine.allCases) { engine in
                            Text(engine.label).tag(engine)
                        }
                    }
                }

                Section("Info") {
                    LabeledContent("Version", value: "1.0.0")
                    LabeledContent("Engine", value: "WKWebView (iOS WebKit)")
                    LabeledContent("Standard-Viewport", value: "1920 × 1080 (Full HD)")
                }
            }
            .scrollContentBackground(.hidden)
            .background(AppTheme.bgRoot)
            .navigationTitle("Einstellungen")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Fertig") { dismiss() }
                        .foregroundColor(AppTheme.accentCyan)
                }
            }
        }
        .preferredColorScheme(.dark)
    }
}
