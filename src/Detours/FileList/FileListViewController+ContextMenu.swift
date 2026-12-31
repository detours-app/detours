import AppKit

extension FileListViewController: FileListContextMenuDelegate {
    @objc private func findInsideFolder(_ sender: NSMenuItem) {
        guard let item = sender.representedObject as? FileItem,
              let main = view.window?.windowController as? MainWindowController else { return }
        Task {
            do {
                var root = item.location
                if item.isSymbolicLink {
                    switch root {
                    case .local(let url): root = .local(url.resolvingSymlinksInPath())
                    case .remote:
                        guard let provider = currentRemoteProvider else { throw FileItemOpeningError.remoteProviderUnavailable }
                        root = try await provider.readSymlink(root)
                    }
                }
                main.splitViewController.findInFiles(phrase: "", folder: root, source: self)
            } catch { FileOperationQueue.shared.presentError(error) }
        }
    }

    func buildContextMenu(for selection: IndexSet, clickedRow: Int) -> NSMenu? {
        let menu = NSMenu()
        let items = dataSource.items(at: selection)
        let hasSelection = !items.isEmpty
        let singleItem = items.count == 1 ? items.first : nil
        let hasRemoteSelection = items.contains { item in
            if case .remote = item.location { return true }
            return false
        }

        // Open
        if hasSelection {
            let openItem = NSMenuItem(title: "Open", action: #selector(openFromContextMenu(_:)), keyEquivalent: "")
            openItem.target = self
            openItem.image = NSImage(systemSymbolName: "arrow.up.doc", accessibilityDescription: nil)
            menu.addItem(openItem)

            // Show Package Contents (only for single package selection)
            if let singleFile = singleItem, singleFile.isPackage, singleFile.isLocal {
                let showContentsItem = NSMenuItem(title: "Show Package Contents", action: #selector(showPackageContentsFromContextMenu(_:)), keyEquivalent: "")
                showContentsItem.target = self
                showContentsItem.image = NSImage(systemSymbolName: "shippingbox", accessibilityDescription: nil)
                menu.addItem(showContentsItem)
            }

            // Open With submenu
            if !isSharedTopLevelView, Self.canOpenWith(items) {
                let openWithMenu = buildOpenWithMenu(for: items)
                let openWithItem = NSMenuItem(title: "Open With", action: nil, keyEquivalent: "")
                openWithItem.submenu = openWithMenu
                openWithItem.image = NSImage(systemSymbolName: "arrow.up.forward.app", accessibilityDescription: nil)
                menu.addItem(openWithItem)
            }

            if let folder = singleItem, folder.isNavigableFolder, !isSharedTopLevelView {
                let find = NSMenuItem(title: "Find in Files", action: #selector(findInsideFolder(_:)), keyEquivalent: "")
                find.target = self
                find.representedObject = folder
                find.image = NSImage(systemSymbolName: "doc.text.magnifyingglass", accessibilityDescription: nil)
                menu.addItem(find)
            }

            // Reveal in Finder
            if !hasRemoteSelection {
                let showInFinderItem = NSMenuItem(title: "Reveal in Finder", action: #selector(showInFinder(_:)), keyEquivalent: "")
                showInFinderItem.target = self
                showInFinderItem.image = NSImage(systemSymbolName: "folder", accessibilityDescription: nil)
                menu.addItem(showInFinderItem)
            }

            // Share submenu
            if !hasRemoteSelection {
                let shareMenu = NSMenu(title: "Share")
                let shareDelegate = ShareMenuDelegate(fileListViewController: self)
                shareMenu.delegate = shareDelegate
                let shareItem = NSMenuItem(title: "Share", action: nil, keyEquivalent: "")
                shareItem.submenu = shareMenu
                shareItem.image = NSImage(systemSymbolName: "square.and.arrow.up", accessibilityDescription: nil)
                // Store delegate to prevent deallocation
                shareItem.representedObject = shareDelegate
                menu.addItem(shareItem)
            }
        }

        menu.addItem(NSMenuItem.separator())

        // Copy, Cut, Paste
        if hasSelection {
            let copyItem = NSMenuItem(title: "Copy", action: #selector(copy(_:)), keyEquivalent: "c")
            copyItem.keyEquivalentModifierMask = .command
            copyItem.target = self
            copyItem.image = NSImage(systemSymbolName: "doc.on.doc", accessibilityDescription: nil)
            menu.addItem(copyItem)

            let cutItem = NSMenuItem(title: "Cut", action: #selector(cut(_:)), keyEquivalent: "x")
            cutItem.keyEquivalentModifierMask = .command
            cutItem.target = self
            cutItem.image = NSImage(systemSymbolName: "scissors", accessibilityDescription: nil)
            menu.addItem(cutItem)
        }

        let pasteItem = NSMenuItem(title: "Paste", action: #selector(paste(_:)), keyEquivalent: "v")
        pasteItem.keyEquivalentModifierMask = .command
        pasteItem.target = self
        pasteItem.image = NSImage(systemSymbolName: "doc.on.clipboard", accessibilityDescription: nil)
        menu.addItem(pasteItem)

        if hasSelection && !hasRemoteSelection {
            let duplicateItem = NSMenuItem(title: "Duplicate", action: #selector(duplicate(_:)), keyEquivalent: "d")
            duplicateItem.keyEquivalentModifierMask = .command
            duplicateItem.target = self
            duplicateItem.image = NSImage(systemSymbolName: "plus.square.on.square", accessibilityDescription: nil)
            menu.addItem(duplicateItem)

            // Duplicate Structure (folders only)
            if let singleFile = singleItem, singleFile.isNavigableFolder {
                let duplicateStructureItem = NSMenuItem(title: "Duplicate Structure...", action: #selector(duplicateStructureFromContextMenu(_:)), keyEquivalent: "")
                duplicateStructureItem.target = self
                duplicateStructureItem.representedObject = singleFile
                duplicateStructureItem.image = NSImage(systemSymbolName: "folder.badge.plus", accessibilityDescription: nil)
                menu.addItem(duplicateStructureItem)
            }

        }

        if hasSelection && !isSharedTopLevelView {
            let archiveItem = NSMenuItem(title: "Archive...", action: #selector(archive(_:)), keyEquivalent: "A")
            archiveItem.keyEquivalentModifierMask = [.command, .shift]
            archiveItem.target = self
            archiveItem.image = NSImage(systemSymbolName: "archivebox", accessibilityDescription: nil)
            menu.addItem(archiveItem)

            if Self.isExtractableSelection(selectedItems.map(\.location)) {
                let extractItem = NSMenuItem(title: "Extract Here", action: #selector(extractArchive(_:)), keyEquivalent: "E")
                extractItem.keyEquivalentModifierMask = [.command, .shift]
                extractItem.target = self
                extractItem.image = NSImage(systemSymbolName: "arrow.up.bin", accessibilityDescription: nil)
                menu.addItem(extractItem)
            }
        }

        menu.addItem(NSMenuItem.separator())

        // Move to Trash, Delete Immediately, Rename
        if hasSelection {
            let trashItem = NSMenuItem(title: "Move to Trash", action: #selector(delete(_:)), keyEquivalent: "\u{08}")
            trashItem.keyEquivalentModifierMask = .command
            trashItem.target = self
            trashItem.image = NSImage(systemSymbolName: "trash", accessibilityDescription: nil)
            menu.addItem(trashItem)

            let deleteImmediatelyItem = NSMenuItem(title: "Delete Immediately", action: #selector(deleteImmediately(_:)), keyEquivalent: "\u{08}")
            deleteImmediatelyItem.keyEquivalentModifierMask = [.command, .option]
            deleteImmediatelyItem.target = self
            deleteImmediatelyItem.image = NSImage(systemSymbolName: "xmark.bin.fill", accessibilityDescription: nil)
            menu.addItem(deleteImmediatelyItem)

            if singleItem != nil {
                let renameItem = NSMenuItem(title: "Rename", action: #selector(renameFromContextMenu(_:)), keyEquivalent: "\r")
                renameItem.keyEquivalentModifierMask = .shift
                renameItem.target = self
                renameItem.image = NSImage(systemSymbolName: "pencil", accessibilityDescription: nil)
                menu.addItem(renameItem)
            }
        }

        menu.addItem(NSMenuItem.separator())

        // Get Info, Copy Path
        if hasSelection {
            let infoItem = NSMenuItem(title: "Get Info", action: #selector(getInfo(_:)), keyEquivalent: "i")
            infoItem.keyEquivalentModifierMask = .command
            infoItem.target = self
            infoItem.image = NSImage(systemSymbolName: "info.circle", accessibilityDescription: nil)
            menu.addItem(infoItem)

            let copyPathItem = NSMenuItem(title: "Copy Path", action: #selector(copyPath(_:)), keyEquivalent: "c")
            copyPathItem.keyEquivalentModifierMask = [.command, .option]
            copyPathItem.target = self
            copyPathItem.image = NSImage(systemSymbolName: "link", accessibilityDescription: nil)
            menu.addItem(copyPathItem)
        }

        menu.addItem(NSMenuItem.separator())

        // New Folder
        let newFolderItem = NSMenuItem(title: "New Folder", action: #selector(newFolder(_:)), keyEquivalent: "n")
        newFolderItem.keyEquivalentModifierMask = [.command, .shift]
        newFolderItem.target = self
        newFolderItem.image = NSImage(systemSymbolName: "folder.badge.plus", accessibilityDescription: nil)
        menu.addItem(newFolderItem)

        // New File submenu
        let newFileMenu = NSMenu()

        let textFileItem = NSMenuItem(title: "Text File", action: #selector(newTextFile(_:)), keyEquivalent: "n")
        textFileItem.keyEquivalentModifierMask = [.command, .option]
        textFileItem.target = self
        textFileItem.image = NSImage(systemSymbolName: "doc.text", accessibilityDescription: nil)
        newFileMenu.addItem(textFileItem)

        let markdownFileItem = NSMenuItem(title: "Markdown File", action: #selector(newMarkdownFile(_:)), keyEquivalent: "")
        markdownFileItem.target = self
        markdownFileItem.image = NSImage(systemSymbolName: "doc.richtext", accessibilityDescription: nil)
        newFileMenu.addItem(markdownFileItem)

        newFileMenu.addItem(NSMenuItem.separator())

        let emptyFileItem = NSMenuItem(title: "Empty File...", action: #selector(newEmptyFile(_:)), keyEquivalent: "")
        emptyFileItem.target = self
        emptyFileItem.image = NSImage(systemSymbolName: "doc", accessibilityDescription: nil)
        newFileMenu.addItem(emptyFileItem)

        let newFileMenuItem = NSMenuItem(title: "New File", action: nil, keyEquivalent: "")
        newFileMenuItem.submenu = newFileMenu
        newFileMenuItem.image = NSImage(systemSymbolName: "doc.badge.plus", accessibilityDescription: nil)
        menu.addItem(newFileMenuItem)

        if !hasRemoteSelection {
            menu.addItem(NSMenuItem.separator())

            // Services submenu
            let servicesMenu = NSMenu(title: "Services")
            NSApp.servicesMenu = servicesMenu
            let servicesItem = NSMenuItem(title: "Services", action: nil, keyEquivalent: "")
            servicesItem.submenu = servicesMenu
            servicesItem.image = NSImage(systemSymbolName: "gearshape", accessibilityDescription: nil)
            menu.addItem(servicesItem)
        }

        return menu
    }

    // MARK: - Context Menu Actions

    @objc func openFromContextMenu(_ sender: Any?) {
        openSelectedItems()
    }

    @objc func showPackageContentsFromContextMenu(_ sender: Any?) {
        showPackageContents()
    }

    @objc func renameFromContextMenu(_ sender: Any?) {
        guard tableView.selectedRowIndexes.count == 1 else { return }
        let row = tableView.selectedRow
        guard row >= 0, let item = dataSource.item(at: row) else { return }
        renameController.beginRename(for: item, in: tableView, at: row)
    }

    @objc func duplicateStructureFromContextMenu(_ sender: Any?) {
        if let item = (sender as? NSMenuItem)?.representedObject as? FileItem,
           item.isLocal,
           item.isNavigableFolder {
            showDuplicateStructureDialog(for: item.url)
            return
        }

        guard tableView.selectedRowIndexes.count == 1 else { return }
        let row = tableView.selectedRow
        guard row >= 0, let item = dataSource.item(at: row), item.isLocal, item.isNavigableFolder else { return }
        showDuplicateStructureDialog(for: item.url)
    }

}
