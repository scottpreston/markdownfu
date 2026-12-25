import XCTest
@testable import MarkdownFu

final class FileWatcherTests: XCTestCase {
    private func makeWatcher(_ file: URL, _ exp: XCTestExpectation) -> FileWatcher {
        let watcher = FileWatcher(url: file) { exp.fulfill() }
        // Let the watcher attach before changing the file.
        RunLoop.main.run(until: Date().addingTimeInterval(0.2))
        return watcher
    }

    func testInPlaceWriteNotifies() throws {
        let dir = try TestDirectory()
        let file = try dir.write("a.md", "one")
        let exp = expectation(description: "change")
        let watcher = makeWatcher(file, exp)
        let handle = try FileHandle(forWritingTo: file)
        try handle.seekToEnd()
        try handle.write(contentsOf: Data(" two".utf8))
        try handle.close()
        wait(for: [exp], timeout: 3)
        watcher.stop()
    }

    func testAtomicReplaceNotifiesAndKeepsWatching() throws {
        let dir = try TestDirectory()
        let file = try dir.write("a.md", "one")
        let first = expectation(description: "first replace")
        first.assertForOverFulfill = false
        var expectations = [first]
        let watcher = FileWatcher(url: file) { expectations.first?.fulfill() }
        RunLoop.main.run(until: Date().addingTimeInterval(0.2))

        try Data("two".utf8).write(to: file, options: .atomic)
        wait(for: [first], timeout: 3)

        // After re-attaching to the new inode, a second save must still be seen.
        RunLoop.main.run(until: Date().addingTimeInterval(0.4))
        let second = expectation(description: "second replace")
        second.assertForOverFulfill = false
        expectations = [second]
        let temp = try dir.write("tmp-save.md", "three")
        _ = try FileManager.default.replaceItemAt(file, withItemAt: temp)
        wait(for: [second], timeout: 3)
        watcher.stop()
    }

    func testDeleteThenRecreateNotifies() throws {
        let dir = try TestDirectory()
        let file = try dir.write("a.md", "one")
        let gone = expectation(description: "deleted")
        gone.assertForOverFulfill = false
        var expectations = [gone]
        let watcher = FileWatcher(url: file) { expectations.first?.fulfill() }
        RunLoop.main.run(until: Date().addingTimeInterval(0.2))

        try FileManager.default.removeItem(at: file)
        wait(for: [gone], timeout: 3)
        // Wait past the re-open retries so the watcher falls back to watching the directory.
        RunLoop.main.run(until: Date().addingTimeInterval(1.5))

        let back = expectation(description: "recreated")
        back.assertForOverFulfill = false
        expectations = [back]
        try dir.write("a.md", "again")
        wait(for: [back], timeout: 3)
        watcher.stop()
    }
}
