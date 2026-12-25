import Foundation

/// The reader page shell and its bundled script and stylesheet.
enum PageAssets {
    static let contentID = "__mdfu_content__"

    static let script: String = resource("reader", "js")
    static let stylesheet: String = resource("reader", "css")

    /// Content Security Policy: no scripts from the document at all, images only from the asset scheme.
    static let contentSecurityPolicy =
        "default-src 'none'; img-src \(AssetURL.scheme):; style-src 'unsafe-inline'; base-uri 'none'; form-action 'none'"

    static var shell: String {
        """
        <!DOCTYPE html>
        <html>
        <head>
        <meta charset="utf-8">
        <meta http-equiv="Content-Security-Policy" content="\(contentSecurityPolicy)">
        <meta name="color-scheme" content="light dark">
        <style>\(stylesheet)</style>
        </head>
        <body>
        <article id="\(contentID)" class="markdown-body"></article>
        </body>
        </html>
        """
    }

    private static func resource(_ name: String, _ ext: String) -> String {
        guard let url = Bundle.main.url(forResource: name, withExtension: ext) else {
            fatalError("Missing bundled resource \(name).\(ext)")
        }
        do {
            return try String(contentsOf: url, encoding: .utf8)
        } catch {
            fatalError("Could not read bundled resource \(name).\(ext): \(error)")
        }
    }
}
