import Foundation

enum UrlHelper {
    private static let domainRegex = try! NSRegularExpression(
        pattern: #"^([a-zA-Z0-9-]+\.)+[a-zA-Z]{2,}(:\d+)?(/.*)?$"#
    )
    private static let localHostRegex = try! NSRegularExpression(
        pattern: #"^(localhost|(\d{1,3}\.){3}\d{1,3})(:\d+)?(/.*)?$"#,
        options: [.caseInsensitive]
    )

    static func resolveInput(_ raw: String, searchEngine: SearchEngine) -> String {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty { return BrowserTab.startPageURL }
        if trimmed.lowercased() == BrowserTab.startPageURL || trimmed.lowercased() == "about:blank" {
            return BrowserTab.startPageURL
        }
        if trimmed.lowercased().hasPrefix("http://") || trimmed.lowercased().hasPrefix("https://") {
            return trimmed
        }
        if !trimmed.contains(" ") {
            let range = NSRange(location: 0, length: trimmed.utf16.count)
            if localHostRegex.firstMatch(in: trimmed, range: range) != nil {
                return "http://\(trimmed)"
            }
            if domainRegex.firstMatch(in: trimmed, range: range) != nil {
                return "https://\(trimmed)"
            }
        }
        return searchEngine.searchURL(for: trimmed)
    }

    static func displayText(for urlString: String) -> String {
        if urlString == BrowserTab.startPageURL || urlString == "https://fulldesk.local/" {
            return ""
        }
        return urlString
    }

    static func extractHost(from urlString: String) -> String {
        if urlString == BrowserTab.startPageURL || urlString == "https://fulldesk.local/" {
            return "Startseite"
        }
        guard let url = URL(string: urlString), let host = url.host else {
            return urlString
        }
        return host.hasPrefix("www.") ? String(host.dropFirst(4)) : host
    }

    static func isSecure(_ urlString: String) -> Bool {
        urlString.lowercased().hasPrefix("https://") && urlString != "https://fulldesk.local/"
    }
}
