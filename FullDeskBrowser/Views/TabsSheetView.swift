import SwiftUI

struct TabsSheetView: View {
    @ObservedObject var store: BrowserStore
    @Environment(\.dismiss) private var dismiss

    private let columns = [
        GridItem(.flexible(), spacing: 12),
        GridItem(.flexible(), spacing: 12)
    ]

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                ScrollView {
                    LazyVGrid(columns: columns, spacing: 12) {
                        ForEach(store.tabs) { tab in
                            TabCardView(
                                tab: tab,
                                isActive: tab.id == store.activeTabId,
                                onSelect: {
                                    store.selectTab(tab)
                                    dismiss()
                                },
                                onClose: {
                                    store.closeTab(tab)
                                }
                            )
                        }
                    }
                    .padding(16)
                }

                // Bottom action bar
                HStack {
                    Button {
                        store.closeAllTabs()
                    } label: {
                        Text("Alle schließen")
                            .font(.system(size: 14, weight: .medium))
                            .foregroundColor(.red.opacity(0.9))
                    }

                    Spacer()

                    Button {
                        store.openNewTab()
                        dismiss()
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: "plus")
                                .font(.system(size: 14, weight: .bold))
                            Text("Neuer Tab")
                                .font(.system(size: 14, weight: .bold))
                        }
                        .padding(.horizontal, 18)
                        .padding(.vertical, 10)
                        .foregroundColor(AppTheme.bgRoot)
                        .background(Capsule().fill(AppTheme.accentCyan))
                    }

                    Spacer()

                    Button("Fertig") { dismiss() }
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(AppTheme.textPrimary)
                }
                .padding(.horizontal, 18)
                .padding(.vertical, 14)
                .background(AppTheme.bgSurface)
                .overlay(
                    Rectangle()
                        .frame(height: 0.5)
                        .foregroundColor(AppTheme.borderSubtle),
                    alignment: .top
                )
            }
            .background(AppTheme.bgRoot)
            .navigationTitle("Geöffnete Tabs (\(store.tabs.count))")
            .navigationBarTitleDisplayMode(.inline)
        }
        .preferredColorScheme(.dark)
    }
}

private struct TabCardView: View {
    @ObservedObject var tab: BrowserTab
    let isActive: Bool
    let onSelect: () -> Void
    let onClose: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Card header
            HStack(spacing: 6) {
                Text(tab.title)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundColor(AppTheme.textPrimary)
                    .lineLimit(1)
                Spacer(minLength: 4)
                Button(action: onClose) {
                    Image(systemName: "xmark")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundColor(AppTheme.textSecondary)
                        .padding(5)
                }
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 7)
            .background(AppTheme.bgSurface)

            // Preview snapshot or placeholder
            ZStack(alignment: .bottomLeading) {
                if let snapshot = tab.snapshot {
                    Image(uiImage: snapshot)
                        .resizable()
                        .scaledToFill()
                        .frame(height: 120)
                        .clipped()
                } else {
                    Rectangle()
                        .fill(AppTheme.bgInput)
                        .frame(height: 120)
                        .overlay(
                            VStack(spacing: 6) {
                                Image(systemName: tab.config.desktopMode ? "desktopcomputer" : "iphone")
                                    .font(.system(size: 24))
                                    .foregroundColor(AppTheme.textSecondary)
                                Text(UrlHelper.extractHost(from: tab.urlString))
                                    .font(.system(size: 11))
                                    .foregroundColor(AppTheme.textSecondary)
                                    .lineLimit(1)
                            }
                            .padding(8)
                        )
                }

                // Mode badge pill
                Text(tab.config.badgeText)
                    .font(.system(size: 9, weight: .bold))
                    .foregroundColor(tab.config.desktopMode ? AppTheme.accentCyan : AppTheme.mobileAmber)
                    .padding(.horizontal, 7)
                    .padding(.vertical, 3)
                    .background(
                        Capsule()
                            .fill((tab.config.desktopMode ? AppTheme.desktopBg : AppTheme.mobileBg).opacity(0.95))
                    )
                    .padding(8)
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 14))
        .overlay(
            RoundedRectangle(cornerRadius: 14)
                .stroke(isActive ? AppTheme.accentCyan : AppTheme.borderSubtle, lineWidth: isActive ? 2 : 1)
        )
        .onTapGesture(perform: onSelect)
    }
}
