import SwiftUI
import UIKit
import WebKit

struct WebViewHost: UIViewRepresentable {
    @ObservedObject var store: BrowserStore
    let activeTabId: UUID

    func makeUIView(context: Context) -> UIView {
        let container = UIView()
        container.backgroundColor = UIColor(red: 11/255, green: 17/255, blue: 32/255, alpha: 1)
        attachActiveWebView(to: container)
        return container
    }

    func updateUIView(_ container: UIView, context: Context) {
        attachActiveWebView(to: container)
    }

    private func attachActiveWebView(to container: UIView) {
        guard let webView = store.activeWebView else { return }
        if webView.superview === container { return }

        container.subviews.forEach { $0.removeFromSuperview() }
        webView.translatesAutoresizingMaskIntoConstraints = false
        container.addSubview(webView)
        NSLayoutConstraint.activate([
            webView.topAnchor.constraint(equalTo: container.topAnchor),
            webView.bottomAnchor.constraint(equalTo: container.bottomAnchor),
            webView.leadingAnchor.constraint(equalTo: container.leadingAnchor),
            webView.trailingAnchor.constraint(equalTo: container.trailingAnchor)
        ])
    }
}
