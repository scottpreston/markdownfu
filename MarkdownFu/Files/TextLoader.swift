import Foundation

/// Errors shown to the reader when a Markdown file cannot be displayed.
enum TextLoaderError: LocalizedError, Equatable {
    case missing(path: String)
    case unreadable(path: String, reason: String)
    case notUTF8(path: String)

    var errorDescription: String? {
        switch self {
        case .missing(let path):
            return "“\(Self.name(path))” could not be found."
        case .unreadable(let path, _):
            return "“\(Self.name(path))” could not be read."
        case .notUTF8(let path):
            return "“\(Self.name(path))” is not valid UTF-8 text."
        }
    }

    var recoverySuggestion: String? {
        switch self {
        case .missing(let path):
            return "The file may have been moved, renamed or deleted. MarkdownFu will show it again if it reappears at \(path)."
        case .unreadable(_, let reason):
            return "\(reason) Check the file's permissions in Finder › Get Info."
        case .notUTF8:
            return "MarkdownFu only opens UTF-8 encoded Markdown. Re-save the file as UTF-8 in your editor."
        }
    }

    private static func name(_ path: String) -> String {
        (path as NSString).lastPathComponent
    }
}

/// Reads a Markdown file as strict UTF-8. Never writes.
enum TextLoader {
    static func load(_ url: URL) throws -> String {
        let path = url.path
        let data: Data
        do {
            data = try Data(contentsOf: url)
        } catch let error as CocoaError {
            switch error.code {
            case .fileReadNoSuchFile, .fileNoSuchFile:
                throw TextLoaderError.missing(path: path)
            case .fileReadNoPermission:
                throw TextLoaderError.unreadable(path: path, reason: "You don't have permission to read it.")
            default:
                throw TextLoaderError.unreadable(path: path, reason: error.localizedDescription)
            }
        }
        return try decode(data, path: path)
    }

    static func decode(_ data: Data, path: String) throws -> String {
        var bytes = data
        let bom: [UInt8] = [0xEF, 0xBB, 0xBF]
        if bytes.starts(with: bom) {
            bytes = bytes.dropFirst(bom.count)
        }
        // String(data:encoding:) returns nil on any invalid sequence: that is the strict check we want.
        guard let text = String(data: bytes, encoding: .utf8) else {
            throw TextLoaderError.notUTF8(path: path)
        }
        return text
    }
}
