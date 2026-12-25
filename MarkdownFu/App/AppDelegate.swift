import AppKit

@main
@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private static var retained: AppDelegate?

    static func main() {
        let app = NSApplication.shared
        let delegate = AppDelegate()
        retained = delegate
        app.delegate = delegate
        app.run()
    }

    private let recentMenuDelegate = RecentDocumentsMenuDelegate()

    private var isRunningTests: Bool {
        ProcessInfo.processInfo.environment["XCTestConfigurationFilePath"] != nil
    }

    func applicationWillFinishLaunching(_ notification: Notification) {
        NSApp.appearance = AppearanceSetting.current.nsAppearance
        NSApp.mainMenu = MainMenu.build(recentMenuDelegate: recentMenuDelegate, appTarget: self)
        ContentRules.shared.compile()
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        let isDefaultLaunch = notification.userInfo?[NSApplication.launchIsDefaultUserInfoKey] as? Bool == true
        if isDefaultLaunch, !isRunningTests, NSDocumentController.shared.documents.isEmpty {
            NSDocumentController.shared.openDocument(nil)
        }
    }

    func applicationShouldOpenUntitledFile(_ sender: NSApplication) -> Bool { false }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        if !flag, !isRunningTests { NSDocumentController.shared.openDocument(nil) }
        return false
    }

    func applicationSupportsSecureRestorableState(_ app: NSApplication) -> Bool { true }

    // MARK: - Menu actions

    @objc func makeDefaultViewer(_ sender: Any?) {
        DefaultViewer.makeDefault()
    }

    @objc func chooseAppearance(_ sender: NSMenuItem) {
        guard let raw = sender.representedObject as? String, let setting = AppearanceSetting(rawValue: raw) else {
            preconditionFailure("Appearance menu item without a valid setting")
        }
        AppearanceSetting.apply(setting)
    }
}

extension AppDelegate: NSMenuItemValidation {
    func validateMenuItem(_ item: NSMenuItem) -> Bool {
        if item.action == #selector(chooseAppearance(_:)) {
            item.state = (item.representedObject as? String) == AppearanceSetting.current.rawValue ? .on : .off
        }
        return true
    }
}
