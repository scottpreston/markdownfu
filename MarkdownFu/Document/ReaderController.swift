import AppKit
import WebKit

/// What the reader shows when the file cannot be displayed.
struct LoadFailure: Equatable {
    let title: String
    let detail: String?

    init(_ error: Error) {
        let ns = error as NSError
        title = ns.localizedDescription
        detail = ns.localizedRecoverySuggestion
    }

    init(title: String, detail: String?) {
        self.title = title
        self.detail = detail
    }
}

enum FindStatus { case idle, found, notFound }

/// Owns one document's web view, file watcher, rendering, find and zoom.
@MainActor
final class ReaderController: NSObject, ObservableObject {
    static let world = WKContentWorld.world(name: "MarkdownFu")
    static let zoomSteps: [CGFloat] = [0.5, 0.67, 0.75, 0.8, 0.9, 1.0, 1.1, 1.25, 1.5, 1.75, 2.0, 2.5, 3.0]

    @Published private(set) var failure: LoadFailure?
    @Published var isFindVisible = false
    @Published var findQuery = ""
    @Published private(set) var findStatus: FindStatus = .idle
    @Published private(set) var findFocusRequest = 0

    let webView: ReaderWebView
    private(set) var fileURL: URL
    private let assets: AssetSchemeHandler
    private var watcher: FileWatcher?
    private var lastText: String?
    private var pageReady = false
    private var hasRendered = false
    private var pendingHTML: String?
    private var pendingFragment: String?

    init(fileURL: URL, text: String) {
        self.fileURL = fileURL
        assets = AssetSchemeHandler(documentDirectory: fileURL.deletingLastPathComponent())

        let config = WKWebViewConfiguration()
        config.websiteDataStore = .nonPersistent()
        config.setURLSchemeHandler(assets, forURLScheme: AssetURL.scheme)
        config.defaultWebpagePreferences.allowsContentJavaScript = false
        config.preferences.javaScriptCanOpenWindowsAutomatically = false
        config.mediaTypesRequiringUserActionForPlayback = .all
        config.userContentController.addUserScript(
            WKUserScript(source: PageAssets.script, injectionTime: .atDocumentEnd, forMainFrameOnly: true, in: Self.world)
        )
        webView = ReaderWebView(frame: .zero, configuration: config)
        webView.allowsBackForwardNavigationGestures = false
        webView.allowsMagnification = true
        super.init()

        config.userContentController.add(WeakScriptMessageHandler(self), contentWorld: Self.world, name: "mdfu")
        webView.navigationDelegate = self
        webView.uiDelegate = self
        webView.onDropMarkdown = { urls in
            urls.forEach { DocumentOpener.open($0, fragment: nil) }
        }

        show(text)
        startWatching()
        ContentRules.shared.whenReady { [weak self] rules in
            guard let self else { return }
            self.webView.configuration.userContentController.add(rules)
            self.webView.loadHTMLString(PageAssets.shell, baseURL: nil)
        }
    }

    func stop() {
        watcher?.stop()
        watcher = nil
        webView.configuration.userContentController.removeAllScriptMessageHandlers()
    }

    // MARK: - File

    func fileMoved(to url: URL) {
        guard url != fileURL else { return }
        fileURL = url
        assets.documentDirectory = url.deletingLastPathComponent()
        startWatching()
        reload(force: true)
    }

    private func startWatching() {
        watcher?.stop()
        watcher = FileWatcher(url: fileURL) { [weak self] in
            self?.reload(force: false)
        }
    }

    /// Re-read the file. Unchanged content is skipped unless `force`.
    func reload(force: Bool) {
        let text: String
        do {
            text = try TextLoader.load(fileURL)
        } catch {
            failure = LoadFailure(error)
            lastText = nil
            return
        }
        failure = nil
        if !force, text == lastText { return }
        show(text)
    }

    private func show(_ text: String) {
        lastText = text
        let html = HTMLRenderer.render(text, documentURL: fileURL)
        if pageReady {
            push(html)
        } else {
            pendingHTML = html
        }
    }

    private func push(_ html: String) {
        let first = !hasRendered
        hasRendered = true
        webView.callAsyncJavaScript(
            "return window.MarkdownFu.update(html, first);",
            arguments: ["html": html, "first": first],
            in: nil,
            in: Self.world
        ) { [weak self] result in
            guard let self else { return }
            if case .failure(let error) = result {
                self.failure = LoadFailure(title: "MarkdownFu could not display this document.", detail: "\(error)")
                return
            }
            if let fragment = self.pendingFragment {
                self.pendingFragment = nil
                self.scroll(to: fragment)
            }
        }
    }

    func scroll(to fragment: String) {
        guard pageReady, hasRendered else {
            pendingFragment = fragment
            return
        }
        webView.callAsyncJavaScript(
            "return window.MarkdownFu.scrollToAnchor(id);",
            arguments: ["id": fragment],
            in: nil,
            in: Self.world
        ) { result in
            if case .failure(let error) = result {
                assertionFailure("scrollToAnchor failed: \(error)")
            }
        }
    }

    fileprivate func pageDidLoad() {
        pageReady = true
        if let html = pendingHTML {
            pendingHTML = nil
            push(html)
        }
    }

    fileprivate func handle(_ action: LinkAction) {
        switch action {
        case .scrollToAnchor(let id):
            scroll(to: id)
        case .openExternal(let url):
            NSWorkspace.shared.open(url)
        case .openMarkdown(let url, let fragment):
            if url.standardizedFileURL == fileURL.standardizedFileURL {
                if let fragment { scroll(to: fragment) }
            } else {
                DocumentOpener.open(url, fragment: fragment)
            }
        case .ignore:
            break
        }
    }

    // MARK: - Find

    func showFind() {
        isFindVisible = true
        findFocusRequest += 1
    }

    func hideFind() {
        isFindVisible = false
        findStatus = .idle
        webView.window?.makeFirstResponder(webView)
    }

    func find(backwards: Bool) {
        guard !findQuery.isEmpty else {
            showFind()
            return
        }
        let configuration = WKFindConfiguration()
        configuration.backwards = backwards
        configuration.wraps = true
        configuration.caseSensitive = false
        webView.find(findQuery, configuration: configuration) { [weak self] result in
            self?.findStatus = result.matchFound ? .found : .notFound
        }
    }

    // MARK: - Zoom

    func zoomIn() {
        if let next = Self.zoomSteps.first(where: { $0 > webView.pageZoom + 0.001 }) { webView.pageZoom = next }
    }

    func zoomOut() {
        if let next = Self.zoomSteps.last(where: { $0 < webView.pageZoom - 0.001 }) { webView.pageZoom = next }
    }

    func actualSize() {
        webView.pageZoom = 1.0
        webView.magnification = 1.0
    }
}

extension ReaderController: WKNavigationDelegate, WKUIDelegate {
    func webView(_ webView: WKWebView, decidePolicyFor action: WKNavigationAction,
                 decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
        guard let url = action.request.url else { return decisionHandler(.cancel) }
        if !pageReady, url.absoluteString == "about:blank", action.navigationType == .other {
            return decisionHandler(.allow)
        }
        // Links are normally intercepted by reader.js; this catches anything else.
        if action.navigationType == .linkActivated {
            handle(NavigationPolicy.action(forHref: url.absoluteString, documentURL: fileURL))
        }
        decisionHandler(.cancel)
    }

    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        pageDidLoad()
    }

    func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
        failure = LoadFailure(title: "MarkdownFu could not display this document.", detail: error.localizedDescription)
    }

    func webViewWebContentProcessDidTerminate(_ webView: WKWebView) {
        pageReady = false
        hasRendered = false
        if let text = lastText { pendingHTML = HTMLRenderer.render(text, documentURL: fileURL) }
        webView.loadHTMLString(PageAssets.shell, baseURL: nil)
    }

    func webView(_ webView: WKWebView, createWebViewWith configuration: WKWebViewConfiguration,
                 for action: WKNavigationAction, windowFeatures: WKWindowFeatures) -> WKWebView? {
        if let url = action.request.url {
            handle(NavigationPolicy.action(forHref: url.absoluteString, documentURL: fileURL))
        }
        return nil
    }
}

extension ReaderController: WKScriptMessageHandler {
    func userContentController(_ controller: WKUserContentController, didReceive message: WKScriptMessage) {
        guard let body = message.body as? [String: Any], body["type"] as? String == "link" else {
            assertionFailure("Unexpected message from reader.js: \(message.body)")
            return
        }
        guard let href = body["href"] as? String else {
            assertionFailure("Link message without href: \(body)")
            return
        }
        handle(NavigationPolicy.action(forHref: href, documentURL: fileURL))
    }
}

/// Breaks the retain cycle WKUserContentController would otherwise create.
final class WeakScriptMessageHandler: NSObject, WKScriptMessageHandler {
    private weak var target: WKScriptMessageHandler?

    init(_ target: WKScriptMessageHandler) { self.target = target }

    func userContentController(_ controller: WKUserContentController, didReceive message: WKScriptMessage) {
        target?.userContentController(controller, didReceive: message)
    }
}
