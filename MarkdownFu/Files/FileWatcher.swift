import Foundation

/// Watches one file path and reports changes, including atomic replacement
/// (write-to-temp then rename), deletion and reappearance. Calls `onChange`
/// on the main queue, debounced.
final class FileWatcher {
    private let path: String
    private let onChange: () -> Void
    private let queue = DispatchQueue(label: "MarkdownFu.FileWatcher")
    private var fileSource: DispatchSourceFileSystemObject?
    private var directorySource: DispatchSourceFileSystemObject?
    private var pendingNotify: DispatchWorkItem?
    private var stopped = false

    static let debounce: DispatchTimeInterval = .milliseconds(100)
    static let reopenDelay: DispatchTimeInterval = .milliseconds(50)
    static let reopenAttempts = 20

    init(url: URL, onChange: @escaping () -> Void) {
        self.path = url.path
        self.onChange = onChange
        queue.async { self.attachToFile(attemptsLeft: 0, notifyOnAttach: false) }
    }

    deinit {
        fileSource?.cancel()
        directorySource?.cancel()
    }

    func stop() {
        queue.sync {
            stopped = true
            pendingNotify?.cancel()
            fileSource?.cancel()
            fileSource = nil
            directorySource?.cancel()
            directorySource = nil
        }
    }

    // MARK: - On `queue`

    private func attachToFile(attemptsLeft: Int, notifyOnAttach: Bool) {
        guard !stopped else { return }
        let fd = open(path, O_EVTONLY)
        if fd < 0 {
            if attemptsLeft > 0 {
                queue.asyncAfter(deadline: .now() + Self.reopenDelay) {
                    self.attachToFile(attemptsLeft: attemptsLeft - 1, notifyOnAttach: notifyOnAttach)
                }
            } else if directorySource == nil {
                // The file is gone for now: report it once, then wait for the directory to change.
                scheduleNotify()
                attachToDirectory()
            }
            return
        }
        directorySource?.cancel()
        directorySource = nil

        let source = DispatchSource.makeFileSystemObjectSource(
            fileDescriptor: fd,
            eventMask: [.write, .extend, .attrib, .delete, .rename, .link, .revoke],
            queue: queue
        )
        source.setEventHandler { [weak self, unowned source] in
            guard let self else { return }
            let events = source.data
            if !events.isDisjoint(with: [.delete, .rename, .revoke, .link]) {
                // Atomic save or removal: our descriptor points at the old inode. Re-attach by path.
                source.cancel()
                self.fileSource = nil
                self.scheduleNotify()
                self.attachToFile(attemptsLeft: Self.reopenAttempts, notifyOnAttach: true)
            } else {
                self.scheduleNotify()
            }
        }
        source.setCancelHandler { close(fd) }
        fileSource = source
        source.resume()
        if notifyOnAttach {
            // Re-attached after a replacement or reappearance: the new file is the change.
            scheduleNotify()
        }
    }

    private func attachToDirectory() {
        guard !stopped, directorySource == nil else { return }
        let dir = (path as NSString).deletingLastPathComponent
        let fd = open(dir, O_EVTONLY)
        // If the directory itself is gone there is nothing left to watch; the reader
        // already shows the "could not be found" state and Command-R retries.
        guard fd >= 0 else { return }
        let source = DispatchSource.makeFileSystemObjectSource(fileDescriptor: fd, eventMask: [.write], queue: queue)
        source.setEventHandler { [weak self] in
            guard let self, self.fileSource == nil else { return }
            self.attachToFile(attemptsLeft: 0, notifyOnAttach: true)
        }
        source.setCancelHandler { close(fd) }
        directorySource = source
        source.resume()
    }

    private func scheduleNotify() {
        pendingNotify?.cancel()
        let item = DispatchWorkItem { [weak self] in
            guard let self else { return }
            self.pendingNotify = nil
            DispatchQueue.main.async {
                guard !self.stopped else { return }
                self.onChange()
            }
        }
        pendingNotify = item
        queue.asyncAfter(deadline: .now() + Self.debounce, execute: item)
    }
}
