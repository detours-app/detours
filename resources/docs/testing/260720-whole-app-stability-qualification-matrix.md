# Whole-App Stability Qualification Matrix

## Contract

This matrix is the tracked capability contract for the one-time whole-app qualification campaign. The current implementation, `resources/docs/USER_GUIDE.md`, and the newest completed feature spec govern each row in that order when older descriptions conflict.

Each row has these fields:

- **ID:** stable campaign identifier.
- **Surface:** where a person or the app initiates the behavior.
- **Expected behavior:** observable contract.
- **Locations:** `L` local, `A` disposable APFS image, `I` iCloud Drive, `S` configured SMB endpoint, `D` configured Linux endpoint, `M` configured Intel Mac endpoint, `W` configured Windows endpoint, or `-` when storage-independent. Each run records the resolved logical endpoints in its evidence.
- **Contexts:** `P` in-process Swift test, `U` installed-app UI test, `R` relaunch/session, `X` external-change/failure injection.
- **Automated check:** existing check or the qualification workflow that owns the row. Names beginning `Q.` are implemented by this campaign.
- **Coverage layer:** `L0` static/architecture, `L1` deterministic behavior, `L2` real-provider contract, and `L3` one representative installed-app boundary. Reliability repetition is separately authorized and is not a blocking result.
- **Result:** generated from final run evidence. All 102 rows currently pass;
  no retry, warning, manual assertion, or applicable skip can change a failure
  into a pass.
- **Defect/fix:** populated by result generation for every failure found during the campaign.

The result column retains the original campaign evidence at the commit named in Final Run Records. Current behavior and check names are reconciled here; later focused verification is recorded in `Tests/TEST_LOG.md`, including the 22 October 2026 copy-destination checks. This documentation pass does not claim a new whole-app qualification.

## Capability Matrix

| ID | Surface | Expected behavior | Locations | Contexts | Automated check | Coverage layers | Result | Defect/fix |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| APP-001 | Launch | A usable two-pane window opens with one active pane and one active tab per pane. | L | U,R | `SmokeTests`; `Q.activation` | L1,L3 | Passed | - |
| APP-002 | Detours > About Detours | The About window reports the app identity and version and dismisses normally. | - | U | `Q.menuAndWindowCommands` | L1,L3 | Passed | - |
| APP-003 | Detours > Preferences / Command-, | One preferences window opens with General, Appearance, Shortcuts, and Git sections. | - | U | `PreferencesTests`; `Q.menuAndWindowCommands` | L1,L3 | Passed | - |
| APP-004 | Detours > Quit / Command-Q | Quit closes Detours after asynchronous remote and tracked Finder-window cleanup, bounded by a shared deadline, and honors session policy on relaunch. | L | U,R | `ApplicationTerminationTests`; `RemoteConnectionTeardownTests`; `PaneStateRestoreTests`; `Q.sessionAppearance` | L1,L3 | Passed | - |
| APP-005 | App activation | Returning from another app preserves the intended pane, tab, first responder, and selection. | L,A,I,S,D,M,W | P,U,R | `Q.activation` | L1,L3 | Passed | - |
| FILE-001 | File > New Folder; shortcut menu; F7; Command-Shift-N | A uniquely named folder is created in the intended directory, selected, and ready to rename; cancel creates nothing. | L,A,I,S,D,M,W | P,U | `NewFolderUITests`; `Q.fileMutations` | L1,L3 | Passed | - |
| FILE-002 | File > New File > Text File; shortcut menu; Command-Option-N | A new text file is created and selected in the intended directory. | L,A,I,S,D,M,W | P,U | `Q.fileMutations` | L1,L3 | Passed | - |
| FILE-003 | File > New File > Markdown File; shortcut menu | A new Markdown file is created and selected in the intended directory. | L,A,I,S,D,M,W | P,U | `Q.fileMutations` | L1,L3 | Passed | - |
| FILE-004 | File > New File > Empty File; shortcut menu | A file with the supplied valid name is created; invalid input or cancel changes nothing. | L,A,I,S,D,M,W | P,U | `Q.fileMutations` | L1,L3 | Passed | - |
| FILE-005 | File > Add Remote Host / Command-K | The host form validates and saves Linux, macOS, or Windows SSH targets without exposing credentials. | D,M,W | P,U | `RemoteHostTests`; `RemoteHostKindRoutingTests`; `Q.connections` | L1,L3 | Passed | - |
| FILE-006 | File > Connect to Network Share | The share form mounts an authenticated SMB location or presents a recoverable error. | S | P,U,X | `NetworkTests`; `NetworkUITests`; `Q.connections` | L1,L2,L3 | Passed | - |
| FILE-007 | File/shortcut menu > Duplicate / Command-D | Files and folders duplicate beside the source using deterministic keep-both naming and select the result. | L,A,I,S | P,U | `FileOperationQueueTests`; `PasteSelectionUITests`; `Q.fileMutations` | L1,L3 | Passed | - |
| FILE-008 | Shortcut menu > Duplicate Structure | The chosen empty folder hierarchy is reproduced at the destination; cancel leaves no output. | L,A,I,S | P,U | `DuplicateStructureTests`; `DuplicateStructureUITests` | L1,L3 | Passed | - |
| FILE-009 | File/shortcut menu > Archive | ZIP, 7Z and compressed TAR creation preserves names and bytes, supports passwords where available, resolves conflicts, and cancels without partial output. Windows password-protected ZIP and 7Z remain unsupported. | L,A,I,S,D,M,W | P,U,X | `ArchiveOperationTests`; `ArchivePasswordValidationTests`; `ArchivePasswordUITests`; `Q.archives` | L1,L2,L3 | Passed | - |
| FILE-010 | File/shortcut menu > Extract Here | Supported archives extract safely with password retry, conflict choices, cancellation, and no traversal outside the destination. | L,A,I,S,D,M,W | P,U,X | `ArchiveOperationTests`; `ServerArchiveOperationsTests`; `WindowsArchiveScriptTests`; `Q.archives` | L1,L2,L3 | Passed | - |
| FILE-011 | File/shortcut menu > Get Info / Command-I | Local and remote selections show truthful name, kind, path, size, modification, hidden/readable, and link information. | L,A,I,S,D,M,W | P,U | `RemoteUISurfaceTests`; `Q.openAndInspect` | L1,L3 | Passed | - |
| FILE-012 | File/shortcut menu > Reveal in Finder | Each selected local item is revealed; the action is unavailable for remote items. | L,A,I,S | P,U | `SystemIntegrationTests`; `Q.openAndInspect` | L1,L3 | Passed | - |
| FILE-013 | File/shortcut menu > Show Package Contents | A local package is treated as a navigable folder without changing normal file behavior. | L,A,I,S | P,U | `FileItemOpeningTests`; `Q.openAndInspect` | L1,L3 | Passed | - |
| FILE-014 | File/shortcut menu > Share | Applicable system sharing services receive every selected local URL; remote selections do not expose the action. | L,A,I,S | P,U | `SystemIntegrationTests`; `Q.openAndInspect` | L1,L3 | Passed | - |
| FILE-015 | File/shortcut menu > Move to Trash / F8 / Command-Delete | Applicable items move to Trash and can be undone; remote behavior explains provider semantics. | L,A,I,S,D,M,W | P,U,X | `TrashOperationsTests`; `RemoteTrashUndoTests`; `UndoUITests`; `Q.fileMutations` | L1,L2,L3 | Passed | - |
| FILE-016 | File/shortcut menu > Delete Immediately / Command-Option-Delete | Confirmation gates permanent deletion; cancel is inert and success is not undoable. | L,A,I,S,D,M,W | P,U,X | `PermanentDeleteWarningTests`; `Q.fileMutations` | L1,L2,L3 | Passed | - |
| FILE-017 | Shortcut menu > Rename / F2 / Shift-Return | Exactly one aligned inline editor appears; commit updates and selects the item while cancel preserves it. | L,A,I,S,D,M,W | P,U | `RemoteInlineRenameRefreshTests`; `RefreshAuthorityRemoteRenameUITests`; `RenameVisualUITests`; `Q.fileMutations` | L1,L3 | Passed | - |
| FILE-018 | File > Close Tab / Command-W | The active tab closes, a deterministic neighbor activates, and the last tab leaves a usable pane. | L,A,I,S,D,M,W | P,U,R | `PaneTabTests`; `Q.sessionAppearance` | L1,L3 | Passed | - |
| FILE-019 | File > Close Window / Command-Shift-W | The window closes without corrupting persisted pane, tab, or divider state and can be reopened. | L | U,R | `WindowPaneGeometryUITests`; `Q.sessionAppearance` | L1,L3 | Passed | - |
| EDIT-001 | Edit > Undo / Command-Z | The active tab undoes supported mutations in order and exposes an accurate menu label. | L,A,I,S,D,M,W | P,U | `FileOperationQueueTests+Undo`; `UndoUITests`; `Q.fileMutations` | L1,L3 | Passed | - |
| EDIT-002 | Edit > Redo / Command-Shift-Z | A just-undone supported mutation is replayed once with correct filesystem and pane state. | L,A,I,S,D,M,W | P,U | `FileOperationQueueTests+Undo`; `UndoUITests`; `Q.fileMutations` | L1,L3 | Passed | - |
| EDIT-003 | Edit/shortcut menu > Cut / Command-X | Selected items enter a move transaction; paste moves them once and keeps source/destination panes coherent. | L,A,I,S,D,M,W | P,U | `ClipboardManagerTests`; `FileListResponderTests`; `AcceptedRemoteQueueTests`; `Q.crossPaneTransfer` | L1,L3 | Passed | - |
| EDIT-004 | Edit/shortcut menu > Copy / Command-C | Selected items enter a copy transaction without modifying the source. | L,A,I,S,D,M,W | P,U | `ClipboardManagerTests`; `Q.crossPaneTransfer` | L1,L3 | Passed | - |
| EDIT-005 | Edit/shortcut menu > Paste / Command-V | One selected file targets its parent regardless of selection origin; one deliberately selected folder targets itself; other selections target the displayed directory. Paste resolves conflicts and selects results. | L,A,I,S,D,M,W | P,U,X | `CopyMoveMatrixTests`; `FileListResponderTests`; `AcceptedLocalTransferTests`; `PasteSelectionUITests`; `Q.crossPaneTransfer` | L1,L2,L3 | Passed | - |
| EDIT-006 | Edit > Filter / Command-F / slash | The filter appears in-place, filters current and expanded rows, transfers focus correctly, and Escape clears then closes. | L,A,I,S,D,M,W | P,U | `FilterTests`; `FilterUITests`; `Q.refreshAndView` | L1,L3 | Passed | - |
| EDIT-007 | Edit/shortcut menu > Copy Path / Command-Option-C | Single-quoted paths for all selections are copied one per line. | L,A,I,S,D,M,W | P,U | `FileListResponderTests`; `Q.menuAndKeyboard` | L1,L3 | Passed | - |
| EDIT-008 | Edit > Select All / Command-A; Shift-Up/Down | Selection commands affect the visible list predictably without changing location or expansion. | L,A,I,S,D,M,W | P,U | `FileListResponderTests`; `Q.menuAndKeyboard` | L1,L3 | Passed | - |
| VIEW-001 | View > New Tab / Command-T | A new active tab opens in the intended pane with a valid location. | L,A,I,S,D,M,W | P,U,R | `PaneTabTests`; `Q.activation` | L1,L3 | Passed | - |
| VIEW-002 | View > numbered tab items | Dynamic tab menu entries match open tabs and activate the chosen tab in the active pane. | L,A,I,S,D,M,W | P,U | `PaneTabTests`; `Q.menuAndKeyboard` | L1,L3 | Passed | - |
| VIEW-003 | View > Toggle Hidden Files / Command-Shift-. | Hidden rows appear or disappear without losing location, valid selection, expansion, sort, or filter state. | L,A,I,S,D,M,W | P,U,X | `FileListDataSourceTests`; `Q.refreshAndView` | L1,L2,L3 | Passed | - |
| VIEW-004 | View > Show/Hide Status Bar | Both status bars toggle together and report correct selected/visible/total counts when shown. | L,A,I,S,D,M,W | P,U | `StatusBarCountTests`; `Q.sessionAppearance` | L1,L3 | Passed | - |
| VIEW-005 | View > Toggle Sidebar / Command-0 | The sidebar fully collapses or restores, preserving equal content panes and persisted visibility. | L,A,I,S,D,M,W | P,U,R | `SidebarTests`; `WindowPaneGeometryUITests`; `Q.sessionAppearance` | L1,L3 | Passed | - |
| VIEW-006 | View > Equalize Panes / Control-Command-= | Content panes become equal width independent of sidebar width and persist usable geometry. | - | P,U,R | `EqualSplitIndicatorViewTests`; `WindowPaneGeometryUITests` | L1,L3 | Passed | - |
| NAV-001 | Go > Quick Open / Command-P | Existing local/remote searches retain their scope, ranking and hidden policy; the panel opens/reveals destinations, recalls queries with Control-R and copies unquoted paths while preserving native text editing. | L,A,I,S,D,M,W | P,U,X | `QuickNavTests`; `QuickNavHistoryTests`; `QuickNavCopyTests`; `QuickNavUITests`; `RemoteQuickOpenUITests`; `QuickNavCmdEnterUITests`; `Q.openAndInspect` | L1,L2,L3 | Passed | - |
| NAV-002 | Go > Back / Command-Left | Back navigates the active tab history without changing pane or tab ownership. | L,A,I,S,D,M,W | P,U | `PaneViewControllerTests`; `Q.refreshAndView` | L1,L3 | Passed | - |
| NAV-003 | Go > Forward / Command-Right | Forward navigates the active tab history without changing pane or tab ownership. | L,A,I,S,D,M,W | P,U | `PaneViewControllerTests`; `Q.refreshAndView` | L1,L3 | Passed | - |
| NAV-004 | Go > Enclosing Folder / Command-Up | Parent navigation selects the directory just left when possible. | L,A,I,S,D,M,W | P,U | `FileListResponderTests+Navigation`; `Q.refreshAndView` | L1,L3 | Passed | - |
| NAV-005 | Go > Refresh / Command-R | Manual refresh reconciles exactly once while preserving location, relevant expansion, focus, and selection. | L,A,I,S,D,M,W | P,U,X | `PaneRefreshSchedulerTests`; `QualificationRefreshUITests`; `Q.refreshAndView` | L1,L2,L3 | Passed | - |
| NAV-006 | Go > Next/Previous Tab / Control-Tab | Tab cycling stays inside the active pane and wraps predictably. | L,A,I,S,D,M,W | P,U | `PaneTabTests`; `Q.activation` | L1,L3 | Passed | - |
| NAV-007 | Tab key / pane click | Pane switching yields exactly one active pane, preserves one active tab per pane, and moves focus visibly. | L,A,I,S,D,M,W | P,U,R | `PaneViewControllerTests`; `Q.activation` | L1,L3 | Passed | - |
| NAV-008 | Return / Command-Down / Command-O | All selected files open once; a folder navigates; remote files use the configured remote opening workflow. | L,A,I,S,D,M,W | P,U | `FileItemOpeningTests`; `RemoteQuickOpenUITests`; `Q.openAndInspect` | L1,L3 | Passed | - |
| NAV-009 | Command-Return | The containing folder opens and selects the originating item where applicable. | L,A,I,S,D,M,W | P,U | `QuickNavCmdEnterUITests`; `Q.openAndInspect` | L1,L3 | Passed | - |
| NAV-010 | Up/Down/Home/End/type-to-select | Keyboard movement, range extension, boundary selection, and prefix selection remain deterministic. | L,A,I,S,D,M,W | P,U | `FileListResponderTests+Navigation`; `Q.menuAndKeyboard` | L1,L3 | Passed | - |
| NAV-011 | Right/Left and Option-Right/Left | Folder expansion, collapse, recursive variants, parent/child movement, and selection repair behave coherently. | L,A,I,S,D,M,W | P,U,X | `FolderExpansionTests`; `FolderExpansionUITests` | L1,L2,L3 | Passed | - |
| VIEW-007 | Column headers | Name, size, and modified sorting toggles direction, respects folders-on-top, and preserves state through refresh. | L,A,I,S,D,M,W | P,U,X | `FileListDataSourceTests`; `Q.refreshAndView` | L1,L2,L3 | Passed | - |
| VIEW-008 | Resizable columns | Column widths remain usable, persist where intended, and do not obscure rename or accessory state. | - | P,U,R | `FileListCellTests`; `Q.sessionAppearance` | L1,L3 | Passed | - |
| VIEW-009 | Quick Look / Space | Local and remote selections preview without stealing pane ownership; toggling and selection changes update or dismiss correctly. | L,A,I,S,D,M,W | P,U | `FileListResponderTests+QuickLook`; `DetoursPreviewGeneratorTests`; `Q.openAndInspect` | L1,L3 | Passed | - |
| VIEW-010 | Detours text, data, and document preview | Markdown, sanitized HTML, source, structured text, plain text, delimited data, Word documents, Excel workbooks, unsupported, binary, large, and unsafe inputs render or fall back safely in the active theme. Native PDFs preserve scalable annotations and full-resolution scans, reuse unchanged recent readers, invalidate changed files and release retained documents on close. | L,A,I,S,D,M,W | P,U | `DetoursPreviewKindTests`; `DetoursPreviewGeneratorTests`; `PreviewWindowContentTests`; `DetoursDelimitedTableTests`; `DetoursOfficeArchiveTests`; `DetoursWordDocumentTests`; `DetoursExcelWorkbookTests`; `DetoursPDFPreviewTests`; `DetoursScannedPDFPageTests`; `RealRemoteFileOperationsUITests/testRemoteQuickLookArrowsCrossPDFAndMarkdownPreviews`; `Q.openAndInspect` | L1,L3 | Passed | PDF return captures and cache coverage recorded on 2026-11-07 in `Tests/TEST_LOG.md`. |
| VIEW-011 | F4 / Open With | Open With sends complete document/folder selections to the chosen application; local choices support every item, remote editors retain host/path and folder kind, and unsupported remote folders explain the restriction. F4 retains its editor action. | L,A,I,S,D,M,W | P,U,X | `OpenWithTests`; `OpenWithUITests`; `OpenWithConflictTests`; `FileOpenHelperTests`; `Q.openAndInspect` | L1,L2,L3 | Passed | - |
| DRAG-001 | Drag within/between panes | Drops use the resolved folder destination and its volume for copy/move decisions; an Applications link on a read-only disk image copies without removing the source. Conflict handling and result selection remain coherent. | L,A,I,S,D,M,W | P,U,X | `FileListDragDropTests`; `DiskImageDropTests`; `CopyMoveMatrixTests`; `Q.crossPaneTransfer` | L1,L2,L3 | Passed | - |
| DRAG-002 | Drag to/from Finder or another app | Local export uses file URLs; remote export stages safely and retires temporary processes/files. | L,A,I,S,D,M,W | P,U,X | `RemoteDragOutTests`; `ProcessTerminationTests`; `Q.crossPaneTransfer` | L1,L2,L3 | Passed | - |
| DRAG-003 | Drag folder to Favorites / reorder Favorites | Valid folders add once, reorder predictably, persist, and missing favorites fail gracefully. | L,A,I,S | P,U,R | `SidebarTests`; `Q.sidebarVolumes` | L1,L3 | Passed | - |
| DRAG-004 | Drag to path control | Valid local or remote destinations accept applicable transfers; invalid/self/descendant drops are rejected. | L,A,I,S,D,M,W | P,U,X | `DroppablePathControlTests`; `Q.crossPaneTransfer` | L1,L2,L3 | Passed | - |
| XFER-001 | F5 Copy to Other Pane | Copy uses the selected file parent or deliberately selected folder captured at invocation, activates the destination pane, and selects the completed result; repeated copies retain that folder. | L,A,I,S,D,M,W | P,U,X | `PaneOperationTransactionTests`; `FileListResponderTests`; `RefreshAuthorityCopyUITests`; `CopyDestinationUITests`; `Q.crossPaneTransfer` | L1,L2,L3 | Passed | - |
| XFER-002 | F6 Move to Other Pane | Move uses the captured destination, updates both panes once, and supports cancellation/recovery. | L,A,I,S,D,M,W | P,U,X | `PaneOperationTransactionTests`; `CopyMoveMatrixTests`; `AcceptedLocalTransferTests`; `AcceptedCrossHostFileTests`; `Q.crossPaneTransfer` | L1,L2,L3 | Passed | - |
| XFER-003 | Cross-provider transfer | Every supported local, cloud, mounted, Linux, Intel Mac, and Windows boundary preserves bytes, metadata contract, conflict choice, and partial-transfer cleanup. | L,A,I,S,D,M,W | P,U,X | `AcceptedLocalTransferTests`; `AcceptedCrossHostFileTests`; `AcceptedCrossHostTreeTests`; `WindowsTransferChannelTests`; `Q.crossPaneTransfer` | L1,L2,L3 | Passed | - |
| XFER-004 | Fast-lane small operation | Trivial operations complete immediately without bypassing ordering, progress, errors, undo registration, or refresh authority. | L,A,I,S,D,M,W | P,U,X | `FileOperationQueueTests+FastLane`; `Q.fileMutations` | L1,L2,L3 | Passed | - |
| XFER-005 | Operation progress | Queued and active work reports truthful item/byte progress, cancellation clears promptly, and the status bar never remains stuck. | L,A,I,S,D,M,W | P,U,X | `FileOperationQueueTests+Progress`; `StatusBarProgressTests`; `Q.crossPaneTransfer` | L1,L2,L3 | Passed | - |
| CONFLICT-001 | Existing destination | Replace, keep both, skip, cancel, and apply-to-all affect exactly the named conflicts and never overwrite silently. | L,A,I,S,D,M,W | P,U,X | `CopyMoveMatrixTests`; `WindowsRemoteProviderTests`; `Q.fileMutations` | L1,L2,L3 | Passed | - |
| REFRESH-001 | Filesystem watcher | Create, delete, rename, and content changes reconcile automatically without duplicate redraw or stale rows. | L,A,I,S,D,M,W | P,U,X | `MultiDirectoryWatcherTests`; `PaneRefreshSchedulerTests`; `Q.refreshAndView` | L1,L2,L3 | Passed | - |
| REFRESH-002 | Mutation completion | Operation-owned refresh is ordered, coalesced, and scoped to affected panes while preserving destination intent. | L,A,I,S,D,M,W | P,U,X | `RefreshArchitectureTests`; `RefreshRegressionProbeTests`; `Q.refreshAndView` | L1,L2,L3 | Passed | - |
| REFRESH-003 | Filter/sort/hidden/expansion interaction | Background changes cannot leave stale filtered rows, wrong sort, collapsed branches, or invalid selection. | L,A,I,S,D,M,W | P,U,X | `LocalReconcileTests`; `FolderExpansionUITests`; `Q.refreshAndView` | L1,L2,L3 | Passed | - |
| REFRESH-004 | Git status update | Modified, staged, untracked, and conflict markers update after filesystem or repository changes without stale badges. | L,A,I,S,D,M | P,U,X | `GitStatusTests`; `Q.refreshAndView` | L1,L2,L3 | Passed | - |
| PREF-001 | General > Restore session on launch | The setting persists and controls restoration of windows, panes, tabs, locations, selection policy, and sidebar state. | L,A,I,S,D,M,W | P,U,R | `PreferencesTests`; `PaneStateRestoreTests`; `Q.sessionAppearance` | L1,L3 | Passed | - |
| PREF-002 | General > Show hidden files by default | New tabs adopt the persisted default without overwriting an existing tab's explicit state. | L,A,I,S,D,M,W | P,U,R | `PreferencesTests`; `Q.sessionAppearance` | L1,L3 | Passed | - |
| PREF-003 | General > Include hidden files in Quick Open | Local Quick Open includes or excludes hidden entries according to the persisted setting; the setting does not enable hidden-folder search on remote hosts. | L,A,I,S,D,M,W | P,U,R | `QuickNavTests`; `PreferencesTests`; `Q.sessionAppearance` | L1,L3 | Passed | - |
| PREF-004 | General > Enable folder expansion | Disclosure UI and expansion keyboard behavior turn off and restore without damaging navigation. | L,A,I,S,D,M,W | P,U,R | `FolderExpansionUITests+Persistence`; `Q.sessionAppearance` | L1,L3 | Passed | - |
| PREF-005 | General > Folders on top | Sorting places folders first or mixes by selected key consistently and persists. | L,A,I,S,D,M,W | P,U,R | `FileListDataSourceTests`; `PreferencesTests`; `Q.sessionAppearance` | L1,L3 | Passed | - |
| PREF-006 | Appearance > Appearance and Row stripes | System, Light and Dark apply app-wide and row stripes toggle independently. Detour D is the sole bundled icon and Appearance has no icon picker. | - | P,U,R | `ThemeTests`; `PreferencesTests`; `QuietProUITests`; `Q.sessionAppearance` | L1,L3 | Passed | - |
| PREF-007 | Retired theme settings | Saved Foolscap and Drafting themes become Light; Custom becomes System, while unrelated settings survive migration. | - | P | `PreferencesTests/testRetiredThemesMigrate` | L1 | Passed | - |
| PREF-008 | Appearance > Font size | Sizes 10 through 16 apply without clipping or overlap and persist. | - | P,U,R | `PreferencesTests`; `ChromePolishUITests`; `Q.sessionAppearance` | L1,L3 | Passed | - |
| PREF-009 | Appearance > File list density | Compact, comfortable, and spacious update rows, icons, markers, editors, and loading state without overlap and persist. | - | P,U,R | `FileListDensityTests`; `ChromePolishUITests`; `Q.sessionAppearance` | L1,L3 | Passed | - |
| PREF-010 | Appearance > Date formats | Valid current/other-year formats apply and persist; invalid or empty patterns show an error and do not replace the last valid setting. | - | P,U,R | `PreferencesTests`; `Q.sessionAppearance` | L1,L3 | Passed | - |
| PREF-011 | Shortcuts editor | All 15 customizable actions record, apply immediately, cancel, clear, reset individually, restore defaults, update menus, and persist. | - | P,U,R | `PreferencesTests`; `SystemKeyHandlerTests`; `Q.menuAndKeyboard` | L1,L3 | Passed | - |
| PREF-012 | Git > status indicators | The toggle and marker palette apply immediately and persist; non-repositories show no marker. | L,A,I,S,D,M | P,U,R | `GitStatusTests`; `PreferencesTests`; `Q.sessionAppearance` | L1,L3 | Passed | - |
| SIDEBAR-001 | Devices | Mounted local disks, disk images, iCloud, and shares appear with truthful labels/capacity and navigate the active pane. | L,A,I,S | P,U,X | `SidebarTests`; `ChromePolishUITests`; `Q.sidebarVolumes` | L1,L2,L3 | Passed | - |
| SIDEBAR-002 | Device eject button/shortcut menu | Ejectable volumes unmount, disappear automatically, and expose recoverable errors; non-ejectable devices are protected. | A,S | P,U,X | `VolumeEjectionErrorTests`; `NetworkTests`; `ChromePolishUITests`; `Q.sidebarVolumes` | L1,L2,L3 | Passed | - |
| SIDEBAR-003 | Favorites | Defaults, navigation, add, reorder, remove, missing-path handling, and persistence remain correct. | L,A,I,S | P,U,R,X | `SidebarTests`; `Q.sidebarVolumes` | L1,L2,L3 | Passed | - |
| SIDEBAR-004 | Network servers | Discovered servers, connect actions, mounted shares, eject, saved-password forget, and disappearance update without stale state. | S | P,U,X | `NetworkTests`; `NetworkUITests`; `Q.connections` | L1,L2,L3 | Passed | - |
| REMOTE-001 | Linux SSH host | Connect, deploy/probe helper, list, stat, navigate, watch, search, transfer, mutate, archive, trash, reconnect, and disconnect work on the configured Linux endpoint. | D | P,U,X | `RemoteIntegrationTests`; `Q.connections` | L1,L2,L3 | Passed | - |
| REMOTE-002 | Intel Mac SSH host | Connect, deploy/probe helper, list, stat, navigate, watch, search, transfer, mutate, archive, trash, reconnect, and disconnect work on the configured Intel Mac endpoint. | M | P,U,X | `RemoteIntegrationTests`; `Q.connections` | L1,L2,L3 | Passed | - |
| REMOTE-003 | Windows SSH host | PowerShell-backed list, path, transfer, mutate, archive, trash contract, reconnect, and disconnect work on the configured Windows endpoint. | W | P,U,X | `WindowsRemoteLiveTests`; `WindowsRemoteUITests`; `Q.connections` | L1,L2,L3 | Passed | - |
| REMOTE-004 | Authentication and host trust | SSH uses public-key authentication and explicit host-key trust; rejection and changed keys fail visibly. SMB login, saved credentials and forgetting credentials retain process-private secrets. | S,D,M,W | P,U,X | `SSHHostTrustTests`; `KeychainCredentialStoreUITests`; `Q.connections` | L1,L2,L3 | Passed | - |
| REMOTE-005 | Connection loss and recovery | Delay, auth failure, helper exit, network loss, reconnect, watcher restart, and location disappearance clear busy state and preserve a usable pane. | S,D,M,W | P,U,X | `RemoteConnectionTeardownTests`; `RemoteOperationRecoveryTests`; `RemoteRefreshRecoveryTests`; `WindowsRemoteUITests`; `Q.connections` | L1,L2,L3 | Passed | - |
| ICLOUD-001 | iCloud Drive listing | Finder-parity roots, shared items, download status, placeholder behavior, hidden rules, and pinned qualification contents list correctly. | I | P,U,X | `FileListDataSourceTests+ICloud`; `Q.refreshAndView` | L1,L2,L3 | Passed | - |
| SESSION-001 | Relaunch and restoration | Only intended window, split, sidebar, tab, location, active-pane, active-tab, expansion, and setting state persists; corrupt state falls back safely. | L,A,I,S,D,M,W | P,U,R,X | `PaneStateRestoreTests`; `WindowPaneGeometryUITests`; `Q.sessionAppearance` | L1,L2,L3 | Passed | - |
| WINDOW-001 | Window resize, divider drag, minimize, zoom | Native AppKit resizing stays stable, persists valid geometry, rejects poisoned defaults, and leaves both panes usable. | - | P,U,R,X | `AppKitGeometrySanitizerTests`; `SplitPositionTests`; `WindowPaneGeometryUITests` | L1,L2,L3 | Passed | - |
| CHROME-001 | Active/inactive pane and tab chrome | Exactly one pane and one tab per pane are visually and accessibly active across themes, density, focus, activation, operations, and relaunch. | L,A,I,S,D,M,W | P,U,R,X | `EqualSplitIndicatorViewTests`; `ChromePolishUITests`; `Q.activation` | L1,L2,L3 | Passed | - |
| CHROME-002 | Reference states | Light and Dark, three row densities, active/inactive selections, rename, drag target, progress, and connection loss retain readable and coherent chrome. | L,S,D,W | U,X | `ThemeTests`; `QuietProUITests`; `ChromePolishUITests`; `Q.referenceImages` | L1,L2,L3 | Passed | - |
| ACCESS-001 | Installed-app accessibility | Pane, tab, list, menus, status, progress, errors, dialogs, settings, and sidebar retain roles, labels, values, enabled state, and dismiss/retry actions. | L,A,I,S,D,M,W | U,X | `Q.accessibility` | L1,L2,L3 | Passed | - |
| SAFETY-001 | Qualification run roots | Only canonical UUID children with matching sentinels under exact allowlisted parents can be mutated or cleaned. | L,A,I,S,D,M,W | P,X | `QualificationRunRootTests` | L0,L1,L2 | Passed | - |
| SAFETY-002 | Outside-root snapshots | Provider snapshots before and after every workflow prove siblings and parents outside run roots remain unchanged. | L,A,I,S,D,M,W | P,U,X | `QualificationRunRootTests`; `Q.allWorkflows` | L0,L1,L2,L3 | Passed | - |
| SAFETY-003 | Cleanup | Exact run folders, mounts, test credentials, processes, watches, preferences, caches, and session fixtures are removed on success, failure, and interruption. | L,A,I,S,D,M,W | P,U,X | `QualificationRunRootTests`; `Q.cleanup` | L0,L1,L2,L3 | Passed | - |
| REL-001 | Immediate UI response | Focus, active indication, menu validation, and comparable feedback complete within one second. | L,A,I,S,D,M,W | P,U | `Q.reliability` | L1,L3 | Passed | - |
| REL-002 | Local operation response | Ordinary local listing and small-file work completes visibly within ten seconds or presents a clear recoverable failure. | L,A | P,U,X | `Q.reliability` | L1,L2,L3 | Passed | - |
| REL-003 | Cloud/remote operation response | Ordinary cloud, mounted, and remote listing/small-file work completes visibly within thirty seconds or presents a recoverable failure. | I,S,D,M,W | P,U,X | `Q.reliability` | L1,L2,L3 | Passed | - |
| REL-004 | Cancellation and stuck-work limits | Cancellation clears visible activity within five seconds; no operation remains active for sixty seconds without failure and recovery. | L,A,I,S,D,M,W | P,U,X | `Q.reliability` | L1,L2,L3 | Passed | - |

## Source Census

The census is mechanically audited by `qualification.sh audit-matrix`: main-menu titles, shortcut-menu titles, `ShortcutAction.allCases`, preference controls, drag registrations, user-guide headings, automatic-behavior anchors, and every completed spec must appear below or in a matrix surface/source reference. The audit also requires every matrix row to name an automated check and every applicable row to have a repetition level.

### Direct implementation and guide sources

| Source | Governed rows |
| --- | --- |
| `src/Detours/App/MainMenu.swift` | APP-002..005, FILE-001..019, EDIT-001..008, VIEW-001..006, NAV-001..006, WINDOW-001 |
| `src/Detours/FileList/FileListViewController+ContextMenu.swift` | FILE-001..017, EDIT-003..007, VIEW-011 |
| `src/Detours/FileList/FileListViewController+OpenWith.swift` and `src/Detours/FileList/FileListViewController+RemoteEditors.swift` | VIEW-011 |
| `src/Detours/FileList/FileListViewController+Keyboard.swift` and `src/Detours/Preferences/Settings.swift` (`ShortcutAction`) | FILE-001, FILE-015..017, EDIT-003..008, VIEW-003, VIEW-009, VIEW-011, NAV-001..011, XFER-001..002, PREF-011 |
| `src/Detours/FileList/FileListViewController+DragDrop.swift`, `src/Detours/Panes/DroppablePathControl.swift`, and sidebar drag sources | DRAG-001..004, XFER-001..003, SIDEBAR-003 |
| `src/Detours/Preferences/*SettingsView.swift` | PREF-001..012 |
| `resources/docs/USER_GUIDE.md` (all headings from Interface Overview through Requirements) | APP-001, FILE-001..019, EDIT-001..008, VIEW-001..011, NAV-001..011, DRAG-001..004, XFER-001..005, CONFLICT-001, REFRESH-001..004, PREF-001..012, SIDEBAR-001..004, REMOTE-001..005, ICLOUD-001, SESSION-001, WINDOW-001, CHROME-001 |
| Automatic behavior anchors: watcher, refresh scheduler, Git provider, volume monitor, session restoration, iCloud listing, remote connection state, operation queue | REFRESH-001..004, SIDEBAR-001..004, REMOTE-001..005, ICLOUD-001, SESSION-001, XFER-004..005 |

### Completed feature-spec sources

| Completed spec | Governed rows |
| --- | --- |
| `260105-detour-overview` | APP-001, VIEW-001, NAV-007, FILE-001, EDIT-003..005, XFER-001..002 |
| `260105-stage1-foundation` | APP-001, NAV-007, VIEW-007, WINDOW-001 |
| `260105-stage2-tabs` | FILE-018, VIEW-001..002, NAV-006..007, SESSION-001 |
| `260106-stage3-operations` | FILE-001, FILE-007, FILE-015..017, EDIT-003..005, XFER-001..002 |
| `260106-stage4-quick-nav` | NAV-001 |
| `260106-stage6-folder-expansion` and `260111-stage8-folder-expansion` | NAV-011, REFRESH-003, PREF-004 |
| `260107-stage5-system-integration` | VIEW-009, FILE-011..014, VIEW-011 |
| `260107-stage6-preferences` | APP-003, PREF-001..012, REFRESH-004 |
| `260110-stage7-sidebar` | VIEW-005, DRAG-003, SIDEBAR-001..003 |
| `260112-configurable-date-format` | PREF-010 |
| `260112-optional-column-resizing` | VIEW-008 |
| `260121-xcuitest-infrastructure` | APP-001, ACCESS-001 |
| `260127-duplicate-folder-structure` | FILE-008 |
| `260127-filter-in-place` | EDIT-006, REFRESH-003 |
| `260129-operation-undo` | EDIT-001..002, FILE-015 |
| `260202-network-volumes` | FILE-006, SIDEBAR-002, SIDEBAR-004, REMOTE-004..005 |
| `260204-rename-field-indentation` | FILE-017, PREF-009, CHROME-002 |
| `260207-async-directory-loading` | REFRESH-001..003, REL-002..004 |
| `260212-archive-files` | FILE-009..010 |
| `260217-share-files` | FILE-014 |
| `260218-column-sorting` | VIEW-007 |
| `260223-status-bar-count-bugs` | VIEW-004, REFRESH-003 |
| `260225-activity-bar` and `260401-status-bar-progress` | XFER-005, REL-004 |
| `260225-icloud-shared-finder-parity` | ICLOUD-001 |
| `260225-visual-design-overhaul` | PREF-006..009, CHROME-001..002 |
| `260302-fix-folder-watching` | REFRESH-001..003 |
| `260409-fast-lane-operations` | XFER-004 |
| `260603-remote-vm-browsing` | FILE-005, REMOTE-001..002, REMOTE-004..005, XFER-003 |
| `260617-detours-native-text-previews` | VIEW-009..010 |
| `260621-standard-appkit-window-pane-resizing` | VIEW-006, WINDOW-001 |
| `260623-remote-quick-open-search` | NAV-001 |
| `260625-secure-password-archives` | FILE-009..010, REMOTE-004 |
| `260625-windows-remote-browsing` and `260626-windows-remote-hardening` | REMOTE-003..005, XFER-003, SAFETY-002..003 |
| `260707-chrome-polish` | PREF-009, SIDEBAR-001..002, CHROME-001..002, ACCESS-001 |
| `261002-quiet-pro-redesign` | APP-003, PREF-006..010, SIDEBAR-001..002, CHROME-001..002, ACCESS-001 |
| `260715-file-opening-and-remote-operations` | NAV-008..009, VIEW-011, FILE-011, REMOTE-001..005 |
| `260717-pane-refresh-authority` | FILE-017, NAV-005, REFRESH-001..004, XFER-001..002 |
| `260811-data-and-document-previews` | VIEW-009..010 |
| `260902-symlinks-in-copy-and-move` | FILE-015, VIEW-009, XFER-001..003 |
| `260925-remote-operation-reliability` | EDIT-001, REMOTE-001..005, XFER-002..003, XFER-005 |
| `261010-rar-extraction` | FILE-010, REMOTE-001..003 |
| `261012-open-with-selection` | VIEW-011 |
| `261012-command-p-navigation` | NAV-001, NAV-009, ACCESS-001 |
| `261016-prompt-application-quit` | APP-004, REMOTE-005 |
| `261022-copy-destinations` | EDIT-005, DRAG-001, XFER-001..002 |
| `261103-remote-git-badge-refresh` | REFRESH-004, REMOTE-001 |
| `261104-open-with-accent-icons` | VIEW-011, PREF-006 |
| `261104-remote-volume-trash` | FILE-015, REMOTE-001..002 |
| `261105-pdf-annotation-preview` | VIEW-009..010 |
| `261202-alternate-dock-icons` | PREF-006 |
| `261202-code-audit-repairs` | FILE-009..010, FILE-015, EDIT-001..002, VIEW-001..002, VIEW-009..010, DRAG-001, REFRESH-004, SESSION-001, REMOTE-005, SAFETY-003, REL-004 |
| `261203-state-and-operation-ownership` | APP-001, EDIT-001..002, NAV-001, NAV-005, NAV-010, PREF-006, SESSION-001, REMOTE-001..005 |

## Final Run Records

Generated by `resources/scripts/qualification.sh report` from the single bounded, prompt-free blocking gate at qualified app commit `e02b166586a05a6b1e609152b706110decd7fe90`. The final record is summarized in `resources/docs/testing/260720-whole-app-stability-qualification-result.md`; the separately authorized reliability exercise and deferred soak are not completion gates.
