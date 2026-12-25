import Foundation
import Markdown

/// Renders GitHub Flavored Markdown to an HTML fragment for the reader page.
/// Raw HTML in the source is always shown escaped, as text.
final class HTMLRenderer {
    private let images: LocalImageResolver
    private var slugs = SlugGenerator()
    private var out = ""
    private var alignments: [Table.ColumnAlignment?] = []

    init(documentURL: URL) {
        images = LocalImageResolver(documentDirectory: documentURL.deletingLastPathComponent())
    }

    static func render(_ markdown: String, documentURL: URL) -> String {
        HTMLRenderer(documentURL: documentURL).render(markdown)
    }

    func render(_ markdown: String) -> String {
        out = ""
        slugs = SlugGenerator()
        visit(Document(parsing: markdown))
        return out
    }

    private func children(_ markup: Markup) {
        for child in markup.children { visit(child) }
    }

    private func esc(_ s: String) -> String { HTMLEscape.text(s) }

    // swiftlint:disable:next cyclomatic_complexity function_body_length
    private func visit(_ markup: Markup) {
        switch markup {
        case let heading as Heading:
            let id = slugs.slug(for: heading.plainText)
            out += "<h\(heading.level) id=\"\(esc(id))\">"
            children(heading)
            out += "</h\(heading.level)>\n"

        case is Paragraph:
            out += "<p>"
            children(markup)
            out += "</p>\n"

        case is BlockQuote:
            out += "<blockquote>\n"
            children(markup)
            out += "</blockquote>\n"

        case let list as OrderedList:
            out += list.startIndex == 1 ? "<ol>\n" : "<ol start=\"\(list.startIndex)\">\n"
            children(list)
            out += "</ol>\n"

        case let list as UnorderedList:
            let isTaskList = list.listItems.contains { $0.checkbox != nil }
            out += isTaskList ? "<ul class=\"contains-task-list\">\n" : "<ul>\n"
            children(list)
            out += "</ul>\n"

        case let item as ListItem:
            if let checkbox = item.checkbox {
                let checked = checkbox == .checked ? " checked" : ""
                out += "<li class=\"task-list-item\"><input type=\"checkbox\" disabled\(checked)> "
            } else {
                out += "<li>"
            }
            children(item)
            out += "</li>\n"

        case let code as CodeBlock:
            out += "<pre><code\(languageClass(code.language))>\(esc(code.code))</code></pre>\n"

        case let block as HTMLBlock:
            out += "<div class=\"raw-html\">\(esc(block.rawHTML))</div>\n"

        case is ThematicBreak:
            out += "<hr>\n"

        case let table as Table:
            alignments = table.columnAlignments
            out += "<div class=\"table-wrapper\"><table>\n<thead>\n<tr>"
            children(table.head)
            out += "</tr>\n</thead>\n"
            if table.body.childCount > 0 {
                out += "<tbody>\n"
                children(table.body)
                out += "</tbody>\n"
            }
            out += "</table></div>\n"

        case is Table.Row:
            out += "<tr>"
            children(markup)
            out += "</tr>\n"

        case let cell as Table.Cell:
            let tag = cell.parent is Table.Head ? "th" : "td"
            var attrs = ""
            let index = cell.indexInParent
            if index < alignments.count, let alignment = alignments[index] {
                switch alignment {
                case .left: attrs += " style=\"text-align:left\""
                case .center: attrs += " style=\"text-align:center\""
                case .right: attrs += " style=\"text-align:right\""
                }
            }
            if cell.colspan > 1 { attrs += " colspan=\"\(cell.colspan)\"" }
            if cell.rowspan > 1 { attrs += " rowspan=\"\(cell.rowspan)\"" }
            out += "<\(tag)\(attrs)>"
            children(cell)
            out += "</\(tag)>"

        case let text as Text:
            out += esc(text.string)

        case is Emphasis:
            out += "<em>"; children(markup); out += "</em>"

        case is Strong:
            out += "<strong>"; children(markup); out += "</strong>"

        case is Strikethrough:
            out += "<del>"; children(markup); out += "</del>"

        case let code as InlineCode:
            out += "<code>\(esc(code.code))</code>"

        case let link as Link:
            out += "<a"
            if let destination = link.destination { out += " href=\"\(esc(destination))\"" }
            if let title = link.title, !title.isEmpty { out += " title=\"\(esc(title))\"" }
            out += ">"
            children(link)
            out += "</a>"

        case let image as Image:
            renderImage(image)

        case let html as InlineHTML:
            out += esc(html.rawHTML)

        case is SoftBreak:
            out += "\n"

        case is LineBreak:
            out += "<br>\n"

        case let symbol as SymbolLink:
            // Only produced with symbol-link parsing, which MarkdownFu does not enable.
            if let destination = symbol.destination { out += "<code>\(esc(destination))</code>" }

        default:
            // Document root and any container without its own markup.
            children(markup)
        }
    }

    private func renderImage(_ image: Image) {
        let alt = image.plainText
        if let file = images.resolve(image.source) {
            var tag = "<img src=\"\(esc(AssetURL.string(for: file)))\" alt=\"\(esc(alt))\""
            if let title = image.title, !title.isEmpty { tag += " title=\"\(esc(title))\"" }
            out += tag + ">"
        } else {
            let label = alt.isEmpty ? "Image not shown" : alt
            out += "<span class=\"img-alt\" title=\"Image not shown\">\(esc(label))</span>"
        }
    }

    private func languageClass(_ language: String?) -> String {
        guard let word = language?.split(separator: " ").first else { return "" }
        let allowed = CharacterSet.alphanumerics.union(CharacterSet(charactersIn: "+-_#."))
        let cleaned = String(word.unicodeScalars.filter { allowed.contains($0) })
        return cleaned.isEmpty ? "" : " class=\"language-\(esc(cleaned))\""
    }
}
