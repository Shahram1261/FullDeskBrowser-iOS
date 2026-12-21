import SwiftUI

struct ContentView: View {
    @ObservedObject var store: BrowserStore

    @State private var showTabsSheet = false
    @State private var showDesktopSheet = false
    @State private var showSettingsSheet = false
    @FocusState private var isAddressFocused: Bool

    var body: some View {
        VStack(spacing: 0) {
            if let tab = store.activeTab {
                TopToolbarView(
                    store: store,
                    tab: tab,
                    isAddressFocused: $isAddressFocused,
                    onTapModeBadge: { showDesktopSheet = true }
                )

                // Loading progress bar
                ProgressStrip(tab: tab)

                // WebView + optional virtual mouse overlay
                ZStack {
                    WebViewHost(store: store, activeTabId: tab.id)
                        .ignoresSafeArea(edges: .horizontal)

                    if store.isMouseModeActive {
                        VirtualMouseOverlay(store: store)
                            .transition(.opacity)
                    }
                }

                BottomToolbarView(
                    store: store,
                    tab: tab,
                    onTapTabs: { showTabsSheet = true },
                    onTapSettings: { showSettingsSheet = true }
                )
            }
        }
        .background(AppTheme.bgSurface.ignoresSafeArea())
        .sheet(isPresented: $showTabsSheet) {
            TabsSheetView(store: store)
        }
        .sheet(isPresented: $showDesktopSheet) {
            DesktopControlsSheet(store: store)
        }
        .sheet(isPresented: $showSettingsSheet) {
            SettingsSheetView(store: store)
        }
    }
}

private struct TopToolbarView: View {
    @ObservedObject var store: BrowserStore
    @ObservedObject var tab: BrowserTab
    var isAddressFocused: FocusState<Bool>.Binding
    let onTapModeBadge: () -> Void

    var body: some View {
        VStack(spacing: 6) {
            // Top row: Omnibox + Reload/Stop
            HStack(spacing: 8) {
                HStack(spacing: 7) {
                    Image(systemName: tab.isStartPage ? "magnifyingglass" : (UrlHelper.isSecure(tab.urlString) ? "lock.fill" : "globe"))
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundColor(
                            tab.isStartPage ? AppTheme.textSecondary :
                            (UrlHelper.isSecure(tab.urlString) ? AppTheme.secureGreen : AppTheme.mobileAmber)
                        )

                    TextField("URL oder Suchbegriff eingeben…", text: $store.addressText)
                        .font(.system(size: 14))
                        .foregroundColor(AppTheme.textPrimary)
                        .autocorrectionDisabled(true)
                        .textInputAutocapitalization(.never)
                        .keyboardType(.URL)
                        .submitLabel(.go)
                        .focused(isAddressFocused)
                        .onSubmit {
                            isAddressFocused.wrappedValue = false
                            store.navigate(rawInput: store.addressText)
                        }

                    if isAddressFocused.wrappedValue && !store.addressText.isEmpty {
                        Button {
                            store.addressText = ""
                        } label: {
                            Image(systemName: "xmark.circle.fill")
                                .font(.system(size: 14))
                                .foregroundColor(AppTheme.textSecondary)
                        }
                    }
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 9)
                .background(
                    RoundedRectangle(cornerRadius: 12)
                        .fill(AppTheme.bgInput)
                        .overlay(
                            RoundedRectangle(cornerRadius: 12)
                                .stroke(isAddressFocused.wrappedValue ? AppTheme.accentCyan : AppTheme.borderSubtle, lineWidth: 1)
                        )
                )

                Button {
                    isAddressFocused.wrappedValue = false
                    store.reloadOrStop()
                } label: {
                    Image(systemName: tab.isLoading ? "xmark" : "arrow.clockwise")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundColor(AppTheme.textPrimary)
                        .frame(width: 36, height: 36)
                        .background(Circle().fill(AppTheme.bgElevated))
                }
            }

            // Secondary compact strip: Mode pill + Zoom quick-fit + Home
            HStack(spacing: 8) {
                Button(action: onTapModeBadge) {
                    HStack(spacing: 5) {
                        Image(systemName: tab.config.desktopMode ? "desktopcomputer" : "iphone")
                            .font(.system(size: 11, weight: .bold))
                        Text(tab.config.badgeText)
                            .font(.system(size: 11, weight: .bold))
                        Image(systemName: "chevron.down")
                            .font(.system(size: 9, weight: .bold))
                    }
                    .foregroundColor(tab.config.desktopMode ? AppTheme.accentCyan : AppTheme.mobileAmber)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(
                        Capsule()
                            .fill(tab.config.desktopMode ? AppTheme.desktopBg : AppTheme.mobileBg)
                            .overlay(
                                Capsule()
                                    .stroke(tab.config.desktopMode ? AppTheme.accentCyan.opacity(0.6) : AppTheme.mobileAmber.opacity(0.6), lineWidth: 1)
                            )
                    )
                }

                Spacer()

                Button {
                    store.zoomFit()
                } label: {
                    Text("Fit")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundColor(AppTheme.textSecondary)
                        .padding(.horizontal, 9)
                        .padding(.vertical, 5)
                        .background(Capsule().fill(AppTheme.bgElevated))
                }

                Button {
                    withAnimation(.easeInOut(duration: 0.18)) {
                        store.isMouseModeActive.toggle()
                    }
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "cursorarrow")
                            .font(.system(size: 11, weight: .bold))
                        Text("Maus")
                            .font(.system(size: 11, weight: .bold))
                    }
                    .foregroundColor(store.isMouseModeActive ? AppTheme.bgRoot : AppTheme.textPrimary)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(Capsule().fill(store.isMouseModeActive ? AppTheme.accentCyan : AppTheme.bgElevated))
                }
            }
        }
        .padding(.horizontal, 12)
        .padding(.top, 8)
        .padding(.bottom, 6)
        .background(AppTheme.bgSurface)
    }
}

private struct ProgressStrip: View {
    @ObservedObject var tab: BrowserTab

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Rectangle()
                    .fill(AppTheme.borderSubtle.opacity(0.5))
                if tab.isLoading {
                    Rectangle()
                        .fill(AppTheme.accentCyan)
                        .frame(width: geo.size.width * max(0.05, min(1.0, tab.progress)))
                        .animation(.linear(duration: 0.12), value: tab.progress)
                }
            }
        }
        .frame(height: 2)
    }
}

private struct BottomToolbarView: View {
    @ObservedObject var store: BrowserStore
    @ObservedObject var tab: BrowserTab
    let onTapTabs: () -> Void
    let onTapSettings: () -> Void

    var body: some View {
        HStack {
            navButton(icon: "chevron.left", enabled: tab.canGoBack) {
                store.goBack()
            }
            Spacer()
            navButton(icon: "chevron.right", enabled: tab.canGoForward) {
                store.goForward()
            }
            Spacer()
            navButton(icon: "house", enabled: true) {
                store.goHome()
            }
            Spacer()
            // Tab counter button
            Button(action: onTapTabs) {
                ZStack {
                    RoundedRectangle(cornerRadius: 6)
                        .stroke(AppTheme.textPrimary, lineWidth: 1.8)
                        .frame(width: 24, height: 24)
                    Text("\(store.tabs.count)")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundColor(AppTheme.textPrimary)
                }
                .frame(width: 44, height: 40)
            }
            Spacer()
            navButton(icon: "gearshape", enabled: true, action: onTapSettings)
        }
        .padding(.horizontal, 16)
        .padding(.top, 6)
        .padding(.bottom, 6)
        .background(AppTheme.bgSurface)
        .overlay(
            Rectangle()
                .frame(height: 0.5)
                .foregroundColor(AppTheme.borderSubtle),
            alignment: .top
        )
    }

    private func navButton(icon: String, enabled: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(.system(size: 18, weight: .medium))
                .foregroundColor(enabled ? AppTheme.textPrimary : AppTheme.textSecondary.opacity(0.35))
                .frame(width: 44, height: 40)
        }
        .disabled(!enabled)
    }
}
