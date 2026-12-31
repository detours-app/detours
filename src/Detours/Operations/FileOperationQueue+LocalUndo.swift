import DetoursProcess
import Foundation

extension FileOperationQueue {
    nonisolated static func nameIsOccupied(from source: URL, to destination: URL) -> Bool {
        var existing = stat()
        guard lstat(destination.path, &existing) == 0 else { return false }
        var original = stat()
        guard source.deletingLastPathComponent() == destination.deletingLastPathComponent(),
              source.lastPathComponent.caseInsensitiveCompare(destination.lastPathComponent) == .orderedSame,
              lstat(source.path, &original) == 0 else { return true }
        return original.st_dev != existing.st_dev || original.st_ino != existing.st_ino
    }

    func registerCopyUndo(_ files: [URL], displaced: [LocalDisplacedItem], using manager: UndoManager) {
        guard !displaced.isEmpty else {
            registerTrash(files, using: manager)
            return
        }
        (manager as? OperationUndoManager)?.willRegisterChange()
        manager.registerUndo(withTarget: self) { [weak manager] queue in
            do {
                try queue.undoLocalReplacementSync(createdItems: files, displacedItems: displaced)
                queue.announceRestored(displaced.map(\.original))
            } catch {
                queue.presentUndoError(error, using: manager)
            }
        }
    }

    func trashForUndo(_ file: URL, change: String) throws -> URL {
        func unavailable(_ volume: String) -> FileProblem {
            FileProblem("Can’t undo this \(change) because “\(volume)” has no Trash. Delete “\(file.lastPathComponent)” yourself if you don’t need it.")
        }
        #if DEBUG
        if let volume = missingTrashVolumeForTesting { throw unavailable(volume) }
        #endif
        var trash: NSURL?
        do {
            try FileManager.default.trashItem(at: file, resultingItemURL: &trash)
        } catch {
            FileProblem.log(String(reflecting: error))
            let folder = file.deletingLastPathComponent()
            if let info = try? folder.resourceValues(forKeys: [.volumeNameKey, .volumeIsLocalKey, .volumeURLKey]),
               info.volumeIsLocal == false, let name = info.volumeName,
               PathProbe.existsWithoutFollowing(file.path) {
                let bin = try? FileManager.default.url(for: .trashDirectory, in: .userDomainMask, appropriateFor: folder, create: false)
                if bin == nil || (try? bin?.resourceValues(forKeys: [.volumeURLKey]).volume) != info.volume {
                    throw unavailable(name)
                }
            }
            throw error
        }
        guard let url = trash as URL? else { throw CocoaError(.fileWriteUnknown) }
        return url
    }

    func registerTrash(_ files: [URL], using manager: UndoManager, change: String = "copy") {
        (manager as? OperationUndoManager)?.willRegisterChange()
        manager.registerUndo(withTarget: self) { [weak manager] queue in
            guard let manager else { return }
            var receipts: [(original: URL, trash: URL)] = []
            do {
                for file in files {
                    try queue.refuseIfReserved(file)
                    let url = try queue.trashForUndo(file, change: change)
                    receipts.append((file, url))
                }
            } catch {
                queue.presentUndoError(error, using: manager)
            }
            if !receipts.isEmpty { queue.registerRestore(receipts, using: manager, change: change) }
        }
    }

    func registerRestore(_ receipts: [(original: URL, trash: URL)], using manager: UndoManager, change: String = "restore") {
        (manager as? OperationUndoManager)?.willRegisterChange()
        manager.registerUndo(withTarget: self) { [weak manager] queue in
            guard let manager else { return }
            do {
                let restored = try queue.restoreFromTrashSync(items: receipts)
                queue.registerTrash(restored, using: manager, change: change)
                queue.announceRestored(restored)
            } catch {
                queue.presentUndoError(error, using: manager)
            }
        }
    }

    func registerMoveUndo(_ moves: [(from: URL, to: URL)], displaced: [LocalDisplacedItem] = [], using manager: UndoManager) {
        (manager as? OperationUndoManager)?.willRegisterChange()
        manager.registerUndo(withTarget: self) { [weak manager] queue in
            guard let manager else { return }
            do {
                for move in moves {
                    try queue.refuseIfReserved(move.from)
                    if Self.nameIsOccupied(from: move.from, to: move.to) || queue.isReserved(move.to) {
                        throw FileOperationError.destinationExists(move.to)
                    }
                }
                for move in moves {
                    try FileManager.default.moveItem(at: move.from, to: move.to)
                }
                for item in displaced.reversed() {
                    try Self.restoreLocalDisplacementSync(item)
                }
                if displaced.isEmpty {
                    queue.registerMoveUndo(moves.map { ($0.to, $0.from) }, using: manager)
                }
                queue.announceRestored(moves.map(\.to))
            } catch {
                queue.presentUndoError(error, using: manager)
            }
        }
    }
}
