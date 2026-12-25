import AppKit

/// Opens a Markdown file in MarkdownFu (or brings its window forward) and
/// optionally scrolls to a heading.
@MainActor
enum DocumentOpener {
    static func open(_ url: URL, fragment: String?) {
        NSDocumentController.shared.openDocument(withContentsOf: url, display: true) { document, _, error in
            if let error {
                NSApp.presentError(error)
                return
            }
            if let fragment, let document = document as? MarkdownDocument {
                document.scroll(to: fragment)
            }
        }
    }
}
