# Open With for multiple documents and folders

## Meta

- Status: Implemented
- Branch: fix/open-with-selection

## Business

### Goal

Open selected documents and folders in a chosen application.

### Proposal

Extend the existing Open With menu and application picker to folders and multiple selections.

### Behaviors

Open With appears in the existing context menu for one or more selected documents, packages or folders. Symbolic links retain their current behavior. Opening a folder through Open With sends it to the chosen application; ordinary Open continues to navigate into folders.

For local selections, the submenu lists installed applications that can open every selected item. Names remain alphabetically ordered, with a shared default application first and marked ‘Default’. No application is marked as the default when the selected items have different defaults. ‘Other...’ remains available even when no common application is found.

Choosing an application opens the entire selection captured when the menu was created. ‘Other...’ uses the existing application picker, names the single selected item or states the number of selected items, and opens that same complete selection. Cancelling the picker opens nothing.

For remote selections, retain the existing installed editor choices and their existing remote opening methods. Send every selected item to the chosen editor, preserving its remote host and path. Redmargin receives folders as folders and documents as documents. Selecting an unsupported application through ‘Other...’ retains the existing downloaded-file behavior for remote documents; remote folders show an explanatory error and are neither downloaded nor opened inside Detours.

Do not offer Open With for a selection combining local and remote items. Preserve the existing restriction in the shared top-level view. Report opening failures through the existing error presentation.

### Acceptance Criteria

- [x] **A1** Open With appears for multiple local documents and local folders.
- [x] **A2** Application choices support every selected local item, with a shared default shown first only when applicable.
- [x] **A3** Menu choices and Other open the complete original selection; cancelling opens nothing.
- [x] **A4** Other remains available when no common application is found.
- [x] **A5** Remote editors receive every selected document or folder with its correct host and path; Redmargin distinguishes folders from documents.
- [x] **A6** Unsupported applications cannot download remote folders and show an explanatory error.
- [x] **A7** Ordinary Open and single-document Open With retain their behavior.
- [x] **A8** The changed menu and picker run without a launch crash on Foundry and the verified app is installed on Spectre.

### Out of scope

Recursive downloading of remote folders, new editor integrations, and changes to ordinary Open.

## Technical

### Approach

Capture the selected FileItem array in each Open With menu request. Intersect NSWorkspace application choices across local URLs and calculate a shared default. Move the cohesive Open With actions and existing remote editor helpers out of FileListViewController+ContextMenu.swift into separate extensions to keep the changed files within the project line limit. Other uses the existing NSOpenPanel and the same captured request.

Remote native editor URLs are calculated for every captured item. Add an optional directory flag to the existing remote URL builder, preserving file callers. Redmargin receives kind=folder for navigable folders. Unsupported applications use the existing remote document coordinator, while selections containing remote folders fail through existing error presentation before any opening or download. A single final-opening override records computed requests for isolated tests without launching other applications; menu construction, picker and routing run normally.

### Approach Validation

Apple's [NSWorkspace opening API](https://developer.apple.com/documentation/appkit/nsworkspace/open(_:withapplicationat:configuration:completionhandler:)) accepts the complete URL array for one chosen application. [VS Code documentation](https://code.visualstudio.com/docs/configure/command-line) confirms document and folder opening. Redmargin's local launch-request parser explicitly supports file and folder kinds. Existing user feedback about missing application associations supports keeping [Other available](https://www.reddit.com/r/MacOS/comments/1jns4q2/). UI and testing specialists reviewed the menu behavior and focused verification plan. The familiar native menu and picker need no prototype.

### Risks

Application associations can differ between selected items. Use their intersection and keep Other available. Remote folders cannot use the document download flow. Reject unsupported folder requests before starting any opening.

### Implementation Plan

- [x] **C1** Extend local Open With menus and Other to captured selections in FileListViewController+OpenWith.swift; split existing remote helpers into FileListViewController+RemoteEditors.swift and add focused deterministic tests.
- [x] **C2** Extend remote Open With to all captured items and folder-aware Redmargin URLs, retaining document download routes and existing menu restrictions.
- [x] **C3** Add installed OpenWithUITests using the existing guarded opening workflow and final-opening recording; update the user guide and qualification matrix.

## Testing

All executable verification runs on Foundry. Commit on Spectre, synchronize the clean Foundry checkout, and use resources/scripts/build.sh for each executable chunk. Update Tests/TEST_LOG.md after every named run. Inspect exported native menu and picker screenshots before delivery.

- [x] **T1** (C1) SystemIntegrationTests/testContextMenuBuildsForFolder and testContextMenuBuildsForMultipleSelection show Open With.
- [x] **T2** (C1) OpenWithTests/testMenuIncludesOnlyApplicationsForEverySelectedItem checks intersection, ordering, shared defaults, mixed folders/documents and Other without common applications.
- [x] **T3** (C1) OpenWithTests/testMenuActionUsesCompleteCapturedSelection checks full opening after the current selection changes.
- [x] **T4** (C1) OpenWithTests/testOtherActionUsesCapturedSelectionAndCancellationDoesNothing checks the captured picker completion and cancellation.
- [x] **T5** (C2) OpenWithTests/testRemoteSelectionPreservesNativeEditorAndDownloadedDocumentRoutes checks complete native remote requests, document downloads and unsupported folders without side effects.
- [x] **T6** (C2) SystemIntegrationTests/testRemoteEditorURLsUseSSHTargetAndPath and testContextMenuBuildsRemoteOpenWithWithoutLocalURLAssumptions check existing editor formats and Redmargin folder kinds.
- [x] **T7** (C3) OpenWithUITests/testMultipleDocumentsUseMenuAndOtherPicker exercises the installed context menu and actual application picker.
- [x] **T8** (C3) OpenWithUITests/testLocalFolderUsesMenuAndOtherPicker exercises a local folder and inspects native menu and picker captures.
- [x] **T9** (C3) OpenWithUITests/testRemoteFolderUsesNativeEditorFolderURL exercises remote folder selection through the installed menu.
- [x] **T10** (C3) Complete workstation delivery after all named Foundry checks pass and confirm the installed signature. This historical completion predates the Foundry-only build rule; current delivery follows AGENTS.md without a Spectre build.

## Build Log

- **T2** Foundry signed build passed in 58.05s. Common-application, shared-default and Other assertions passed at 8e900dd5.

- **T3** Captured menu action passed after deselection on Foundry at 8e900dd5.

- **T4** Captured picker completion and cancellation passed on Foundry at 8e900dd5.

- **C1,T1,A1,A2,A4** Local captured menus and Other passed the signed build and all five named Foundry checks. Application choices support the entire selection and Other stays available.

- **T5** Complete native remote requests, remote folder rejection, downloaded-document requests and mixed-selection menus passed on Foundry at 7a021191.

- **C2,T6,A5** Remote complete selections, Redmargin folder kinds and existing editor menu/URL formats passed three focused Foundry checks. Installed picker and error presentation are checked in C3.

- **T7,A3** Installed multiple-document menu, actual Other picker and cancellation passed on Foundry at b976579e: one test, zero failures/skips/runtime warnings. Both native captures inspected; the shared default, complete selection and picker count are readable. Sentries reported zero prompts and cleanup passed.

- **T8** Installed folder menu, actual picker, mixed local selection and ordinary navigation passed on Foundry at c043aff1: one test, zero failures/skips/runtime warnings. Both native folder captures inspected; Redmargin and Other are visible and the picker names FolderA. Zero-prompt sentries and cleanup passed.

- **C3,T9,A6,A7** All eight named unit methods and all three installed cases passed on Foundry. Remote folder URLs, unsupported-app rejection and ordinary navigation passed at 56e2f3f4 with zero failures/skips/runtime warnings, zero prompts and clean cleanup. Six native menu, picker and error captures inspected. Guide rendered and visually checked; census passed. Ordinary opening and remote coordinator source remain unchanged. Final opening code reviewed for simplification; no additional layers or dependencies are needed.

- **T10,A8** Normal Spectre build passed in 65.75s at 250ec351, reused the unchanged helper cache, signed and installed the app, and relaunched Detours. Installed signature verification passed. Delivery followed all named Foundry checks and six native capture inspections; no Spectre tests or fixtures ran.
