import XCTest
@testable import MarkdownFu

final class PathContainmentTests: XCTestCase {
    func testFileInsideTreeIsContained() throws {
        let dir = try TestDirectory()
        let file = try dir.write("a/b/c.png", "x")
        XCTAssertTrue(PathContainment.isContained(file, in: dir.url))
    }

    func testDotDotEscapeIsRejected() throws {
        let parent = try TestDirectory()
        try parent.write("secret.png", "x")
        let root = parent.url.appendingPathComponent("docs")
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        XCTAssertFalse(PathContainment.isContained(root.appendingPathComponent("../secret.png"), in: root))
    }

    func testSiblingWithSharedPrefixIsRejected() throws {
        let parent = try TestDirectory()
        let root = parent.url.appendingPathComponent("docs")
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        let sibling = try parent.write("docs-private/x.png", "x")
        XCTAssertFalse(PathContainment.isContained(sibling, in: root))
    }

    func testSymlinkPointingOutsideIsRejected() throws {
        let root = try TestDirectory()
        let outside = try TestDirectory()
        let target = try outside.write("secret.png", "x")
        let link = root.url.appendingPathComponent("link.png")
        try FileManager.default.createSymbolicLink(at: link, withDestinationURL: target)
        XCTAssertFalse(PathContainment.isContained(link, in: root.url))
    }

    func testSymlinkedDocumentDirectoryIsResolved() throws {
        let real = try TestDirectory()
        let file = try real.write("pic.png", "x")
        let holder = try TestDirectory()
        let linkedRoot = holder.url.appendingPathComponent("alias")
        try FileManager.default.createSymbolicLink(at: linkedRoot, withDestinationURL: real.url)
        XCTAssertTrue(PathContainment.isContained(linkedRoot.appendingPathComponent("pic.png"), in: linkedRoot))
        XCTAssertTrue(PathContainment.isContained(file, in: linkedRoot))
    }

    func testDirectoryAndMissingFileAreRejected() throws {
        let dir = try TestDirectory()
        try dir.write("sub/x.png", "x")
        XCTAssertFalse(PathContainment.isContained(dir.url.appendingPathComponent("sub"), in: dir.url))
        XCTAssertFalse(PathContainment.isContained(dir.url.appendingPathComponent("missing.png"), in: dir.url))
    }
}
