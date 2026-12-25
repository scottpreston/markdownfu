import SwiftUI
import WebKit

struct ReaderView: View {
    @ObservedObject var reader: ReaderController

    var body: some View {
        VStack(spacing: 0) {
            if reader.isFindVisible {
                FindBar(reader: reader)
                Divider()
            }
            ZStack {
                WebViewHost(webView: reader.webView)
                if let failure = reader.failure {
                    ErrorView(failure: failure) { reader.reload(force: true) }
                }
            }
        }
        .frame(minWidth: 360, minHeight: 240)
    }
}

private struct WebViewHost: NSViewRepresentable {
    let webView: WKWebView

    func makeNSView(context: Context) -> WKWebView { webView }
    func updateNSView(_ nsView: WKWebView, context: Context) {}
}
