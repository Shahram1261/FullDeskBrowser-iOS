import SwiftUI

@main
struct FullDeskBrowserApp: App {
    @StateObject private var store = BrowserStore()

    var body: some Scene {
        WindowGroup {
            ContentView(store: store)
                .preferredColorScheme(.dark)
                .onOpenURL { url in
                    if url.scheme == "http" || url.scheme == "https" {
                        store.openNewTab(urlString: url.absoluteString)
                    }
                }
        }
    }
}
