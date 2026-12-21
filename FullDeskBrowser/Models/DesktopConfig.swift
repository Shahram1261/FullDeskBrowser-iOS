import Foundation

enum DesktopPlatform: String, CaseIterable, Identifiable, Codable {
    case windows
    case macOS
    case linux

    var id: String { rawValue }

    var label: String {
        switch self {
        case .windows: return "Windows 11"
        case .macOS: return "macOS (Safari)"
        case .linux: return "Linux"
        }
    }

    var shortLabel: String {
        switch self {
        case .windows: return "WIN"
        case .macOS: return "MAC"
        case .linux: return "LNX"
        }
    }

    var navigatorPlatform: String {
        switch self {
        case .windows: return "Win32"
        case .macOS: return "MacIntel"
        case .linux: return "Linux x86_64"
        }
    }

    var chPlatform: String {
        switch self {
        case .windows: return "Windows"
        case .macOS: return "macOS"
        case .linux: return "Linux"
        }
    }

    var chPlatformVersion: String {
        switch self {
        case .windows: return "15.0.0"
        case .macOS: return "15.2.0"
        case .linux: return "6.8.0"
        }
    }

    var chArchitecture: String {
        switch self {
        case .windows, .linux: return "x86"
        case .macOS: return "arm"
        }
    }

    var userAgent: String {
        switch self {
        case .windows:
            return "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0.0.0 Safari/537.36"
        case .macOS:
            // Matches WebKit engine natively for maximum compatibility on iOS WKWebView
            return "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/18.2 Safari/605.1.15"
        case .linux:
            return "Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0.0.0 Safari/537.36"
        }
    }
}

enum DesktopResolution: String, CaseIterable, Identifiable, Codable {
    case hd1280 = "1280x720"
    case laptop1440 = "1440x900"
    case fullHD1920 = "1920x1080"
    case qhd2560 = "2560x1440"

    var id: String { rawValue }

    var width: Int {
        switch self {
        case .hd1280: return 1280
        case .laptop1440: return 1440
        case .fullHD1920: return 1920
        case .qhd2560: return 2560
        }
    }

    var height: Int {
        switch self {
        case .hd1280: return 720
        case .laptop1440: return 900
        case .fullHD1920: return 1080
        case .qhd2560: return 1440
        }
    }

    var shortLabel: String {
        "\(width)×\(height)"
    }

    var label: String {
        switch self {
        case .hd1280: return "1280 × 720 (HD)"
        case .laptop1440: return "1440 × 900 (Laptop)"
        case .fullHD1920: return "1920 × 1080 (Full HD)"
        case .qhd2560: return "2560 × 1440 (2K)"
        }
    }
}

enum SearchEngine: String, CaseIterable, Identifiable, Codable {
    case google
    case duckDuckGo
    case startpage
    case bing

    var id: String { rawValue }

    var label: String {
        switch self {
        case .google: return "Google"
        case .duckDuckGo: return "DuckDuckGo"
        case .startpage: return "Startpage"
        case .bing: return "Bing"
        }
    }

    func searchURL(for query: String) -> String {
        let encoded = query.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? query
        switch self {
        case .google: return "https://www.google.com/search?q=\(encoded)"
        case .duckDuckGo: return "https://duckduckgo.com/?q=\(encoded)"
        case .startpage: return "https://www.startpage.com/sp/search?query=\(encoded)"
        case .bing: return "https://www.bing.com/search?q=\(encoded)"
        }
    }
}

struct TabConfig: Equatable, Codable {
    var desktopMode: Bool = true
    var resolution: DesktopResolution = .fullHD1920
    var platform: DesktopPlatform = .windows

    var badgeText: String {
        desktopMode ? "\(resolution.shortLabel) · \(platform.shortLabel)" : "MOBIL"
    }
}
