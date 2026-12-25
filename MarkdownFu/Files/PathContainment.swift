import Foundation

/// Decides whether a file may be shown inside a document: it must exist and,
/// after resolving every symlink, live inside the document's directory tree.
enum PathContainment {
    /// Returns the fully resolved path, or nil when the path does not exist.
    static func realPath(_ path: String) -> String? {
        guard let resolved = realpath(path, nil) else { return nil }
        defer { free(resolved) }
        return String(cString: resolved)
    }

    /// True when `candidate` resolves to an existing regular file inside `root`.
    static func isContained(_ candidate: URL, in root: URL) -> Bool {
        guard let rootReal = realPath(root.path), let fileReal = realPath(candidate.path) else {
            return false
        }
        var isDir: ObjCBool = false
        guard FileManager.default.fileExists(atPath: fileReal, isDirectory: &isDir), !isDir.boolValue else {
            return false
        }
        let prefix = rootReal.hasSuffix("/") ? rootReal : rootReal + "/"
        return fileReal.hasPrefix(prefix)
    }
}
