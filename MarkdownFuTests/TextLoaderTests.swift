import XCTest
@testable import MarkdownFu

final class TextLoaderTests: XCTestCase {
    func testLoadsUTF8AndStripsBOM() throws {
        let dir = try TestDirectory()
        let file = try dir.write("a.md", Data([0xEF, 0xBB, 0xBF] + Array("# Hi ✓".utf8)))
        XCTAssertEqual(try TextLoader.load(file), "# Hi ✓")
    }

    func testMissingFile() throws {
        let dir = try TestDirectory()
        let file = dir.url.appendingPathComponent("nope.md")
        XCTAssertThrowsError(try TextLoader.load(file)) { error in
            XCTAssertEqual(error as? TextLoaderError, .missing(path: file.path))
        }
    }

    func testInvalidUTF8() throws {
        let dir = try TestDirectory()
        let file = try dir.write("bad.md", Data([0x23, 0x20, 0xC3, 0x28, 0xFF]))
        XCTAssertThrowsError(try TextLoader.load(file)) { error in
            XCTAssertEqual(error as? TextLoaderError, .notUTF8(path: file.path))
            XCTAssertNotNil((error as NSError).localizedRecoverySuggestion)
        }
    }

    func testUnreadableFile() throws {
        let dir = try TestDirectory()
        let file = try dir.write("locked.md", "# Locked")
        try FileManager.default.setAttributes([.posixPermissions: 0o000], ofItemAtPath: file.path)
        defer { try? FileManager.default.setAttributes([.posixPermissions: 0o644], ofItemAtPath: file.path) }
        XCTAssertThrowsError(try TextLoader.load(file)) { error in
            guard case .unreadable = error as? TextLoaderError else {
                return XCTFail("Expected unreadable, got \(error)")
            }
        }
    }
}
