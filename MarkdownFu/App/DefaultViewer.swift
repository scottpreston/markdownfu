import AppKit
import UniformTypeIdentifiers

/// Makes MarkdownFu the default app for .md and .markdown files. macOS asks
/// the user to confirm the change.
@MainActor
enum DefaultViewer {
    /// Every type .md / .markdown files may resolve to on this Mac. Another
    /// installed app can export its own Markdown type, so include those too.
    static var markdownTypes: [UTType] {
        var types: [UTType] = []
        guard let declared = UTType("net.daringfireball.markdown") else {
            preconditionFailure("net.daringfireball.markdown is not declared in Info.plist")
        }
        types.append(declared)
        for ext in NavigationPolicy.markdownExtensions.sorted() {
            if let type = UTType(filenameExtension: ext), !types.contains(type) {
                types.append(type)
            }
        }
        return types
    }

    static func makeDefault() {
        let appURL = Bundle.main.bundleURL
        let types = markdownTypes
        var failures: [String] = []
        let group = DispatchGroup()
        for type in types {
            group.enter()
            NSWorkspace.shared.setDefaultApplication(at: appURL, toOpen: type) { error in
                DispatchQueue.main.async {
                    if let error { failures.append("\(type.identifier): \(error.localizedDescription)") }
                    group.leave()
                }
            }
        }
        group.notify(queue: .main) {
            let alert = NSAlert()
            if failures.isEmpty {
                alert.messageText = "MarkdownFu is now the default app for Markdown files."
                alert.informativeText = "Double-clicking a .md or .markdown file in Finder opens it in MarkdownFu."
            } else {
                alert.alertStyle = .warning
                alert.messageText = "MarkdownFu could not be made the default for every Markdown type."
                alert.informativeText = failures.joined(separator: "\n")
                    + "\n\nYou can also set it in Finder: select a .md file, choose File › Get Info, pick MarkdownFu under Open with, then click Change All…"
            }
            alert.runModal()
        }
    }
}
