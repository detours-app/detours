import AppKit

/// Menu items that update when shortcuts change
@MainActor
private var dynamicMenuItems: [ShortcutAction: NSMenuItem] = [:]

/// Reference to the view menu for dynamic tab updates
@MainActor
private var viewMenuDelegate: ViewMenuDelegate?

/// Reference to the window menu delegate
@MainActor
private var windowMenuDelegate: WindowMenuDelegate?

@MainActor
func setupMainMenu(target: AppDelegate) {
    let application = NSApplication.shared
    let mainMenu = NSMenu()

    // Detours menu
    let appMenu = NSMenu()
    let appMenuItem = NSMenuItem(title: "Detours", action: nil, keyEquivalent: "")
    appMenuItem.submenu = appMenu
    mainMenu.addItem(appMenuItem)

    appMenu.addItem(withTitle: "About Detours", action: #selector(AppDelegate.showAbout(_:)), keyEquivalent: "")
    appMenu.addItem(withTitle: "Check for Updates...", action: #selector(AppDelegate.checkForUpdates(_:)), keyEquivalent: "")
    appMenu.addItem(NSMenuItem.separator())

    let prefsItem = NSMenuItem(title: "Preferences...", action: #selector(AppDelegate.showPreferences(_:)), keyEquivalent: ",")
    prefsItem.target = target
    appMenu.addItem(prefsItem)
    appMenu.addItem(NSMenuItem.separator())

    appMenu.addItem(withTitle: "Quit Detours", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")

    // File menu
    let fileMenu = NSMenu(title: "File")
    let fileMenuItem = NSMenuItem(title: "File", action: nil, keyEquivalent: "")
    fileMenuItem.submenu = fileMenu
    mainMenu.addItem(fileMenuItem)

    let newFolderItem = createDynamicMenuItem(
        title: "New Folder",
        action: #selector(FileListViewController.newFolder(_:)),
        shortcutAction: .newFolder
    )
    newFolderItem.image = NSImage(systemSymbolName: "folder.badge.plus", accessibilityDescription: nil)
    fileMenu.addItem(newFolderItem)

    // New File submenu
    let newFileMenu = NSMenu()

    let textFileItem = NSMenuItem(title: "Text File", action: #selector(FileListViewController.newTextFile(_:)), keyEquivalent: "n")
    textFileItem.keyEquivalentModifierMask = [.command, .option]
    textFileItem.image = NSImage(systemSymbolName: "doc.text", accessibilityDescription: nil)
    newFileMenu.addItem(textFileItem)

    let markdownFileItem = NSMenuItem(title: "Markdown File", action: #selector(FileListViewController.newMarkdownFile(_:)), keyEquivalent: "")
    markdownFileItem.image = NSImage(systemSymbolName: "doc.richtext", accessibilityDescription: nil)
    newFileMenu.addItem(markdownFileItem)

    newFileMenu.addItem(NSMenuItem.separator())

    let emptyFileItem = NSMenuItem(title: "Empty File...", action: #selector(FileListViewController.newEmptyFile(_:)), keyEquivalent: "")
    emptyFileItem.image = NSImage(systemSymbolName: "doc", accessibilityDescription: nil)
    newFileMenu.addItem(emptyFileItem)

    let newFileMenuItem = NSMenuItem(title: "New File", action: nil, keyEquivalent: "")
    newFileMenuItem.submenu = newFileMenu
    newFileMenuItem.image = NSImage(systemSymbolName: "doc.badge.plus", accessibilityDescription: nil)
    fileMenu.addItem(newFileMenuItem)

    fileMenu.addItem(NSMenuItem.separator())

    let addRemoteHostItem = createDynamicMenuItem(
        title: "Add SSH Server...",
        action: #selector(AppDelegate.addRemoteHost(_:)),
        shortcutAction: .connectToServer,
        target: target
    )
    addRemoteHostItem.image = NSImage(systemSymbolName: "terminal", accessibilityDescription: nil)
    fileMenu.addItem(addRemoteHostItem)

    let connectToNetworkShareItem = NSMenuItem(
        title: "Connect to Network Share...",
        action: #selector(AppDelegate.connectToNetworkShare(_:)),
        keyEquivalent: ""
    )
    connectToNetworkShareItem.target = target
    connectToNetworkShareItem.image = NSImage(systemSymbolName: "network", accessibilityDescription: nil)
    fileMenu.addItem(connectToNetworkShareItem)

    fileMenu.addItem(NSMenuItem.separator())

    let duplicateItem = NSMenuItem(title: "Duplicate", action: #selector(FileListViewController.duplicate(_:)), keyEquivalent: "d")
    duplicateItem.image = NSImage(systemSymbolName: "plus.square.on.square", accessibilityDescription: nil)
    fileMenu.addItem(duplicateItem)

    let archiveItem = NSMenuItem(title: "Archive...", action: #selector(FileListViewController.archive(_:)), keyEquivalent: "A")
    archiveItem.keyEquivalentModifierMask = [.command, .shift]
    archiveItem.image = NSImage(systemSymbolName: "archivebox", accessibilityDescription: nil)
    fileMenu.addItem(archiveItem)

    let extractItem = NSMenuItem(title: "Extract Here", action: #selector(FileListViewController.extractArchive(_:)), keyEquivalent: "E")
    extractItem.keyEquivalentModifierMask = [.command, .shift]
    extractItem.image = NSImage(systemSymbolName: "arrow.up.bin", accessibilityDescription: nil)
    fileMenu.addItem(extractItem)

    fileMenu.addItem(NSMenuItem.separator())

    let getInfoItem = NSMenuItem(title: "Get Info", action: #selector(FileListViewController.getInfo(_:)), keyEquivalent: "i")
    getInfoItem.image = NSImage(systemSymbolName: "info.circle", accessibilityDescription: nil)
    fileMenu.addItem(getInfoItem)

    let revealInFinderItem = NSMenuItem(title: "Reveal in Finder", action: #selector(FileListViewController.showInFinder(_:)), keyEquivalent: "")
    revealInFinderItem.image = NSImage(systemSymbolName: "folder", accessibilityDescription: nil)
    fileMenu.addItem(revealInFinderItem)

    let showPackageContentsItem = NSMenuItem(title: "Show Package Contents", action: #selector(FileListViewController.showPackageContents), keyEquivalent: "")
    showPackageContentsItem.image = NSImage(systemSymbolName: "shippingbox", accessibilityDescription: nil)
    fileMenu.addItem(showPackageContentsItem)

    let mainShareMenu = NSMenu(title: "Share")
    let mainShareDelegate = MainMenuShareDelegate()
    mainShareMenu.delegate = mainShareDelegate
    let mainShareItem = NSMenuItem(title: "Share", action: nil, keyEquivalent: "")
    mainShareItem.submenu = mainShareMenu
    mainShareItem.image = NSImage(systemSymbolName: "square.and.arrow.up", accessibilityDescription: nil)
    // Store delegate to prevent deallocation
    mainShareItem.representedObject = mainShareDelegate
    fileMenu.addItem(mainShareItem)
    fileMenu.addItem(NSMenuItem.separator())

    let deleteItem = NSMenuItem(title: "Move to Trash", action: #selector(FileListViewController.delete(_:)), keyEquivalent: String(Character(UnicodeScalar(NSDeleteCharacter)!)))
    deleteItem.keyEquivalentModifierMask = .command
    deleteItem.image = NSImage(systemSymbolName: "trash", accessibilityDescription: nil)
    fileMenu.addItem(deleteItem)

    let deleteImmediatelyItem = NSMenuItem(title: "Delete Immediately", action: #selector(FileListViewController.deleteImmediately(_:)), keyEquivalent: String(Character(UnicodeScalar(NSDeleteCharacter)!)))
    deleteImmediatelyItem.keyEquivalentModifierMask = [.command, .option]
    deleteImmediatelyItem.image = NSImage(systemSymbolName: "xmark.bin.fill", accessibilityDescription: nil)
    fileMenu.addItem(deleteImmediatelyItem)
    fileMenu.addItem(NSMenuItem.separator())

    // Close Tab is now Cmd-W, Close Window is Cmd-Shift-W
    let closeTabItem = NSMenuItem(title: "Close Tab", action: #selector(AppDelegate.closeTab(_:)), keyEquivalent: "w")
    closeTabItem.target = target
    closeTabItem.image = NSImage(systemSymbolName: "xmark", accessibilityDescription: nil)
    fileMenu.addItem(closeTabItem)

    let closeWindowItem = NSMenuItem(title: "Close Window", action: #selector(NSWindow.performClose(_:)), keyEquivalent: "W")
    closeWindowItem.keyEquivalentModifierMask = [.command, .shift]
    closeWindowItem.image = NSImage(systemSymbolName: "xmark.rectangle", accessibilityDescription: nil)
    fileMenu.addItem(closeWindowItem)

    // Edit menu
    let editMenu = NSMenu(title: "Edit")
    let editMenuItem = NSMenuItem(title: "Edit", action: nil, keyEquivalent: "")
    editMenuItem.submenu = editMenu
    mainMenu.addItem(editMenuItem)

    let undoItem = NSMenuItem(title: "Undo", action: Selector(("undo:")), keyEquivalent: "z")
    undoItem.image = NSImage(systemSymbolName: "arrow.uturn.backward", accessibilityDescription: nil)
    editMenu.addItem(undoItem)

    let redoItem = NSMenuItem(title: "Redo", action: Selector(("redo:")), keyEquivalent: "Z")
    redoItem.image = NSImage(systemSymbolName: "arrow.uturn.forward", accessibilityDescription: nil)
    editMenu.addItem(redoItem)
    editMenu.addItem(NSMenuItem.separator())

    let cutItem = NSMenuItem(title: "Cut", action: #selector(FileListViewController.cut(_:)), keyEquivalent: "x")
    cutItem.image = NSImage(systemSymbolName: "scissors", accessibilityDescription: nil)

    let copyItem = NSMenuItem(title: "Copy", action: #selector(FileListViewController.copy(_:)), keyEquivalent: "c")
    copyItem.image = NSImage(systemSymbolName: "doc.on.doc", accessibilityDescription: nil)

    let pasteItem = NSMenuItem(title: "Paste", action: #selector(FileListViewController.paste(_:)), keyEquivalent: "v")
    pasteItem.image = NSImage(systemSymbolName: "doc.on.clipboard", accessibilityDescription: nil)

    editMenu.addItem(cutItem)
    editMenu.addItem(copyItem)
    editMenu.addItem(pasteItem)
    editMenu.addItem(NSMenuItem.separator())

    let filterItem = createDynamicMenuItem(
        title: "Filter",
        action: #selector(AppDelegate.filter(_:)),
        shortcutAction: .filter,
        target: target
    )
    filterItem.image = NSImage(systemSymbolName: "line.3.horizontal.decrease.circle", accessibilityDescription: nil)
    editMenu.addItem(filterItem)
    let nextMatch = editMenu.addItem(withTitle: "Find Next", action: #selector(AppDelegate.findNext(_:)), keyEquivalent: "g")
    nextMatch.target = target
    let previousMatch = editMenu.addItem(withTitle: "Find Previous", action: #selector(AppDelegate.findPrevious(_:)), keyEquivalent: "G")
    previousMatch.keyEquivalentModifierMask = [.command, .shift]
    previousMatch.target = target
    editMenu.addItem(NSMenuItem.separator())

    let copyPathItem = NSMenuItem(title: "Copy Path", action: #selector(FileListViewController.copyPath(_:)), keyEquivalent: "c")
    copyPathItem.keyEquivalentModifierMask = [.command, .option]
    copyPathItem.image = NSImage(systemSymbolName: "link", accessibilityDescription: nil)
    editMenu.addItem(copyPathItem)
    editMenu.addItem(NSMenuItem.separator())

    let selectAllItem = NSMenuItem(title: "Select All", action: #selector(NSText.selectAll(_:)), keyEquivalent: "a")
    selectAllItem.image = NSImage(systemSymbolName: "checklist", accessibilityDescription: nil)
    editMenu.addItem(selectAllItem)

    // View menu - Tab controls
    let viewMenu = NSMenu(title: "View")
    let viewMenuItem = NSMenuItem(title: "View", action: nil, keyEquivalent: "")
    viewMenuItem.submenu = viewMenu
    mainMenu.addItem(viewMenuItem)

    let newTabItem = NSMenuItem(title: "New Tab", action: #selector(AppDelegate.newTab(_:)), keyEquivalent: "t")
    newTabItem.target = target
    newTabItem.image = NSImage(systemSymbolName: "plus.square", accessibilityDescription: nil)
    viewMenu.addItem(newTabItem)

    viewMenu.addItem(NSMenuItem.separator())

    // Dynamic tab selection items - populated by delegate
    let tabSectionStart = NSMenuItem.separator()
    tabSectionStart.tag = 1000  // Marker for tab section start
    viewMenu.addItem(tabSectionStart)

    // Set up delegate to dynamically populate tab items
    viewMenuDelegate = ViewMenuDelegate(target: target, tabSectionStartTag: 1000)
    viewMenu.delegate = viewMenuDelegate

    viewMenu.addItem(NSMenuItem.separator())

    let toggleHiddenItem = createDynamicMenuItem(
        title: "Show or Hide Hidden Files",
        action: #selector(AppDelegate.toggleHiddenFiles(_:)),
        shortcutAction: .toggleHiddenFiles,
        target: target
    )
    toggleHiddenItem.image = NSImage(systemSymbolName: "eye.slash", accessibilityDescription: nil)
    viewMenu.addItem(toggleHiddenItem)

    let showStatusBarItem = NSMenuItem(title: "Show Status Bar", action: #selector(AppDelegate.toggleStatusBar(_:)), keyEquivalent: "")
    showStatusBarItem.target = target
    showStatusBarItem.image = NSImage(systemSymbolName: "menubar.rectangle", accessibilityDescription: nil)
    viewMenu.addItem(showStatusBarItem)

    let wrapPreviewItem = NSMenuItem(
        title: "Wrap Lines in Preview",
        action: #selector(AppDelegate.togglePreviewWrapLines(_:)),
        keyEquivalent: "w"
    )
    wrapPreviewItem.keyEquivalentModifierMask = [.option]
    wrapPreviewItem.target = target
    wrapPreviewItem.image = NSImage(systemSymbolName: "text.alignleft", accessibilityDescription: nil)
    viewMenu.addItem(wrapPreviewItem)

    let systemPreviewItem = NSMenuItem(
        title: "Open in System Preview",
        action: #selector(AppDelegate.openInSystemPreview(_:)),
        keyEquivalent: "p"
    )
    systemPreviewItem.keyEquivalentModifierMask = [.option]
    systemPreviewItem.target = target
    systemPreviewItem.image = NSImage(systemSymbolName: "rectangle.on.rectangle", accessibilityDescription: nil)
    viewMenu.addItem(systemPreviewItem)

    viewMenu.addItem(NSMenuItem.separator())

    let toggleSidebarItem = createDynamicMenuItem(
        title: "Show or Hide Sidebar",
        action: #selector(AppDelegate.toggleSidebar(_:)),
        shortcutAction: .toggleSidebar,
        target: target
    )
    toggleSidebarItem.image = NSImage(systemSymbolName: "sidebar.left", accessibilityDescription: nil)
    viewMenu.addItem(toggleSidebarItem)

    let equalizePanesItem = NSMenuItem(
        title: "Equalize Panes",
        action: #selector(AppDelegate.equalizePanes(_:)),
        keyEquivalent: "="
    )
    equalizePanesItem.keyEquivalentModifierMask = [.control, .command]
    equalizePanesItem.target = target
    equalizePanesItem.image = NSImage(systemSymbolName: "rectangle.split.2x1", accessibilityDescription: nil)
    viewMenu.addItem(equalizePanesItem)

    // Go menu
    let goMenu = NSMenu(title: "Go")
    let goMenuItem = NSMenuItem(title: "Go", action: nil, keyEquivalent: "")
    goMenuItem.submenu = goMenu
    mainMenu.addItem(goMenuItem)

    let quickOpenItem = createDynamicMenuItem(
        title: "Quick Open",
        action: #selector(AppDelegate.quickOpen(_:)),
        shortcutAction: .quickOpen,
        target: target
    )
    quickOpenItem.image = NSImage(systemSymbolName: "magnifyingglass", accessibilityDescription: nil)
    goMenu.addItem(quickOpenItem)
    let findItem = createDynamicMenuItem(
        title: "Find in Files",
        action: #selector(AppDelegate.findInFiles(_:)),
        shortcutAction: .findInFiles,
        target: target
    )
    findItem.image = NSImage(systemSymbolName: "doc.text.magnifyingglass", accessibilityDescription: nil)
    goMenu.addItem(findItem)

    goMenu.addItem(NSMenuItem.separator())

    // Navigation items - Cmd+arrows for back/forward
    let backItem = NSMenuItem(title: "Back", action: #selector(FileListViewController.goBack(_:)), keyEquivalent: String(Character(UnicodeScalar(NSLeftArrowFunctionKey)!)))
    backItem.keyEquivalentModifierMask = .command
    backItem.image = NSImage(systemSymbolName: "chevron.left", accessibilityDescription: nil)
    goMenu.addItem(backItem)

    let forwardItem = NSMenuItem(title: "Forward", action: #selector(FileListViewController.goForward(_:)), keyEquivalent: String(Character(UnicodeScalar(NSRightArrowFunctionKey)!)))
    forwardItem.keyEquivalentModifierMask = .command
    forwardItem.image = NSImage(systemSymbolName: "chevron.right", accessibilityDescription: nil)
    goMenu.addItem(forwardItem)

    let enclosingItem = NSMenuItem(title: "Enclosing Folder", action: #selector(FileListViewController.goUp(_:)), keyEquivalent: String(Character(UnicodeScalar(NSUpArrowFunctionKey)!)))
    enclosingItem.keyEquivalentModifierMask = .command
    enclosingItem.image = NSImage(systemSymbolName: "chevron.up", accessibilityDescription: nil)
    goMenu.addItem(enclosingItem)

    goMenu.addItem(NSMenuItem.separator())

    let refreshItem = createDynamicMenuItem(
        title: "Refresh",
        action: #selector(AppDelegate.refresh(_:)),
        shortcutAction: .refresh,
        target: target
    )
    refreshItem.image = NSImage(systemSymbolName: "arrow.clockwise", accessibilityDescription: nil)
    goMenu.addItem(refreshItem)

    goMenu.addItem(NSMenuItem.separator())

    // Tab navigation - Ctrl+Tab / Ctrl+Shift+Tab (Tab without modifier switches pane)
    let nextTabItem = NSMenuItem(title: "Next Tab", action: #selector(AppDelegate.selectNextTab(_:)), keyEquivalent: "\t")
    nextTabItem.keyEquivalentModifierMask = .control
    nextTabItem.target = target
    nextTabItem.image = NSImage(systemSymbolName: "arrow.right.square", accessibilityDescription: nil)
    goMenu.addItem(nextTabItem)

    let prevTabItem = NSMenuItem(title: "Previous Tab", action: #selector(AppDelegate.selectPreviousTab(_:)), keyEquivalent: "\t")
    prevTabItem.keyEquivalentModifierMask = [.control, .shift]
    prevTabItem.target = target
    prevTabItem.image = NSImage(systemSymbolName: "arrow.left.square", accessibilityDescription: nil)
    goMenu.addItem(prevTabItem)

    goMenu.addItem(NSMenuItem.separator())

    // Window menu
    let windowMenu = NSMenu(title: "Window")
    let windowMenuItem = NSMenuItem(title: "Window", action: nil, keyEquivalent: "")
    windowMenuItem.submenu = windowMenu
    mainMenu.addItem(windowMenuItem)

    let minimizeItem = NSMenuItem(title: "Minimize", action: #selector(NSWindow.performMiniaturize(_:)), keyEquivalent: "m")
    minimizeItem.image = NSImage(systemSymbolName: "minus.rectangle", accessibilityDescription: nil)
    windowMenu.addItem(minimizeItem)

    let zoomItem = NSMenuItem(title: "Zoom", action: #selector(NSWindow.performZoom(_:)), keyEquivalent: "")
    zoomItem.image = NSImage(systemSymbolName: "arrow.up.left.and.arrow.down.right", accessibilityDescription: nil)
    windowMenu.addItem(zoomItem)

    windowMenu.addItem(.separator())
    let operationsItem = NSMenuItem(title: "Server Activity...", action: #selector(AppDelegate.showRemoteOperations(_:)), keyEquivalent: "")
    operationsItem.target = target
    windowMenu.addItem(operationsItem)

    application.windowsMenu = windowMenu

    // Remove "Enter Full Screen" that macOS adds automatically
    windowMenuDelegate = WindowMenuDelegate()
    windowMenu.delegate = windowMenuDelegate

    // Help menu
    let helpMenu = NSMenu(title: "Help")
    let helpMenuItem = NSMenuItem(title: "Help", action: nil, keyEquivalent: "")
    helpMenuItem.submenu = helpMenu
    mainMenu.addItem(helpMenuItem)

    helpMenu.addItem(makeUserGuideMenuItem(target: target))
    helpMenu.addItem(makeRemoteTrashHelpMenuItem(target: target))

    application.helpMenu = helpMenu

    application.mainMenu = mainMenu

    // Observe shortcut changes to update menu key equivalents
    NotificationCenter.default.addObserver(
        forName: ShortcutManager.shortcutsDidChange,
        object: nil,
        queue: .main
    ) { _ in
        Task { @MainActor in
            updateDynamicMenuItems()
        }
    }
}

// MARK: - Dynamic Menu Items

@MainActor
func makeUserGuideMenuItem(target: AppDelegate) -> NSMenuItem {
    let item = NSMenuItem(title: "Detours User Guide", action: #selector(AppDelegate.showUserGuide(_:)), keyEquivalent: "")
    item.target = target
    return item
}

@MainActor
func makeRemoteTrashHelpMenuItem(target: AppDelegate) -> NSMenuItem {
    let item = NSMenuItem(title: "About Server Trash", action: #selector(AppDelegate.showRemoteTrashInfo(_:)), keyEquivalent: "")
    item.target = target
    item.image = NSImage(systemSymbolName: "trash", accessibilityDescription: nil)
    return item
}

@MainActor
private func createDynamicMenuItem(
    title: String,
    action: Selector,
    shortcutAction: ShortcutAction,
    target: AnyObject? = nil
) -> NSMenuItem {
    let item = NSMenuItem(title: title, action: action, keyEquivalent: "")
    item.target = target
    applyShortcut(to: item, for: shortcutAction)
    dynamicMenuItems[shortcutAction] = item
    return item
}

@MainActor
private func applyShortcut(to item: NSMenuItem, for shortcutAction: ShortcutAction) {
    if let keyEquivalent = ShortcutManager.shared.keyEquivalent(for: shortcutAction) {
        item.keyEquivalent = keyEquivalent
        item.keyEquivalentModifierMask = ShortcutManager.shared.keyEquivalentModifierMask(for: shortcutAction)
    } else {
        item.keyEquivalent = ""
        item.keyEquivalentModifierMask = []
    }
}

@MainActor
private func updateDynamicMenuItems() {
    for (action, item) in dynamicMenuItems {
        applyShortcut(to: item, for: action)
    }
}

// MARK: - View Menu Delegate

/// Delegate that dynamically populates tab selection items in the View menu
@MainActor
final class ViewMenuDelegate: NSObject, NSMenuDelegate {
    private weak var target: AppDelegate?
    private let tabSectionStartTag: Int

    init(target: AppDelegate, tabSectionStartTag: Int) {
        self.target = target
        self.tabSectionStartTag = tabSectionStartTag
        super.init()
    }

    func menuNeedsUpdate(_ menu: NSMenu) {
        updateTabItems(in: menu)
        removeFullScreenItem(from: menu)
    }

    private func removeFullScreenItem(from menu: NSMenu) {
        for item in menu.items where item.action == #selector(NSWindow.toggleFullScreen(_:)) {
            menu.removeItem(item)
        }
    }

    private func updateTabItems(in menu: NSMenu) {
        // Find the tab section start marker
        guard let startIndex = menu.items.firstIndex(where: { $0.tag == tabSectionStartTag }) else {
            return
        }

        // Remove existing dynamic tab items (tags 1-9)
        let itemsToRemove = menu.items.filter { $0.tag >= 1 && $0.tag <= 9 }
        for item in itemsToRemove {
            menu.removeItem(item)
        }

        // Get current tabs from the active pane
        guard let appDelegate = NSApp.delegate as? AppDelegate,
              let splitVC = appDelegate.mainWindowController?.splitViewController else {
            return
        }

        let activePane = splitVC.activePane
        let tabs = activePane.tabs

        // Insert tab items after the marker, limited to 9
        let insertIndex = startIndex + 1
        for (index, tab) in tabs.prefix(9).enumerated() {
            let tabNumber = index + 1
            let title = tab.title
            let item = NSMenuItem(
                title: title,
                action: #selector(AppDelegate.selectTabByNumber(_:)),
                keyEquivalent: "\(tabNumber)"
            )
            item.tag = tabNumber
            item.target = target

            // Mark current tab
            if index == activePane.selectedTabIndex {
                item.state = .on
            }

            menu.insertItem(item, at: insertIndex + index)
        }
    }
}

// MARK: - Window Menu Delegate

/// Delegate that removes the "Enter Full Screen" item macOS automatically adds
@MainActor
final class WindowMenuDelegate: NSObject, NSMenuDelegate {
    func menuNeedsUpdate(_ menu: NSMenu) {
        // Remove any Full Screen items that macOS adds
        for item in menu.items where item.action == #selector(NSWindow.toggleFullScreen(_:)) {
            menu.removeItem(item)
        }
    }
}

// MARK: - Main Menu Share Delegate

/// Delegate that dynamically populates the Share submenu in the File menu
/// using the responder chain to find the active FileListViewController
@MainActor
final class MainMenuShareDelegate: NSObject, NSMenuDelegate {
    func menuNeedsUpdate(_ menu: NSMenu) {
        menu.removeAllItems()

        // Find the active FileListViewController via the responder chain
        guard let appDelegate = NSApp.delegate as? AppDelegate,
              let splitVC = appDelegate.mainWindowController?.splitViewController else {
            let noItems = NSMenuItem(title: "No files selected", action: nil, keyEquivalent: "")
            noItems.isEnabled = false
            menu.addItem(noItems)
            return
        }

        guard let activeFileList = splitVC.activePane.selectedTab?.fileListViewController else {
            let noItems = NSMenuItem(title: "No files selected", action: nil, keyEquivalent: "")
            noItems.isEnabled = false
            menu.addItem(noItems)
            return
        }
        let urls = activeFileList.selectedURLs
        guard !urls.isEmpty else {
            ShareMenuDelegate.addSelectionHint(to: menu, for: activeFileList)
            return
        }

        let services = SharingServiceHelper.services(for: urls)
        guard !services.isEmpty else {
            let noServices = NSMenuItem(title: "No sharing services available", action: nil, keyEquivalent: "")
            noServices.isEnabled = false
            menu.addItem(noServices)
            return
        }

        // Find AirDrop and put it first
        var airDropService: NSSharingService?
        var otherServices: [NSSharingService] = []
        for service in services {
            if service == NSSharingService(named: .sendViaAirDrop) {
                airDropService = service
            } else {
                otherServices.append(service)
            }
        }

        if let airDrop = airDropService {
            let item = makeMenuItem(for: airDrop)
            menu.addItem(item)
            if !otherServices.isEmpty {
                menu.addItem(NSMenuItem.separator())
            }
        }

        for service in otherServices {
            let item = makeMenuItem(for: service)
            menu.addItem(item)
        }
    }

    private func makeMenuItem(for service: NSSharingService) -> NSMenuItem {
        let item = NSMenuItem(title: service.title, action: #selector(FileListViewController.shareViaService(_:)), keyEquivalent: "")
        item.representedObject = service
        item.image = service.image
        item.image?.size = NSSize(width: 16, height: 16)
        return item
    }
}
