import Foundation
import UIKit
import WebKit

@MainActor
final class BrowserStore: ObservableObject {
    @Published var tabs: [BrowserTab] = []
    @Published var activeTabId: UUID
    @Published var addressText: String = ""
    @Published var isMouseModeActive: Bool = false

    @Published var defaultConfig: TabConfig {
        didSet { savePreferences() }
    }
    @Published var searchEngine: SearchEngine {
        didSet { savePreferences() }
    }
    @Published var trackpadSensitivity: Double {
        didSet { savePreferences() }
    }
    @Published var rewriteMobileUrls: Bool {
        didSet { savePreferences() }
    }

    private var webViews: [UUID: WKWebView] = [:]
    private var delegates: [UUID: TabWebViewDelegate] = [:]

    private enum Keys {
        static let defaultDesktop = "fd_default_desktop"
        static let defaultResolution = "fd_default_resolution"
        static let defaultPlatform = "fd_default_platform"
        static let searchEngine = "fd_search_engine"
        static let sensitivity = "fd_trackpad_sensitivity"
        static let rewriteMobile = "fd_rewrite_mobile_urls"
    }

    init() {
        let defaults = UserDefaults.standard
        let desktop = defaults.object(forKey: Keys.defaultDesktop) as? Bool ?? true
        let resolution = DesktopResolution(rawValue: defaults.string(forKey: Keys.defaultResolution) ?? "") ?? .fullHD1920
        let platform = DesktopPlatform(rawValue: defaults.string(forKey: Keys.defaultPlatform) ?? "") ?? .windows
        let initialConfig = TabConfig(desktopMode: desktop, resolution: resolution, platform: platform)
        self.defaultConfig = initialConfig
        self.searchEngine = SearchEngine(rawValue: defaults.string(forKey: Keys.searchEngine) ?? "") ?? .google
        let savedSens = defaults.double(forKey: Keys.sensitivity)
        self.trackpadSensitivity = savedSens == 0 ? 1.6 : max(0.8, min(3.0, savedSens))
        self.rewriteMobileUrls = defaults.object(forKey: Keys.rewriteMobile) as? Bool ?? true

        let initialTab = BrowserTab(config: initialConfig)
        self.tabs = [initialTab]
        self.activeTabId = initialTab.id
        _ = webView(for: initialTab)
        loadStartPage(in: initialTab)
    }

    var activeTab: BrowserTab? {
        tabs.first(where: { $0.id == activeTabId }) ?? tabs.first
    }

    var activeWebView: WKWebView? {
        guard let tab = activeTab else { return nil }
        return webView(for: tab)
    }

    private func savePreferences() {
        let defaults = UserDefaults.standard
        defaults.set(defaultConfig.desktopMode, forKey: Keys.defaultDesktop)
        defaults.set(defaultConfig.resolution.rawValue, forKey: Keys.defaultResolution)
        defaults.set(defaultConfig.platform.rawValue, forKey: Keys.defaultPlatform)
        defaults.set(searchEngine.rawValue, forKey: Keys.searchEngine)
        defaults.set(trackpadSensitivity, forKey: Keys.sensitivity)
        defaults.set(rewriteMobileUrls, forKey: Keys.rewriteMobile)
    }

    func webView(for tab: BrowserTab) -> WKWebView {
        if let existing = webViews[tab.id] {
            return existing
        }

        let config = WKWebViewConfiguration()
        config.allowsInlineMediaPlayback = true
        config.mediaTypesRequiringUserActionForPlayback = [.all]
        config.defaultWebpagePreferences.allowsContentJavaScript = true
        config.defaultWebpagePreferences.preferredContentMode = tab.config.desktopMode ? .desktop : .mobile

        let wv = WKWebView(frame: .zero, configuration: config)
        wv.allowsBackForwardNavigationGestures = true
        wv.backgroundColor = UIColor(red: 11/255, green: 17/255, blue: 32/255, alpha: 1)
        wv.isOpaque = false
        wv.scrollView.backgroundColor = UIColor(red: 11/255, green: 17/255, blue: 32/255, alpha: 1)
        wv.scrollView.bouncesZoom = true
        wv.scrollView.minimumZoomScale = 0.1
        wv.scrollView.maximumZoomScale = 5.0
        wv.scrollView.showsHorizontalScrollIndicator = true
        wv.scrollView.showsVerticalScrollIndicator = true

        DesktopSpoofManager.apply(to: wv, config: tab.config)

        let delegate = TabWebViewDelegate(tab: tab, store: self)
        delegate.attachObservers(to: wv)
        wv.navigationDelegate = delegate
        wv.uiDelegate = delegate

        delegates[tab.id] = delegate
        webViews[tab.id] = wv
        return wv
    }

    func captureSnapshot(for tab: BrowserTab) {
        guard let wv = webViews[tab.id], wv.bounds.width > 10, wv.bounds.height > 10 else { return }
        let snapConfig = WKSnapshotConfiguration()
        snapConfig.snapshotWidth = NSNumber(value: 320)
        wv.takeSnapshot(with: snapConfig) { image, _ in
            guard let image = image else { return }
            DispatchQueue.main.async {
                tab.snapshot = image
            }
        }
    }

    func syncAddressBar() {
        guard let tab = activeTab else {
            addressText = ""
            return
        }
        addressText = UrlHelper.displayText(for: tab.urlString)
    }

    func loadStartPage(in tab: BrowserTab) {
        let wv = webView(for: tab)
        DesktopSpoofManager.apply(to: wv, config: tab.config)
        tab.urlString = BrowserTab.startPageURL
        tab.title = "Neuer Tab"
        wv.loadHTMLString(StartPageBuilder.html(for: tab.config), baseURL: BrowserTab.startPageBaseURL)
        if tab.id == activeTabId {
            syncAddressBar()
        }
    }

    @discardableResult
    func openNewTab(urlString: String? = nil, config: TabConfig? = nil) -> BrowserTab {
        if let current = activeTab {
            captureSnapshot(for: current)
        }
        let tab = BrowserTab(config: config ?? defaultConfig)
        tabs.append(tab)
        activeTabId = tab.id
        _ = webView(for: tab)
        if let urlString = urlString, !urlString.isEmpty {
            navigate(rawInput: urlString, in: tab)
        } else {
            loadStartPage(in: tab)
        }
        return tab
    }

    func selectTab(_ tab: BrowserTab) {
        if let current = activeTab, current.id != tab.id {
            captureSnapshot(for: current)
        }
        activeTabId = tab.id
        syncAddressBar()
    }

    func closeTab(_ tab: BrowserTab) {
        guard let index = tabs.firstIndex(where: { $0.id == tab.id }) else { return }
        delegates[tab.id]?.detachObservers()
        delegates.removeValue(forKey: tab.id)
        webViews[tab.id]?.stopLoading()
        webViews[tab.id]?.removeFromSuperview()
        webViews.removeValue(forKey: tab.id)
        tabs.remove(at: index)

        if tabs.isEmpty {
            openNewTab()
        } else if activeTabId == tab.id {
            let nextIndex = min(index, tabs.count - 1)
            activeTabId = tabs[nextIndex].id
            syncAddressBar()
        }
    }

    func closeAllTabs() {
        for tab in tabs {
            delegates[tab.id]?.detachObservers()
            webViews[tab.id]?.stopLoading()
            webViews[tab.id]?.removeFromSuperview()
        }
        delegates.removeAll()
        webViews.removeAll()
        tabs.removeAll()
        openNewTab()
    }

    func navigate(rawInput: String, in targetTab: BrowserTab? = nil) {
        guard let tab = targetTab ?? activeTab else { return }
        let resolved = UrlHelper.resolveInput(rawInput, searchEngine: searchEngine)
        if resolved == BrowserTab.startPageURL {
            loadStartPage(in: tab)
            return
        }
        guard var url = URL(string: resolved) else { return }
        if tab.config.desktopMode && rewriteMobileUrls,
           let desktopURL = DesktopSpoofManager.rewriteMobileURL(url) {
            url = desktopURL
        }
        let wv = webView(for: tab)
        tab.urlString = url.absoluteString
        if tab.id == activeTabId {
            syncAddressBar()
        }
        wv.load(URLRequest(url: url))
    }

    func reloadOrStop() {
        guard let tab = activeTab, let wv = webViews[tab.id] else { return }
        if tab.isLoading {
            wv.stopLoading()
        } else if tab.isStartPage {
            loadStartPage(in: tab)
        } else {
            wv.reload()
        }
    }

    func goBack() {
        activeWebView?.goBack()
    }

    func goForward() {
        activeWebView?.goForward()
    }

    func goHome() {
        guard let tab = activeTab else { return }
        loadStartPage(in: tab)
    }

    func applyConfig(_ newConfig: TabConfig, saveAsDefault: Bool) {
        if saveAsDefault {
            defaultConfig = newConfig
        }
        guard let tab = activeTab else { return }
        tab.config = newConfig
        let wv = webView(for: tab)
        DesktopSpoofManager.apply(to: wv, config: newConfig)

        if tab.isStartPage {
            loadStartPage(in: tab)
        } else if let url = URL(string: tab.urlString) {
            if newConfig.desktopMode && rewriteMobileUrls,
               let desktopURL = DesktopSpoofManager.rewriteMobileURL(url) {
                tab.urlString = desktopURL.absoluteString
                wv.load(URLRequest(url: desktopURL))
            } else {
                wv.reloadFromOrigin()
            }
        }
        syncAddressBar()
    }

    // MARK: - Zoom helpers

    func zoomIn() {
        guard let wv = activeWebView else { return }
        let next = min(wv.scrollView.maximumZoomScale, wv.scrollView.zoomScale * 1.25)
        wv.scrollView.setZoomScale(next, animated: true)
    }

    func zoomOut() {
        guard let wv = activeWebView else { return }
        let next = max(wv.scrollView.minimumZoomScale, wv.scrollView.zoomScale / 1.25)
        wv.scrollView.setZoomScale(next, animated: true)
    }

    func zoomFit() {
        guard let tab = activeTab, let wv = activeWebView else { return }
        let minScale = wv.scrollView.minimumZoomScale
        wv.scrollView.setZoomScale(max(minScale, 0.1), animated: true)
        if tab.config.desktopMode {
            wv.evaluateJavaScript(DesktopSpoofManager.viewportGuardScript(for: tab.config.resolution), completionHandler: nil)
        }
        wv.scrollView.setContentOffset(.zero, animated: true)
    }

    func zoomReset100() {
        guard let wv = activeWebView else { return }
        wv.scrollView.setZoomScale(1.0, animated: true)
    }

    // MARK: - Virtual Mouse / Trackpad helpers

    func dispatchMouseMove(nx: CGFloat, ny: CGFloat) {
        guard let wv = activeWebView else { return }
        let js = String(format: "window.__FULLDESK_MOUSE__ && window.__FULLDESK_MOUSE__.move(%.4f, %.4f);", nx, ny)
        wv.evaluateJavaScript(js, completionHandler: nil)
    }

    func dispatchMouseClick(nx: CGFloat, ny: CGFloat) {
        guard let wv = activeWebView else { return }
        let js = String(format: "window.__FULLDESK_MOUSE__ && window.__FULLDESK_MOUSE__.click(%.4f, %.4f);", nx, ny)
        wv.evaluateJavaScript(js, completionHandler: nil)
    }

    func dispatchRightClick(nx: CGFloat, ny: CGFloat) {
        guard let wv = activeWebView else { return }
        let js = String(format: "window.__FULLDESK_MOUSE__ && window.__FULLDESK_MOUSE__.rightClick(%.4f, %.4f);", nx, ny)
        wv.evaluateJavaScript(js, completionHandler: nil)
    }

    func scrollActivePage(dx: CGFloat, dy: CGFloat) {
        guard let wv = activeWebView else { return }
        let js = String(format: "window.scrollBy(%.1f, %.1f);", dx, dy)
        wv.evaluateJavaScript(js, completionHandler: nil)
    }
}

// MARK: - WKWebView Navigation, UI & KVO Delegate

@MainActor
final class TabWebViewDelegate: NSObject, WKNavigationDelegate, WKUIDelegate {
    weak var tab: BrowserTab?
    weak var store: BrowserStore?
    private var observations: [NSKeyValueObservation] = []

    init(tab: BrowserTab, store: BrowserStore) {
        self.tab = tab
        self.store = store
    }

    func attachObservers(to webView: WKWebView) {
        detachObservers()
        observations = [
            webView.observe(\.estimatedProgress, options: [.new]) { [weak self] wv, _ in
                DispatchQueue.main.async {
                    self?.tab?.progress = wv.estimatedProgress
                }
            },
            webView.observe(\.isLoading, options: [.new]) { [weak self] wv, _ in
                DispatchQueue.main.async {
                    self?.tab?.isLoading = wv.isLoading
                }
            },
            webView.observe(\.title, options: [.new]) { [weak self] wv, _ in
                DispatchQueue.main.async {
                    guard let tab = self?.tab else { return }
                    let t = wv.title?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
                    tab.title = t.isEmpty ? UrlHelper.extractHost(from: tab.urlString) : t
                }
            },
            webView.observe(\.canGoBack, options: [.new]) { [weak self] wv, _ in
                DispatchQueue.main.async {
                    self?.tab?.canGoBack = wv.canGoBack
                }
            },
            webView.observe(\.canGoForward, options: [.new]) { [weak self] wv, _ in
                DispatchQueue.main.async {
                    self?.tab?.canGoForward = wv.canGoForward
                }
            }
        ]
    }

    func detachObservers() {
        observations.forEach { $0.invalidate() }
        observations.removeAll()
    }

    func webView(
        _ webView: WKWebView,
        decidePolicyFor navigationAction: WKNavigationAction,
        preferences: WKWebpagePreferences,
        decisionHandler: @escaping (WKNavigationActionPolicy, WKWebpagePreferences) -> Void
    ) {
        guard let tab = tab, let store = store else {
            decisionHandler(.allow, preferences)
            return
        }

        preferences.preferredContentMode = tab.config.desktopMode ? .desktop : .mobile

        if let url = navigationAction.request.url,
           navigationAction.targetFrame?.isMainFrame == true,
           tab.config.desktopMode && store.rewriteMobileUrls,
           let desktopURL = DesktopSpoofManager.rewriteMobileURL(url) {
            decisionHandler(.cancel, preferences)
            webView.load(URLRequest(url: desktopURL))
            return
        }

        decisionHandler(.allow, preferences)
    }

    func webView(_ webView: WKWebView, didStartProvisionalNavigation navigation: WKNavigation!) {
        guard let tab = tab, let store = store else { return }
        if let url = webView.url?.absoluteString, url != "https://fulldesk.local/" {
            tab.urlString = url
            if tab.id == store.activeTabId {
                store.syncAddressBar()
            }
        }
    }

    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        guard let tab = tab, let store = store else { return }
        if let url = webView.url?.absoluteString {
            if url == "https://fulldesk.local/" {
                tab.urlString = BrowserTab.startPageURL
            } else {
                tab.urlString = url
            }
        }
        if tab.config.desktopMode {
            webView.evaluateJavaScript(
                DesktopSpoofManager.viewportGuardScript(for: tab.config.resolution),
                completionHandler: nil
            )
        }
        if tab.id == store.activeTabId {
            store.syncAddressBar()
        }
        store.captureSnapshot(for: tab)
    }

    func webView(
        _ webView: WKWebView,
        createWebViewWith configuration: WKWebViewConfiguration,
        for navigationAction: WKNavigationAction,
        windowFeatures: WKWindowFeatures
    ) -> WKWebView? {
        if let url = navigationAction.request.url {
            if navigationAction.targetFrame == nil {
                store?.openNewTab(urlString: url.absoluteString, config: tab?.config)
            } else {
                webView.load(URLRequest(url: url))
            }
        }
        return nil
    }

    func webView(
        _ webView: WKWebView,
        runJavaScriptAlertPanelWithMessage message: String,
        initiatedByFrame frame: WKFrameInfo,
        completionHandler: @escaping () -> Void
    ) {
        let alert = UIAlertController(title: nil, message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "OK", style: .default) { _ in completionHandler() })
        presentAlert(alert, fallback: completionHandler)
    }

    func webView(
        _ webView: WKWebView,
        runJavaScriptConfirmPanelWithMessage message: String,
        initiatedByFrame frame: WKFrameInfo,
        completionHandler: @escaping (Bool) -> Void
    ) {
        let alert = UIAlertController(title: nil, message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "Abbrechen", style: .cancel) { _ in completionHandler(false) })
        alert.addAction(UIAlertAction(title: "OK", style: .default) { _ in completionHandler(true) })
        if !presentAlert(alert) { completionHandler(false) }
    }

    func webView(
        _ webView: WKWebView,
        runJavaScriptTextInputPanelWithPrompt prompt: String,
        defaultText: String?,
        initiatedByFrame frame: WKFrameInfo,
        completionHandler: @escaping (String?) -> Void
    ) {
        let alert = UIAlertController(title: nil, message: prompt, preferredStyle: .alert)
        alert.addTextField { $0.text = defaultText }
        alert.addAction(UIAlertAction(title: "Abbrechen", style: .cancel) { _ in completionHandler(nil) })
        alert.addAction(UIAlertAction(title: "OK", style: .default) { _ in
            completionHandler(alert.textFields?.first?.text)
        })
        if !presentAlert(alert) { completionHandler(nil) }
    }

    @discardableResult
    private func presentAlert(_ alert: UIAlertController, fallback: (() -> Void)? = nil) -> Bool {
        guard let scene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
              let root = scene.windows.first(where: { $0.isKeyWindow })?.rootViewController else {
            fallback?()
            return false
        }
        var top = root
        while let presented = top.presentedViewController {
            top = presented
        }
        top.present(alert, animated: true)
        return true
    }
}
