import AppKit

/// Builds the menu bar in code. Reader actions use nil targets so they reach
/// the key window's DocumentWindowController via the responder chain.
@MainActor
enum MainMenu {
    static func build(recentMenuDelegate: RecentDocumentsMenuDelegate, appTarget: AppDelegate) -> NSMenu {
        let main = NSMenu()
        main.addItem(submenu(appMenu(appTarget)))
        main.addItem(submenu(fileMenu(recentMenuDelegate)))
        main.addItem(submenu(editMenu()))
        main.addItem(submenu(viewMenu(appTarget)))
        let window = windowMenu()
        main.addItem(submenu(window))
        NSApp.windowsMenu = window
        return main
    }

    private static func submenu(_ menu: NSMenu) -> NSMenuItem {
        let item = NSMenuItem(title: menu.title, action: nil, keyEquivalent: "")
        item.submenu = menu
        return item
    }

    private static func item(_ title: String, _ action: Selector?, _ key: String = "",
                             _ modifiers: NSEvent.ModifierFlags = .command) -> NSMenuItem {
        let item = NSMenuItem(title: title, action: action, keyEquivalent: key)
        item.keyEquivalentModifierMask = modifiers
        return item
    }

    private static func appMenu(_ appTarget: AppDelegate) -> NSMenu {
        let menu = NSMenu(title: "MarkdownFu")
        menu.addItem(item("About MarkdownFu", #selector(NSApplication.orderFrontStandardAboutPanel(_:))))
        menu.addItem(.separator())
        let makeDefault = item("Make Default for Markdown Files…", #selector(AppDelegate.makeDefaultViewer(_:)))
        makeDefault.target = appTarget
        menu.addItem(makeDefault)
        menu.addItem(.separator())
        let services = NSMenu(title: "Services")
        NSApp.servicesMenu = services
        let servicesItem = item("Services", nil)
        servicesItem.submenu = services
        menu.addItem(servicesItem)
        menu.addItem(.separator())
        menu.addItem(item("Hide MarkdownFu", #selector(NSApplication.hide(_:)), "h"))
        menu.addItem(item("Hide Others", #selector(NSApplication.hideOtherApplications(_:)), "h", [.command, .option]))
        menu.addItem(item("Show All", #selector(NSApplication.unhideAllApplications(_:))))
        menu.addItem(.separator())
        menu.addItem(item("Quit MarkdownFu", #selector(NSApplication.terminate(_:)), "q"))
        return menu
    }

    private static func fileMenu(_ recentDelegate: RecentDocumentsMenuDelegate) -> NSMenu {
        let menu = NSMenu(title: "File")
        menu.addItem(item("Open…", #selector(NSDocumentController.openDocument(_:)), "o"))
        let recent = NSMenu(title: "Open Recent")
        recent.delegate = recentDelegate
        let recentItem = item("Open Recent", nil)
        recentItem.submenu = recent
        menu.addItem(recentItem)
        menu.addItem(.separator())
        menu.addItem(item("Close", #selector(NSWindow.performClose(_:)), "w"))
        menu.addItem(.separator())
        menu.addItem(item("Show in Finder", #selector(DocumentWindowController.showInFinder(_:)), "r", [.command, .shift]))
        return menu
    }

    private static func editMenu() -> NSMenu {
        let menu = NSMenu(title: "Edit")
        menu.addItem(item("Copy", #selector(NSText.copy(_:)), "c"))
        menu.addItem(item("Select All", #selector(NSText.selectAll(_:)), "a"))
        menu.addItem(.separator())
        let find = NSMenu(title: "Find")
        find.addItem(item("Find…", #selector(DocumentWindowController.showFindBar(_:)), "f"))
        find.addItem(item("Find Next", #selector(DocumentWindowController.findNextMatch(_:)), "g"))
        find.addItem(item("Find Previous", #selector(DocumentWindowController.findPreviousMatch(_:)), "g", [.command, .shift]))
        let findItem = item("Find", nil)
        findItem.submenu = find
        menu.addItem(findItem)
        return menu
    }

    private static func viewMenu(_ appTarget: AppDelegate) -> NSMenu {
        let menu = NSMenu(title: "View")
        menu.addItem(item("Reload", #selector(DocumentWindowController.reloadFromDisk(_:)), "r"))
        menu.addItem(.separator())
        let appearance = NSMenu(title: "Appearance")
        for setting in AppearanceSetting.allCases {
            let entry = item(setting.title, #selector(AppDelegate.chooseAppearance(_:)))
            entry.target = appTarget
            entry.representedObject = setting.rawValue
            appearance.addItem(entry)
            if setting == .system { appearance.addItem(.separator()) }
        }
        let appearanceItem = item("Appearance", nil)
        appearanceItem.submenu = appearance
        menu.addItem(appearanceItem)
        menu.addItem(.separator())
        menu.addItem(item("Actual Size", #selector(DocumentWindowController.actualSizeReader(_:)), "0"))
        menu.addItem(item("Zoom In", #selector(DocumentWindowController.zoomInReader(_:)), "+"))
        // Command-= is the unshifted Zoom In on most layouts.
        let zoomInAlt = item("Zoom In", #selector(DocumentWindowController.zoomInReader(_:)), "=")
        zoomInAlt.isHidden = true
        zoomInAlt.allowsKeyEquivalentWhenHidden = true
        menu.addItem(zoomInAlt)
        menu.addItem(item("Zoom Out", #selector(DocumentWindowController.zoomOutReader(_:)), "-"))
        menu.addItem(.separator())
        menu.addItem(item("Enter Full Screen", #selector(NSWindow.toggleFullScreen(_:)), "f", [.command, .control]))
        return menu
    }

    private static func windowMenu() -> NSMenu {
        let menu = NSMenu(title: "Window")
        menu.addItem(item("Minimize", #selector(NSWindow.performMiniaturize(_:)), "m"))
        menu.addItem(item("Zoom", #selector(NSWindow.performZoom(_:))))
        menu.addItem(.separator())
        menu.addItem(item("Bring All to Front", #selector(NSApplication.arrangeInFront(_:))))
        return menu
    }
}

/// Fills File › Open Recent from NSDocumentController each time it opens.
final class RecentDocumentsMenuDelegate: NSObject, NSMenuDelegate {
    func menuNeedsUpdate(_ menu: NSMenu) {
        menu.removeAllItems()
        let controller = NSDocumentController.shared
        for url in controller.recentDocumentURLs {
            let item = NSMenuItem(title: url.lastPathComponent, action: #selector(openRecent(_:)), keyEquivalent: "")
            item.target = self
            item.representedObject = url
            item.toolTip = url.path
            item.image = NSWorkspace.shared.icon(forFile: url.path)
            item.image?.size = NSSize(width: 16, height: 16)
            menu.addItem(item)
        }
        if !controller.recentDocumentURLs.isEmpty { menu.addItem(.separator()) }
        menu.addItem(NSMenuItem(title: "Clear Menu",
                                action: #selector(NSDocumentController.clearRecentDocuments(_:)),
                                keyEquivalent: ""))
    }

    @objc private func openRecent(_ sender: NSMenuItem) {
        guard let url = sender.representedObject as? URL else {
            preconditionFailure("Open Recent item without a URL")
        }
        Task { @MainActor in DocumentOpener.open(url, fragment: nil) }
    }
}
