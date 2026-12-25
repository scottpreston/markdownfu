import Foundation

enum LinkAction: Equatable {
    /// Scroll to an element id in the current page (empty id means the top).
    case scrollToAnchor(String)
    /// Hand an http(s) URL to the default browser.
    case openExternal(URL)
    /// Open a Markdown file in MarkdownFu, then scroll to the fragment if given.
    case openMarkdown(URL, fragment: String?)
    /// Do nothing.
    case ignore
}

/// Decides what a clicked link does. Pure, so it can be unit tested.
enum NavigationPolicy {
    static let markdownExtensions: Set<String> = ["md", "markdown"]

    static func action(forHref rawHref: String, documentURL: URL) -> LinkAction {
        let href = rawHref.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !href.isEmpty else { return .ignore }

        if href.hasPrefix("#") {
            guard let id = URIScheme.fragment(href) else { return .ignore }
            return .scrollToAnchor(id)
        }

        if let scheme = URIScheme.of(href) {
            switch scheme {
            case "http", "https":
                guard let url = URL(string: href), url.host != nil else { return .ignore }
                return .openExternal(url)
            case "file":
                guard let url = URL(string: href), url.isFileURL else { return .ignore }
                return markdown(URL(fileURLWithPath: url.path), fragment: url.fragment)
            default:
                return .ignore
            }
        }

        guard let path = URIScheme.decodedPath(href), !path.isEmpty else { return .ignore }
        let directory = documentURL.deletingLastPathComponent()
        let target = path.hasPrefix("/") ? URL(fileURLWithPath: path) : directory.appendingPathComponent(path)
        return markdown(target.standardizedFileURL, fragment: URIScheme.fragment(href))
    }

    private static func markdown(_ url: URL, fragment: String?) -> LinkAction {
        guard markdownExtensions.contains(url.pathExtension.lowercased()) else { return .ignore }
        let cleanFragment = (fragment?.isEmpty == true) ? nil : fragment
        return .openMarkdown(url, fragment: cleanFragment)
    }
}
