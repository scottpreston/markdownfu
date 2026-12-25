import AppKit
import SwiftUI

/// One window per document, hosting the SwiftUI reader. Menu actions reach it
/// through the responder chain.
final class DocumentWindowController: NSWindowController {
    let reader: ReaderController

    init(reader: ReaderController) {
        self.reader = reader
        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 860, height: 960),
            styleMask: [.titled, .closable, .miniaturizable, .resizable],
            backing: .buffered,
            defer: false
        )
        window.contentView = NSHostingView(rootView: ReaderView(reader: reader))
        window.center()
        super.init(window: window)
        shouldCascadeWindows = true
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) is not supported")
    }

    @objc func reloadFromDisk(_ sender: Any?) { reader.reload(force: true) }
    @objc func showFindBar(_ sender: Any?) { reader.showFind() }
    @objc func findNextMatch(_ sender: Any?) { reader.find(backwards: false) }
    @objc func findPreviousMatch(_ sender: Any?) { reader.find(backwards: true) }
    @objc func zoomInReader(_ sender: Any?) { reader.zoomIn() }
    @objc func zoomOutReader(_ sender: Any?) { reader.zoomOut() }
    @objc func actualSizeReader(_ sender: Any?) { reader.actualSize() }
    @objc func showInFinder(_ sender: Any?) {
        NSWorkspace.shared.activateFileViewerSelecting([reader.fileURL])
    }
}
