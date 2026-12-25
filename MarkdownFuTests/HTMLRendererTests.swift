import XCTest
@testable import MarkdownFu

final class HTMLRendererTests: XCTestCase {
    private var dir: TestDirectory!
    private var doc: URL!

    override func setUpWithError() throws {
        dir = try TestDirectory()
        doc = dir.url.appendingPathComponent("README.md")
    }

    private func render(_ md: String) -> String {
        HTMLRenderer.render(md, documentURL: doc)
    }

    func testRawHTMLBlockIsEscaped() {
        let html = render("<script>alert(1)</script>\n")
        XCTAssertFalse(html.contains("<script"))
        XCTAssertTrue(html.contains("&lt;script&gt;alert(1)&lt;/script&gt;"))
    }

    func testInlineHTMLIsEscaped() {
        let html = render("Hello <img src=x onerror=alert(1)> world")
        XCTAssertFalse(html.contains("<img"))
        XCTAssertTrue(html.contains("&lt;img src=x onerror=alert(1)&gt;"))
    }

    func testLinkDestinationIsAttributeEscaped() {
        let html = render("[x](https://example.com/\"onmouseover=\"alert(1))")
        XCTAssertFalse(html.contains("\"onmouseover"))
    }

    func testHeadingsGetDedupedSlugs() {
        let html = render("# Hello, World!\n\n## Hello World\n\n## Hello World\n")
        XCTAssertTrue(html.contains("<h1 id=\"hello-world\">"))
        XCTAssertTrue(html.contains("<h2 id=\"hello-world-1\">"))
        XCTAssertTrue(html.contains("<h2 id=\"hello-world-2\">"))
    }

    func testTableWithAlignment() {
        let html = render("| a | b |\n|:--|--:|\n| 1 | 2 |\n")
        XCTAssertTrue(html.contains("<div class=\"table-wrapper\"><table>"))
        XCTAssertTrue(html.contains("<th style=\"text-align:left\">a</th>"))
        XCTAssertTrue(html.contains("<td style=\"text-align:right\">2</td>"))
    }

    func testTaskListAndStrikethrough() {
        let html = render("- [x] done\n- [ ] todo\n\n~~gone~~\n")
        XCTAssertTrue(html.contains("<ul class=\"contains-task-list\">"))
        XCTAssertTrue(html.contains("<input type=\"checkbox\" disabled checked>"))
        XCTAssertTrue(html.contains("<input type=\"checkbox\" disabled>"))
        XCTAssertTrue(html.contains("<del>gone</del>"))
    }

    func testFencedCodePreservesIndentationAndEscapes() {
        let html = render("```swift\nfunc f() {\n    if a < b { }\n\treturn\n}\n```\n")
        XCTAssertTrue(html.contains("<pre><code class=\"language-swift\">func f() {\n    if a &lt; b { }\n\treturn\n}\n</code></pre>"))
    }

    func testRemoteImageShowsAltText() {
        let html = render("![Logo](https://example.com/logo.png)")
        XCTAssertFalse(html.contains("<img"))
        XCTAssertTrue(html.contains("<span class=\"img-alt\" title=\"Image not shown\">Logo</span>"))
    }

    func testLocalImageUsesAssetScheme() throws {
        try dir.write("images/pic one.png", Data([0x89, 0x50, 0x4E, 0x47]))
        let html = render("![Pic](images/pic%20one.png)")
        XCTAssertTrue(html.contains("<img src=\"mdfu-asset://local\(dir.url.path)/images/pic%20one.png\" alt=\"Pic\">"), html)
    }

    func testImageOutsideTreeShowsAltText() throws {
        let outside = try TestDirectory()
        try outside.write("secret.png", Data([0x89]))
        let html = render("![Secret](\(outside.url.path)/secret.png) ![Up](../secret.png)")
        XCTAssertFalse(html.contains("<img"))
        XCTAssertTrue(html.contains(">Secret</span>"))
        XCTAssertTrue(html.contains(">Up</span>"))
    }

    func testMissingImageShowsAltText() {
        let html = render("![Gone](nope.png)")
        XCTAssertTrue(html.contains(">Gone</span>"))
    }
}
