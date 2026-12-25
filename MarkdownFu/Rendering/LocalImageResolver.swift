import Foundation

/// Maps a Markdown image source to a file inside the document directory tree.
/// Remote sources, missing files and anything outside the tree (after
/// resolving symlinks) are not shown: `resolve` returns nil and the renderer
/// shows the alt text instead. That absence is the intended, documented state.
struct LocalImageResolver {
    let documentDirectory: URL

    func resolve(_ source: String?) -> URL? {
        guard let source = source?.trimmingCharacters(in: .whitespaces), !source.isEmpty else { return nil }
        let candidate: URL
        if let scheme = URIScheme.of(source) {
            guard scheme == "file", let url = URL(string: source), url.isFileURL else { return nil }
            candidate = url
        } else {
            guard let path = URIScheme.decodedPath(source) else { return nil }
            candidate = path.hasPrefix("/")
                ? URL(fileURLWithPath: path)
                : documentDirectory.appendingPathComponent(path)
        }
        guard PathContainment.isContained(candidate, in: documentDirectory),
              let real = PathContainment.realPath(candidate.path) else { return nil }
        return URL(fileURLWithPath: real)
    }
}

enum URIScheme {
    /// The lowercased scheme of an absolute URI (`https`, `file`, `mailto`…), or nil for a relative reference.
    static func of(_ s: String) -> String? {
        guard let colon = s.firstIndex(of: ":") else { return nil }
        let scheme = s[s.startIndex..<colon]
        guard let first = scheme.unicodeScalars.first, CharacterSet.letters.contains(first) else { return nil }
        let allowed = CharacterSet.alphanumerics.union(CharacterSet(charactersIn: "+-."))
        guard scheme.unicodeScalars.allSatisfy({ allowed.contains($0) && $0.isASCII }) else { return nil }
        return scheme.lowercased()
    }

    /// The path of a relative reference with query and fragment removed and
    /// percent-escapes decoded; nil when the escapes are malformed.
    static func decodedPath(_ s: String) -> String? {
        var path = Substring(s)
        if let hash = path.firstIndex(of: "#") { path = path[..<hash] }
        if let query = path.firstIndex(of: "?") { path = path[..<query] }
        return String(path).removingPercentEncoding
    }

    /// The decoded fragment after `#`, if any.
    static func fragment(_ s: String) -> String? {
        guard let hash = s.firstIndex(of: "#") else { return nil }
        return String(s[s.index(after: hash)...]).removingPercentEncoding
    }
}
