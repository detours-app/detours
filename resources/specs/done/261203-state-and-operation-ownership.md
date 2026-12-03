# Tab, connection and Undo ownership

## Meta

- Status: Implemented
- Branch: cleanup/state-and-operation-ownership
- Review base: 383656e4

## Business

### The idea

Detours keeps each tab's navigation, each remote connection and each Undo result together, so related changes can be made and checked in one place.

### What it's for

Marco can move between local and remote folders, restore tabs and undo file work while the code behind those actions becomes simpler to maintain.

### How it works

- Marco moves a remote tab between panes and sees the same folder, host title and breadcrumbs.
- Marco reopens Detours and a remote tab reconnects to its saved folder.
- Marco navigates back from a remote folder and returns to the earlier local folder.
- Marco undoes a copy, move or Trash action and sees the restored files in the owning tab.

### Acceptance Criteria

- [x] **A1** Moved and restored local, iCloud and remote tabs show their original destination. New tabs open the selected destination, and Back and Forward retain their existing behavior.
- [x] **A2** Opening or recovering a remote connection displays the correct host and folder on Unix and Windows.
- [x] **A3** Copy, move and Trash Undo restore the recorded files, and each tab keeps its own Undo and Redo history.
- [x] **A4** Each Undo finishes with its own success or failure, including grouped actions.
- [x] **A5** The signed app opens successfully on Foundry and its verified copy is installed on Enigma once.

- [x] **A6** Detour D is the only installed app icon and Appearance does not offer an icon setting.
- [x] **A7** The approved 1.18.0 release metadata, requirements and refreshed public screenshots are ready, with native 2x captures and complete Quick Open rows.
- [x] **A8** The 1.18.0 release has a signed, notarized and stapled download built on Foundry and a local annotated tag on main.
- [x] **A9** Routine checks run in measured batches with independent work in parallel. Windows-specific checks run only when a change affects Windows functionality.
- [x] **A10** The repository root contains source entry points and project configuration. Maintained documentation is grouped by purpose, with historical material archived and working links throughout.

### Out of scope

New controls, new connection protocols, changes to file-recovery rules and infrastructure changes.

## Technical

### Approach

Complete the three architecture candidates agreed on 3 December. Keep the existing single-writer refresh authority, accepted-operation receipts, identity validation, session generations and worker lifetimes.

Deepen PaneTab rather than adding another pane-level coordinator. Keep its local directory, iCloud context and history, and make one tab-owned remote destination hold host, path and provider readiness. Derive the current Location, remote title, breadcrumb host, saved remote target and reconnect target from that destination. Remove remoteBreadcrumbHostsByTabID and pendingRemoteTabTargetsByTabID from PaneViewController and the manual transfer in MainSplitViewController. Navigation, restored pending tabs and listing callbacks update the tab through its transition methods. Keep the last local directory for the existing host-removal fallback. Tab state transitions do not require loading a file-list view.

Move the real Unix and Windows assembly from MainSplitViewController+RemoteSession.swift into RemoteConnectionRegistry-owned code under src/Detours/Remote. Add a saved-host lookup that owns creation, registration, initial readiness and teardown, using the existing two transport adapters. UI connection and FileOperationQueue recovery call that interface without supplying a window-controller factory. Keep the existing controlled creation seam for registry ownership tests. Exercise production assembly through the existing live session cases instead of duplicating its construction in those fixtures.

Add OperationUndoManager and UndoExecution under src/Detours/Operations. The native UndoManager bridge records the asynchronous reverse work started by one native undo or redo command. Each execution has its own identity and awaitable result that drains all work in the group before returning an error. Route existing local and accepted-operation Undo tasks through the same tracking helper, preserving native grouping, Redo registration, result announcements and error presentation. The tab's undo manager uses this bridge. Tests consume that execution instead of replacing FileOperationQueue.onOperationFinish. Keep progress presentation and accepted-operation safety in their current owners.

Prepare the approved 1.18.0 version and release notes from the pending public changes. The release script uses the existing universal build option so the download supports both Apple Silicon and Intel, as the guide requires. Refresh public images through the existing guarded release capture cases and retain their original attachments. The local annotated tag and notarized download are cut on main after the branch's explicit merge approval.

Use the domain glossary for the tab destination, remote connection and Undo execution terms. Update maintained technical documentation where the new ownership changes its explanation. No new protocol, dependency or configuration switch is needed.

Edit and commit on Enigma, push to origin and synchronize a clean Foundry checkout through ff-only pulls before builds and checks. Every app or test change uses resources/scripts/build.sh on Foundry. After verification, install the intact signed Foundry app on Enigma once.

### Approach Validation

The existing refresh-authority and remote-operation reliability specs define the ownership and safety constraints. Existing tab transfer, restore, connection lifetime and Undo cases cover the observable workflows.

Apple's [UndoManager handler](https://developer.apple.com/documentation/foundation/undomanager/registerundo%28withtarget%3Ahandler%3A%29) and [grouping rules](https://developer.apple.com/documentation/foundation/undomanager/groupsbyevent) retain the synchronous native command and its group semantics. Swift's [concurrency documentation](https://docs.swift.org/latest/documentation/the-swift-programming-language/concurrency/) supports retaining task handles and awaiting their results, with explicit responsibility for unstructured work. The new completion handle observes existing mutations rather than cancelling or replaying them when a waiter ends.

The specialist review uses the local test-engineer and code-quality-reviewer briefs. Keep tests at the owning module's interface, with live Unix and Windows adapters only where transport assembly needs proof. Existing user-visible behavior supplies the UX contract. External user feedback does not resolve these internal ownership choices.

### Risks

- Tab state and its displayed listing can diverge if a path bypasses the tab transition. Remove the separate dictionaries and cover navigation, pending restoration and cross-pane movement.
- Connection creation can complete after replacement or removal. Retain owner and generation checks and exercise stale completion and teardown through existing registry tests.
- Native Undo groups can start several asynchronous reversals. Capture the group synchronously, await every captured task and preserve Redo registration, with explicit grouped-success and error checks.

### Implementation Plan

- [x] **C1** Consolidate navigation and reconnect state in PaneTab, remove pane-owned remote dictionaries and update all tab callers and the domain glossary.
- [x] **C2** Move real remote connection assembly and resource registration into RemoteConnectionRegistry and route UI and recovery through it.
- [x] **C3** Add operation-specific native Undo execution results, integrate local and accepted Undo handlers and remove global callback interception from their tests.
- [x] **C4** Make the approved Detour D artwork the sole bundled app icon and remove runtime icon selection, its settings and alternate asset bundling.
- [x] **C5** Prepare the approved 1.18.0 metadata and release workflow, refresh required public screenshots on Foundry and reconcile the maintained release documentation.
- [x] **C6** Review the complete change, reconcile qualification traceability and complete final verification and delivery of the Foundry-signed app.
- [x] **C7** Replace the seven public screenshots with native 2x Foundry captures. Stage a small set of real recent folders and search results so Quick Open shows complete rows without changing its approved layout. Preserve Foundry's visit history and restore the display setup after capture.
- [x] **C8** Add prioritized batches around the existing tests, reuse one build and run independent batches concurrently. Select Windows coverage only for affected functionality. Stream failures and record batch and case timings without removing tests or assertions.
- [x] **C9** Consolidate production sources, move generated root artifacts into ignored build storage and group maintained docs, assets and historical material. Repair package, build, release, qualification and documentation references.

## Testing

All executable checks, fixtures and probes run on Foundry. Use existing tests where they cover the contract. Add only the module-level state and completion cases required to prove the newly exposed interfaces. Update Tests/TEST_LOG.md after every run and this spec after every completed step.

- [x] **T1** (C1) Run PaneTabTests and PaneViewControllerTests, including connected and pending tab transfer, history, breadcrumbs, remote header drop and restored selection and expansion.
- [x] **T2** (C2) Run RemoteHostSessionTests, RemoteConnectionStateStoreTests, RemoteConnectionTeardownTests, RemoteSessionRegistryTests and RestoredRemoteConnectionTests, adding focused owned-assembly cases where existing coverage does not cross that interface.
- [x] **T3** (C2) Run RemoteHostSessionLiveTests/testUnixPersistentSessionNegotiatesAndListsAfterReconnect and testWindowsSessionNegotiatesAndListsAfterReconnect individually through the production registry assembly.
- [x] **T4** (C3) Run OperationUndoManagerTests, AcceptedUndoTests, RemoteTrashUndoTests and FileOperationQueueTests, including grouped completion, error propagation, observer independence, conflict restoration, Redo and tab-owned history.
- [x] **T5** (C3) Run WindowsRemoteLiveTests/testCopyMoveUploadConflictAndUndoOnExistingTarget and testTrashRestoreBestEffort individually using the operation-specific completion handle.
- [x] **T6** (C1, C2, C3, C4) Run guarded installed-smoke opening LOCAL_ROOT with UndoUITests/testTabScopedUndo, one repetition, and inspect its result.
- [x] **T7** (C1, C2, C3, C4) Run guarded installed-smoke opening LOCAL_ROOT with PreviewWindowUITests/testMarkdownPreviewAlsoOpensInTheDetoursWindow, one repetition, and inspect the captured app.
- [x] **T8** (C6, C8, C9) Run the prioritized core and macOS/Linux batches and required focused installed checks. Record live Windows results separately from the release decision, following Marco's revised priorities.
- [x] **T9** (C6) Run code-review against the review base, SwiftLint, documentation validation and the qualification matrix audit.
- [x] **T10** (C6) Verify the intact signed app on Foundry, install it on Enigma once and confirm the installed executable and signature.

- [x] **T11** (C4) Verify the sole Detour D icon in the built catalog and installed app on Foundry. Run PreferencesTests/testRowBandingIgnoresRetiredIconSetting and guarded activation LOCAL_ROOT with QuietProUITests/testAppIconHasNoPreference and QuietProCaptureTests/testCaptureAppIcons individually. Confirm Appearance has no picker, old saved choices are ignored and the Dock and Finder show the approved artwork.
- [x] **T12** (C5) Run ReleaseScriptTests and the existing guarded release captures individually, using opening LOCAL_ROOT with QuietProCaptureTests/testCaptureReleaseScenes, activation LINUX_TARGET with ReleaseQuickOpenCaptureTests/testCaptureRecentPlacesAndRemoteSearch, and activation LOCAL_ROOT with QuietProCaptureTests/testCaptureReleaseHostSuggestions. Include a two-page sample PDF in the release-scene capture to show the new native reader and thumbnails. Inspect the exported screenshots and current public assets, prove the universal release binary contains arm64 and x86_64 and record the concrete release requirements.
- [x] **T13** (C7) Repeat the three existing guarded release captures individually on the verified 2x display. Check original and final PNG dimensions, complete visible Quick Open rows, unchanged RGB values and corner-only alpha changes. Inspect all seven final images at native size and at README size, regenerate and inspect the guide, and verify history and display restoration.
- [x] **T14** (C7) Run FrecencyStoreTests/testLoadSaveRoundTrip to retain ordinary visit-history persistence. Validate the added widget fixture block in an owned scratch directory and compare its generated bytes with the staged sample files.
- [x] **T15** (C8, C9) Run Tests/Automation/test_test_batches.py on Foundry. Prove complete inventory assignment, Windows opt-in, independent concurrent execution, serialized shared resources, immediate failure reporting and failure propagation. Run the normal batches after source relocation and record their wall time beside the serial baseline.
- [x] **T16** (C9) Build through build.sh on Foundry. Run BuildCacheTests, ReleaseScriptTests and the non-Windows batches. Validate maintained links, assets, the guide and qualification census. Run the existing guarded Markdown preview case to prove launch after relocation.
- [x] **T17** (C8, C9) Run RemoteSessionRPCWorkerTests/testStalledOperationProgressStopsActualWorker and PtyProcessRunnerTests/testPromptTimeoutTerminatesAndReapsChild individually. Retain timeout and child-reaping assertions with short injected deadlines and unchanged production defaults. Verify app-only test manifest changes retain the helper cache.

## Delivery

- [x] **D1** After the approved main merge, cut 1.18.0 through the Foundry release flow. Verify the signed, notarized and stapled universal DMG and its app. Retain the local annotated tag and download before public publication.

## Build Log

- **C1 implementation** PaneTab now owns its remote destination and derives its saved target, title, path and reconnect state. Removed both pane-owned dictionaries and their manual transfer. Model navigation can retain state before a file-list view exists. Existing remote breadcrumb and transfer cases use the production transitions, and focused state cases cover view-free history, reconnect readiness and new tabs while connecting. Foundry verification is next.

- **C1 and T1** The signed Foundry build passed at a5e4a228 in 14.182 seconds. All 58 tab and pane cases passed with zero failures in 1.247 seconds, including the existing remote transfer, restore and drop contracts. SwiftLint and documentation lint passed.

- **Scope update** Marco requested Detour D as the only app icon and removal of icon selection. Release preparation includes new Foundry screenshots where required. Added C4 and C5 before final delivery.

- **C2 implementation** The registry now assembles both real transports and owns operation-provider registration and removal. UI connection and operation recovery use its saved-host lookup. Owner checks fence queued registration and removal against replacement. Existing live reconnect cases now call production assembly with private control directories and check provider binding, cached session identity and teardown.

- **C2, T2 and T3** The signed Foundry build passed at 25611a55. All 19 lifecycle cases passed, followed by the existing production Unix and Windows reconnect cases individually with zero failures. The live checks prove cached session identity, operation-provider registration and teardown alongside their original transport checks.

- **C3 implementation** Native Undo and Redo now publish a distinct execution result. Registered asynchronous reversals attach their task handles during the native command, while synchronous failure paths join the same result. Group completion drains every reversal before propagating failure. Existing accepted and Windows checks await that result without borrowing the queue observer. Local conflict restoration and Redo checks use the production manager.

- **T4** All 98 focused native Undo, accepted-operation, Trash and file-queue cases passed on Foundry at 9d11062c with zero failures. Grouped errors drain all work, tab results remain independent, synchronous Redo registration and observer callbacks retain their contracts.

- **C3 and T5** Both existing Windows reversal cases passed at 9d11062c through native execution results. Copy and move passed in 146.115 seconds and Trash in 32.174 seconds. Strengthened native failure and accepted-operation checks then passed all 16 cases at 96c03358. The final installed-app checks follow C4 so they exercise the sole-icon build too.

- **C4 implementation** The approved Detour D artwork now supplies the bundle icon with its existing native rendering settings. Removed the icon picker, saved icon choice, runtime replacement and switch-only diagnostics. Old saved values are ignored without changing other settings. Alternate artwork files remain historical references and are no longer bundled. README and guide branding use the same D artwork.

- **Windows verification correction** Recorded the required atticus-vm status/start rule in AGENTS.md. Repeated all three Windows cases after independently confirming the guest running and Foundry reaching DETOURS-WINDOWS at 10.10.1.24. Trash passed in 32.271 seconds, copy and move in 128.086 seconds and production reconnect in 11.498 seconds, all with zero failures or skips. Earlier runner output is retained with its missing VM-state check identified.

- **C4 proof so far** The signed sole-icon build passes. Removed one stale shared test-reset assignment found by compilation, then the focused preferences case passed. Inspected all six native appearance exports and verified the compiled catalog and signature. Corrected the preview CLI path using the selected Xcode and regenerated the 73-section guide on Foundry. Installed-app icon and navigation journeys follow.

- **T6** The guarded installed tab Undo case passed once at 8223f97b with one test, no failures, skips or runtime warnings. Its signed release build and UI test build passed, and the complete guarded run finished in 111.589 seconds.

- **T7** The guarded Markdown preview case passed once at 8223f97b with no failures, skips or runtime warnings. Inspected its retained rendered capture. Both prompt channels and cleanup passed with zero prompt events. The installed Appearance check also passed before and after relaunch with no icon picker.

- **C4, T11 and A6** The preferences case, no-picker relaunch case and six native appearance exports pass. First capture exposed that the guarded launcher uses its explicit build bundle while Finder showed a separate older installed app. Installed the current signed app through build.sh on Foundry, then repeated the capture and inspected the approved D in Finder and the running Dock. The repeated capture passed with zero failures, skips, warnings or prompt events and clean cleanup.

- **Release scope** Marco approved 1.18.0. The published GitHub download is still 1.16.0 while local development tags reach 1.17.4, so release notes need the pending public-facing changes across that range. Prepare metadata and assets on this branch. Tag creation and the release script require main, and the merge workflow requires explicit approval of this branch after its concrete result is verified.

- **C5 preparation** Prepared VERSION and the 1.18.0 changelog entry, including the unpublished 1.17 user-facing improvements. The existing release command selected native-only builds, confirmed by the current arm64-only artifact despite documented Intel support. Changed its call to the established universal option and added dual-architecture artifact proof to T12. Updated the release screenshot and branding requirements.

- **Release PDF capture** Extended the existing release-scene case with a two-page sample report using the established ASCII PDF fixture format. The capture checks the production PDF reader and thumbnail identifiers before retaining the image. This supplies visible evidence for the new 1.18.0 reader without adding a separate capture workflow.

- **C5 capture repair** The PDF fixture parses as two pages and its native report text and thumbnails render. PDFKit accessibility objects omit the view identifiers used by the first capture query. The capture now checks the report text and both thumbnail images. Temporary diagnostic output is removed before the final rerun.

- **C6 review repair** Restored the existing 60-second Windows Undo wait and five-second cancellation check around the new per-command execution result. The refactor had removed that bound. Repeat the two affected Windows cases before final verification.

- **C5 and T12** All seven release-script checks and all three existing guarded capture cases passed. The universal binary contains both architectures and passes signature checks. Replaced seven public screenshots with current Foundry captures, including the two-page PDF reader. The approved mask changes only corner alpha. The README and regenerated guide load all eight images without external requests or overflow at desktop and mobile widths.

- **T9** Reviewed requirements and conventions against 383656e4, including the production call paths and changed tests. Restored the missing Windows wait bound. No further defect was confirmed. SwiftLint, document lint, standalone guide validation and the qualification audit pass. The matrix covers all 102 capability rows and includes this spec. Windows reruns await atticus-vm authentication after macOS dismissed Touch ID.

- **Release note and approval** Marco approved the pending merge and local release work. Before publication, he requested a release note using writing-marco and writing-english. Rewrote the 1.18.0 entry around the PDF reader and user-visible changes since public 1.16.0. The draft passes the English checker without findings. Both release-note generators now use the same platform requirements without repeated promotional copy. Public publication remains separate.

- **Final focused checks** With atticus-vm confirming the guest running and Foundry reaching DETOURS-WINDOWS, the bounded Trash case passed in 31.789 seconds. Copy and move passed in 128.656 seconds. Both have zero failures or skips. The release-note build passed, all seven release-script checks passed again, and both existing generators produce the reviewed text. Every focused check is green before requesting T8 authorization.

- **Screenshot revision** Marco requested native 2x captures and cleaner framing after inspection found 1x images and partially visible Quick Open rows. Added C7 and T13 and reopened A7. The approved panel geometry remains unchanged. All staging and display changes stay on Foundry, with the original history and display configuration restored afterwards.

- **C7 preparation** The capture helper now checks native 2x PNG dimensions and retains the raw screenshot bytes. The existing Quick Open capture stages five recent folders through real navigation and checks that all five result rows fit. A release-capture-only command clears the in-memory visit list before those visits. A task wrapper preserves and restores the stored history. Five real widget files provide the live remote search scene. Foundry now reports 1920 by 1200 logical pixels and 3840 by 2400 rendered pixels on the temporary display.

- **C7 history preservation** Captures passed at native 2x with zero failures, skips, runtime warnings or prompt events and clean cleanup. The temporary wrapper restored visit history. Release captures now suppress stored-history writes directly, so their in-memory staging cannot overwrite saved visits. The existing full fixture generator includes the widget samples for future rebuilds. Repeat the affected live Quick Open capture with a before-and-after history comparison.

- **C7, T13 and T14** Replaced all seven public images with native 2x captures and inspected them at native pixel size and README size. Both Quick Open scenes show five complete rows. RGB values are unchanged and only corner alpha differs. The final live capture passed with stored history byte for byte unchanged. Ordinary history persistence passed in 0.017 seconds, and all five generated widget files match the live samples. The regenerated guide and README pass desktop and mobile checks. Restored Foundry's original display UUID and 1920 by 1080 1x mode, removed the task display and stopped the owned display and browser processes.

- **T9 screenshot follow-up** Reviewed the capture changes against the approved layout and history-preservation requirements. The history command is available only through the existing UI-test loop and release-capture environment. Normal persistence remains enabled. No further defect was confirmed. SwiftLint and documentation lint pass. Foundry confirms the generated guide is current and all 102 qualification rows pass at abafbf0e. Both checkouts are clean and aligned, and the seven committed PNG hashes match the inspected exports.

- **Scope update** Marco requested repository cleanup and faster testing before release. Routine verification runs macOS and Linux first, batches existing checks sensibly and uses safe parallel execution. Live Windows coverage becomes a separate selection. The legacy serial run continues as background evidence while this work proceeds and is not the template for further verification.

- **C8 implementation** Added normal and optional Windows profiles around the existing compiled tests, with bounded concurrency, per-batch timings and immediate failure reporting. Corrected Swift Testing's source-location filter and removed a terminal wrapper that stopped SSH children. The two affected provider checks now pass together in 2.551 seconds. The default profile excludes all 89 Windows-specific tests. Final timings follow the source relocation and shorter injected timeout checks.

- **C9 implementation** Consolidated all 787 production source files under src, moved signing metadata and the glossary into resources, and organized 50 documentation files and assets. Old generated root files are retained in ignored build storage. Added the documentation index and repaired package, build, qualification and release paths. Link validation passes all 72 local references. Source comparison found only the two timeout changes and two updated documentation comments.

- **C9 PTY repair** The focused timeout check stopped before spawning its child. Sampling found macOS ttyname blocked while scanning unrelated device entries. Use ptsname on the primary descriptor on macOS, following [Apple's libc source](https://github.com/apple-oss-distributions/Libc/blob/main/stdlib/grantpt.c). Linux retains its existing lookup. Repeat the failed timeout case and all process-support cases before the normal timing.

- **T17** The stalled-worker batch passed in 2.400 seconds and the PTY deadline batch passed in 0.426 seconds with timeout and child-reaping assertions retained. The cache contract passed in 1.184 seconds. A retained shell from the earlier wrapped run held a terminal open. Stopping it released all blocked processes without rebooting Foundry. Production deadlines remain 30 and 10 seconds.

- **C8 and T15** All 1532 non-Windows cases pass across retained and resumed batches. Core contributes 1406 cases, process support 21, Swift Testing 47, macOS/Linux 50 and Intel 8. Test execution took 189.475 seconds across both attempts, including the interrupted source-scan attempt, versus the earlier Windows-inclusive serial baseline of 1906.851 seconds. The repair changed only the source-scan path. Passing batches were retained, and all blocked processes are gone.

- **C9, T8 and T16** The relocated signed app passed the existing guarded Markdown preview case. It recorded one pass with no failures, skips, warnings or prompt events. Cleanup passed. Inspected its capture. Native release UUID is CF6337DB-A498-34C6-A304-C8B9B9628C8D. All 1532 non-Windows checks, 15 cache and release contracts, 13 runner checks and 72 local documentation links pass. The standalone guide is current and both public pages pass desktop and mobile inspection. Foundry history is restored byte for byte, both repository roots are clean of generated artifacts, and no task test process remains.

- **D1 and A8** The local 1.18.0 release completed on main at 232438a2 in 134.180 seconds. Apple accepted notarization and the ticket is stapled. Strict signatures, both architectures, checksum, version and local annotated tag pass. Gatekeeper accepts the download and its mounted app. The native UUID matches the final UI proof. Public publication was declined. Replaced Apple's deprecated image-creation command and verified its replacement against the same staging folder. The release artifact remains unchanged.

- **C6, A5 and T10** Installed the intact verified 1.18.0 app on Enigma and relaunched it once. Strict signature and executable hash checks pass, and the installed app remains running. The copied download and release note match Foundry and the approved text. The local annotated tag is retained on both Macs. Foundry history and display settings are restored, no task process remains, and temporary files are retained under the release evidence directory. The repository and documentation cleanup is complete. Public publication remains separate.
