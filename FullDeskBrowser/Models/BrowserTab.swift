import Foundation
import UIKit

final class BrowserTab: ObservableObject, Identifiable {
    let id: UUID
    @Published var config: TabConfig
    @Published var urlString: String
    @Published var title: String
    @Published var isLoading: Bool = false
    @Published var progress: Double = 0
    @Published var canGoBack: Bool = false
    @Published var canGoForward: Bool = false
    @Published var snapshot: UIImage?

    static let startPageURL = "fulldesk://start"
    static let startPageBaseURL = URL(string: "https://fulldesk.local/")!

    var isStartPage: Bool {
        urlString == Self.startPageURL || urlString == "https://fulldesk.local/" || urlString.isEmpty
    }

    init(
        id: UUID = UUID(),
        config: TabConfig,
        urlString: String = BrowserTab.startPageURL,
        title: String = "Neuer Tab"
    ) {
        self.id = id
        self.config = config
        self.urlString = urlString
        self.title = title
    }
}
