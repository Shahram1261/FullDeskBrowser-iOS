import SwiftUI

struct DesktopControlsSheet: View {
    @ObservedObject var store: BrowserStore
    @Environment(\.dismiss) private var dismiss

    @State private var draftConfig: TabConfig = TabConfig()

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    // Mode toggle
                    VStack(alignment: .leading, spacing: 10) {
                        sectionHeader("Anzeigemodus")
                        HStack(spacing: 10) {
                            modeButton(title: "Desktop", icon: "desktopcomputer", active: draftConfig.desktopMode) {
                                draftConfig.desktopMode = true
                            }
                            modeButton(title: "Mobil", icon: "iphone", active: !draftConfig.desktopMode) {
                                draftConfig.desktopMode = false
                            }
                        }
                    }

                    // Resolution presets
                    VStack(alignment: .leading, spacing: 10) {
                        sectionHeader("Desktop-Auflösung (Viewport)")
                        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                            ForEach(DesktopResolution.allCases) { res in
                                let selected = draftConfig.resolution == res
                                Button {
                                    draftConfig.resolution = res
                                    draftConfig.desktopMode = true
                                } label: {
                                    VStack(spacing: 4) {
                                        Text(res.shortLabel)
                                            .font(.system(size: 15, weight: .bold))
                                        Text(res == .fullHD1920 ? "Full HD (Standard)" :
                                             res == .hd1280 ? "HD" :
                                             res == .laptop1440 ? "Laptop" : "2K QHD")
                                            .font(.system(size: 11))
                                            .opacity(0.8)
                                    }
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 12)
                                    .foregroundColor(selected ? AppTheme.bgRoot : AppTheme.textPrimary)
                                    .background(
                                        RoundedRectangle(cornerRadius: 12)
                                            .fill(selected ? AppTheme.accentCyan : AppTheme.bgElevated)
                                    )
                                }
                            }
                        }
                    }
                    .opacity(draftConfig.desktopMode ? 1 : 0.45)

                    // Platform presets
                    VStack(alignment: .leading, spacing: 10) {
                        sectionHeader("Betriebssystem-Profil")
                        HStack(spacing: 10) {
                            ForEach(DesktopPlatform.allCases) { platform in
                                let selected = draftConfig.platform == platform
                                Button {
                                    draftConfig.platform = platform
                                    draftConfig.desktopMode = true
                                } label: {
                                    VStack(spacing: 4) {
                                        Text(platform.shortLabel)
                                            .font(.system(size: 14, weight: .bold))
                                        Text(platform == .macOS ? "Safari" : "Chrome")
                                            .font(.system(size: 10))
                                            .opacity(0.75)
                                    }
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 11)
                                    .foregroundColor(selected ? AppTheme.bgRoot : AppTheme.textPrimary)
                                    .background(
                                        RoundedRectangle(cornerRadius: 12)
                                            .fill(selected ? AppTheme.accentCyan : AppTheme.bgElevated)
                                    )
                                }
                            }
                        }
                    }
                    .opacity(draftConfig.desktopMode ? 1 : 0.45)

                    // Quick Zoom & Mouse
                    VStack(alignment: .leading, spacing: 10) {
                        sectionHeader("Zoom & Mauszeiger")
                        HStack(spacing: 8) {
                            zoomButton("−") { store.zoomOut() }
                            zoomButton("Fit") { store.zoomFit(); dismiss() }
                            zoomButton("100%") { store.zoomReset100(); dismiss() }
                            zoomButton("+") { store.zoomIn() }
                        }

                        Button {
                            store.isMouseModeActive.toggle()
                            dismiss()
                        } label: {
                            HStack {
                                Image(systemName: "cursorarrow.click.2")
                                Text(store.isMouseModeActive ? "Virtuelle Maus deaktivieren" : "Virtuelle Maus / Trackpad aktivieren")
                                    .fontWeight(.semibold)
                                Spacer()
                                Image(systemName: store.isMouseModeActive ? "checkmark.circle.fill" : "chevron.right")
                            }
                            .padding()
                            .foregroundColor(store.isMouseModeActive ? AppTheme.accentCyan : AppTheme.textPrimary)
                            .background(RoundedRectangle(cornerRadius: 12).fill(AppTheme.bgElevated))
                        }
                    }

                    // Apply buttons
                    VStack(spacing: 10) {
                        Button {
                            store.applyConfig(draftConfig, saveAsDefault: false)
                            dismiss()
                        } label: {
                            Text("Auf diesen Tab anwenden")
                                .font(.system(size: 15, weight: .bold))
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 14)
                                .foregroundColor(AppTheme.bgRoot)
                                .background(RoundedRectangle(cornerRadius: 14).fill(AppTheme.accentCyan))
                        }

                        Button {
                            store.applyConfig(draftConfig, saveAsDefault: true)
                            dismiss()
                        } label: {
                            Text("Anwenden & als globalen Standard speichern")
                                .font(.system(size: 14, weight: .semibold))
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 13)
                                .foregroundColor(AppTheme.textPrimary)
                                .background(
                                    RoundedRectangle(cornerRadius: 14)
                                        .fill(AppTheme.bgElevated)
                                        .overlay(RoundedRectangle(cornerRadius: 14).stroke(AppTheme.borderSubtle, lineWidth: 1))
                                )
                        }
                    }
                    .padding(.top, 4)
                }
                .padding(18)
            }
            .background(AppTheme.bgRoot)
            .navigationTitle("Desktop-Ansicht")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Fertig") { dismiss() }
                        .foregroundColor(AppTheme.accentCyan)
                }
            }
        }
        .preferredColorScheme(.dark)
        .onAppear {
            draftConfig = store.activeTab?.config ?? store.defaultConfig
        }
    }

    private func sectionHeader(_ text: String) -> some View {
        Text(text.uppercased())
            .font(.system(size: 11, weight: .bold))
            .foregroundColor(AppTheme.textSecondary)
            .tracking(0.8)
    }

    private func modeButton(title: String, icon: String, active: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 8) {
                Image(systemName: icon)
                Text(title)
                    .fontWeight(.semibold)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 12)
            .foregroundColor(active ? AppTheme.bgRoot : AppTheme.textPrimary)
            .background(RoundedRectangle(cornerRadius: 12).fill(active ? AppTheme.accentCyan : AppTheme.bgElevated))
        }
    }

    private func zoomButton(_ title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 14, weight: .bold))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 10)
                .foregroundColor(AppTheme.textPrimary)
                .background(RoundedRectangle(cornerRadius: 10).fill(AppTheme.bgElevated))
        }
    }
}
