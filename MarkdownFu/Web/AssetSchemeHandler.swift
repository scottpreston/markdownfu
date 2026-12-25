import Foundation
import UniformTypeIdentifiers
import WebKit

enum AssetURL {
    static let scheme = "mdfu-asset"
    static let host = "local"

    static func string(for fileURL: URL) -> String {
        var components = URLComponents()
        components.scheme = scheme
        components.host = host
        components.path = fileURL.path
        guard let url = components.url else {
            preconditionFailure("Could not build asset URL for \(fileURL.path)")
        }
        return url.absoluteString
    }
}

/// Serves local images to the reader page. Every request is re-checked:
/// the file must be an image inside the document directory tree after
/// resolving symlinks. Anything else fails, and the page shows alt text.
final class AssetSchemeHandler: NSObject, WKURLSchemeHandler {
    var documentDirectory: URL

    init(documentDirectory: URL) {
        self.documentDirectory = documentDirectory
    }

    func webView(_ webView: WKWebView, start task: WKURLSchemeTask) {
        guard let url = task.request.url, url.scheme == AssetURL.scheme, url.host == AssetURL.host else {
            return fail(task, code: NSURLErrorUnsupportedURL)
        }
        let file = URL(fileURLWithPath: url.path)
        guard PathContainment.isContained(file, in: documentDirectory) else {
            return fail(task, code: NSURLErrorNoPermissionsToReadFile)
        }
        guard let type = UTType(filenameExtension: file.pathExtension), type.conforms(to: .image),
              let mime = type.preferredMIMEType else {
            return fail(task, code: NSURLErrorUnsupportedURL)
        }
        let data: Data
        do {
            data = try Data(contentsOf: file)
        } catch {
            return task.didFailWithError(error)
        }
        guard let response = HTTPURLResponse(
            url: url, statusCode: 200, httpVersion: "HTTP/1.1",
            headerFields: ["Content-Type": mime, "Content-Length": String(data.count)]
        ) else {
            preconditionFailure("Could not build response for \(url)")
        }
        task.didReceive(response)
        task.didReceive(data)
        task.didFinish()
    }

    func webView(_ webView: WKWebView, stop task: WKURLSchemeTask) {}

    private func fail(_ task: WKURLSchemeTask, code: Int) {
        task.didFailWithError(NSError(domain: NSURLErrorDomain, code: code))
    }
}
