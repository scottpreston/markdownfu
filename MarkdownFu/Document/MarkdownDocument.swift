import AppKit

/// A read-only Markdown document. MarkdownFu never writes to the source file.
final class MarkdownDocument: NSDocument {
    private var initialText: String?
    private var reader: ReaderController?

    override class var autosavesInPlace: Bool { false }
    override class var writableTypes: [String] { [] }
    override class func isNativeType(_ type: String) -> Bool { false }
    override class var preservesVersions: Bool { false }

    override func read(from url: URL, ofType typeName: String) throws {
        initialText = try TextLoader.load(url)
    }

    override func data(ofType typeName: String) throws -> Data {
        throw CocoaError(.featureUnsupported, userInfo: [NSLocalizedDescriptionKey: "MarkdownFu is a viewer and never saves files."])
    }

    override func makeWindowControllers() {
        guard let url = fileURL, let text = initialText else {
            preconditionFailure("makeWindowControllers called before the document was read")
        }
        initialText = nil
        let reader = ReaderController(fileURL: url, text: text)
        self.reader = reader
        addWindowController(DocumentWindowController(reader: reader))
    }

    override var fileURL: URL? {
        didSet {
            guard let url = fileURL, let reader else { return }
            DispatchQueue.main.async { reader.fileMoved(to: url) }
        }
    }

    /// Coordinated writes (other Cocoa apps) arrive here; the FileWatcher covers everything else.
    override func presentedItemDidChange() {
        DispatchQueue.main.async { [weak self] in
            self?.reader?.reload(force: false)
        }
    }

    func scroll(to fragment: String) {
        reader?.scroll(to: fragment)
    }

    override func close() {
        reader?.stop()
        reader = nil
        super.close()
    }

    override func validateUserInterfaceItem(_ item: NSValidatedUserInterfaceItem) -> Bool {
        switch item.action {
        case #selector(save(_:)), #selector(saveAs(_:)), #selector(saveTo(_:)),
             #selector(duplicate(_:)), #selector(rename(_:)), #selector(move(_:)),
             #selector(revertToSaved(_:)), #selector(browseVersions(_:)):
            return false
        default:
            return super.validateUserInterfaceItem(item)
        }
    }
}
