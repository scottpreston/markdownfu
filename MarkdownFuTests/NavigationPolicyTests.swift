import XCTest
@testable import MarkdownFu

final class NavigationPolicyTests: XCTestCase {
    private let doc = URL(fileURLWithPath: "/Users/me/docs/README.md")

    private func action(_ href: String) -> LinkAction {
        NavigationPolicy.action(forHref: href, documentURL: doc)
    }

    func testAnchor() {
        XCTAssertEqual(action("#install-steps"), .scrollToAnchor("install-steps"))
        XCTAssertEqual(action("#caf%C3%A9"), .scrollToAnchor("café"))
    }

    func testWebLinksOpenExternally() {
        XCTAssertEqual(action("https://example.com/a?b=c"), .openExternal(URL(string: "https://example.com/a?b=c")!))
        XCTAssertEqual(action("HTTP://example.com"), .openExternal(URL(string: "HTTP://example.com")!))
    }

    func testRelativeMarkdownOpensInApp() {
        XCTAssertEqual(action("guide/second.md"),
                       .openMarkdown(URL(fileURLWithPath: "/Users/me/docs/guide/second.md"), fragment: nil))
        XCTAssertEqual(action("../other.markdown#usage"),
                       .openMarkdown(URL(fileURLWithPath: "/Users/me/other.markdown"), fragment: "usage"))
        XCTAssertEqual(action("My%20Notes.MD"),
                       .openMarkdown(URL(fileURLWithPath: "/Users/me/docs/My Notes.MD"), fragment: nil))
    }

    func testFileURLToMarkdown() {
        XCTAssertEqual(action("file:///tmp/x.md#top"),
                       .openMarkdown(URL(fileURLWithPath: "/tmp/x.md"), fragment: "top"))
    }

    func testEverythingElseIsIgnored() {
        XCTAssertEqual(action("mailto:a@example.com"), .ignore)
        XCTAssertEqual(action("javascript:alert(1)"), .ignore)
        XCTAssertEqual(action("LICENSE"), .ignore)
        XCTAssertEqual(action("image.png"), .ignore)
        XCTAssertEqual(action("ftp://example.com/x.md"), .ignore)
        XCTAssertEqual(action(""), .ignore)
    }
}
