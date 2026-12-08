# Detours Testing Runbook

## Authority

This is the canonical runbook for designing, selecting, running, and evaluating Detours tests. It governs the placement of coverage, interactive feedback loops, whole-app qualification, and separately authorized reliability exercises. When a qualification spec or matrix assigns repetition differently, this runbook controls the testing process while the capability contract remains authoritative about what behavior must be proved.

The qualification runner retains the older 100 in-process and 20 installed-app repetition machinery only for a separately scoped reliability exercise. Those campaign entry points are not blocking completion and remain suspended unless Marco explicitly authorizes the workflow groups, contexts, repetition count, and duration for that exercise.

All Detours builds, tests, runtime probes, UI automation and fixture setup run on Foundry. Enigma is the source checkout and receives the intact verified signed app once at the end of the work. Follow the machine and one-time job rules in `AGENTS.md`.

Start only the single failing test or a run named in the active spec. Broader runs require Marco's explicit approval through the question tool after every targeted test is green individually. The global broad-test guard enforces named filters; historical qualification authorizations below do not authorize a new full suite or whole-target run.

## Prioritized batches

Use the existing tests through `resources/scripts/test_batches.py`. The normal profile runs core behavior, process support, Swift Testing and macOS/Linux provider batches. Independent batches share one build and run concurrently, with two workers by default. Shared host work remains serial. The GUI-only classes stay on their existing guarded console route.

Windows-specific tests run only when a change affects Windows functionality. The Windows profile contains separate unit and live batches, including Windows methods from mixed classes. Documentation, icons, macOS-only behavior and source-file relocation do not require those batches.

Build once on Foundry, then select the checks named by the active spec. Broader selections still follow the approval rule above.

```bash
uv run --no-project python resources/scripts/test_batches.py build
uv run --no-project python resources/scripts/test_batches.py plan
uv run --no-project python resources/scripts/test_batches.py run --filter 'PaneTabTests|OperationUndoManagerTests'
```

The runner records the compiled source hash, streams failures and reports batch and case timings under `.build/test-batches`. Documentation-only commits reuse the compiled tests. A stale source hash requires another build. Empty selections and missing test results fail.

After a documentation or test-path repair, retain passing batches when production inputs are unchanged. Repeat the failed case, then finish the unrun coverage. Use the recorded case identifiers with the existing filter rather than replaying completed provider checks.

When the selection includes independent RAR fixture qualification, supply `DETOURS_RAR_REFERENCE_7ZZ` with the established full macOS 7-Zip 26.02 executable. The runner checks that required input before launching a batch. Windows fixtures are needed only for selected Windows checks.

XCTest batches use the compiled products directly because SwiftPM holds its build-directory lock throughout a test invocation. Swift Testing uses one filtered SwiftPM invocation. This retains the existing assertions and avoids several processes waiting on the same build lock. The execution options follow [SwiftPM's test command](https://github.com/swiftlang/swift-package-manager/blob/main/Sources/PackageManagerDocs/Documentation.docc/SwiftTest.md). Tests that share mutable state need isolation before they can run together, as [Swift's testing guidance](https://docs.swift.org/latest/documentation/testing/migratingfromxctest/) explains.

## Objective

Produce faster, more reliable, and more diagnostic feedback without weakening the capability contract. Blocking qualification test execution must remain at least ten times faster than the historical refresh workflow baseline.

The blocking qualification has a hard wall-clock budget of 180 seconds after one shared build. The historical baseline is at least 2,153 seconds on the same basis. The accepted final gate completed in 132 seconds, a 16.31x improvement; see `resources/docs/testing/260720-whole-app-stability-qualification-result.md`.

The redesign is accepted only when measured runtime is at or below the budget and known-defect replay proves that the smaller suite still detects the defects that the old repeated workflows found.

## External Basis

- The repository-wide testing standard requires a test pyramid, millisecond   unit tests, separately marked slow tests, and end-to-end coverage only where a   lower layer cannot prove the behavior. See   `~/dev/reference/standards/testing.md`.
- NIST reports that combinatorial testing has achieved fault detection equal to   exhaustive testing with 20x to 700x smaller test sets, and specifically   supports ordered event-sequence coverage:   <https://csrc.nist.gov/projects/automated-combinatorial-testing-for-software>.
- Google's testing guidance defines the desired feedback loop as fast,   reliable, and failure-isolating, recommends a 70/20/10 unit/integration/E2E   starting shape, and warns against end-to-end-heavy suites:   <https://testing.googleblog.com/2015/04/just-say-no-to-more-end-to-end-tests.html>.
- Martin Fowler's practical test-pyramid guidance says to push tests to the   lowest useful layer and avoid repeating lower-level conditions in expensive   higher-level tests:   <https://martinfowler.com/articles/practical-test-pyramid.html>.
- Apple recommends dependency control for fast, maintainable XCTest coverage,   and recommends test plans, timeouts, parallelization, and clear fault   localization for faster results:   <https://developer.apple.com/videos/play/wwdc2018/417/> and   <https://developer.apple.com/videos/play/wwdc2020/10221/>.

## Current Baseline

Baseline date: 2026-07-21. Source: recorded Foundry evidence in `Tests/TEST_LOG.md`, current runner dispatch in `resources/scripts/qualification-workflows.sh`, the current refresh tests, and captured Foundry build output from the qualification work. No new qualification test was launched to collect these values.

### Current structure

| Measure | Baseline |
| --- | ---: |
| Capability rows | 102 |
| Named workflow groups | 8 |
| In-process repetitions per workflow | 100 |
| Installed repetitions per applicable context | 20 |
| Refresh installed contexts | 7 |
| Refresh in-process condition waits per repetition | 14 |
| Poll interval | 25 ms |
| Default condition timeout | 30 s |

The refresh in-process test creates a real `NSWindow`, controller, filesystem scenario, Git repository, provider watches, and asynchronous refresh work for every repetition. The installed test repeats the full presentation journey for every cycle: fixture creation, navigation, expansion, watcher create/rename/ delete, filter, sort, hidden-file toggles, Git refresh, changed refresh, unchanged refresh, state assertions, sentinel validation, and cleanup.

### Recorded refresh timings

| Evidence | Repetitions | Time | Per cycle |
| --- | ---: | ---: | ---: |
| `refresh-full-e5c0c8b-1` | 100 in process | 414.782 s | 4.148 s |
| `refresh-in-process-100-dd8ae43-1` | 100 in process | 474.927 s | 4.749 s |
| `refresh-full-df42d3f-1` | 100 in process | 417.055 s | 4.171 s |
| Full-run median | 100 in process | 417.055 s | 4.171 s |
| `refresh-smb-jitter-20-acc3452-1` | 20 in process | 135.653 s | 6.783 s |
| `refresh-in-process-fixed-two-7faa720-1` | 2 in process | 12.571 s | 6.286 s |
| `refresh-local-tight-two-d6f5cf4-1` | 2 installed local | 24.8 s | 12.4 s |
| `refresh-linux-tight-two-d6f5cf4-1` | 2 installed Linux | 31.3 s | 15.65 s |

The three full in-process runs span 414.782 to 474.927 seconds. Their median, 417.055 seconds, is the baseline rather than the slowest observation.

The complete seven-context installed refresh layer has not completed. Its conservative lower bound uses the fastest optimized installed refresh cycle:

`7 contexts * 20 cycles * 12.4 seconds = 1,736 seconds`

This deliberately understates remote cost; the measured Linux cycle is 26% slower.

The resulting current refresh baseline is:

`417.055 + 1,736 = 2,153.055 seconds = 35 minutes 53 seconds`

Shared build and fixture-orchestration time are excluded from both the current and target figures. A recorded uncached release build took 57.64 seconds and a cached release build took approximately 0.30 seconds; build work must occur once per qualification, never once per context or repetition.

## Gate 1 Measured Proof

Gate 1 passed on Foundry on 2026-07-21 at commit `82db6ee73877e94bb7796dbd2d92157658a39866`, run ID `gate1-refresh-82db6ee-1`, seed 0. Timing starts after the shared build and fixture setup and ends after outside-root comparison and guarded cleanup.

| Layer | Tests | Wall time | Budget | Result |
| --- | ---: | ---: | ---: | --- |
| Historical iCloud and SMB access probes (superseded) | 2 | 14 s | 30 s | Pass |
| Pure behavior and known-defect replay | 2 | 2 s | 10 s | Pass |
| Mounted and live provider contracts | 7 | 53 s | 75 s | Pass |
| Representative installed-app XCUI | 1 | 15 s | 90 s | Pass |
| Complete blocking gate | 12 | 85 s | 180 s | Pass |

The measured speedup is 25.33x against the 2,153.055-second baseline. The run recorded zero failures, skips, expected failures, warnings, retries, leaked processes, leaked mounts, or outside-root entry changes. All four known defects passed deterministic replay, all seven provider roles exercised real listing or watcher boundaries, each of the three XCResults contains exactly one pass, and guarded cleanup passed.

Foundry presented macOS access dialogs during this work. The earlier probe result is retained only as baseline history; the prompt incident documented below proved that runner-side access probes and automatic handling are not safe. The prompt-free protected-provider policy supersedes that approach.

### Additional workflow timing evidence

The problem is not confined to refresh. Recorded installed timings include:

| Workflow evidence | Time |
| --- | ---: |
| Activation, 100 in-process cycles | 5.108 s |
| Activation, 20 Windows cycles | 219 s |
| Activation, 20 Linux cycles | 217 s |
| Activation, 20 Intel Mac cycles | 239 s |
| Activation, 20 local cycles | 248 s |
| Activation, 20 APFS cycles | 219 s |
| Activation, 20 iCloud cycles | 237 s |
| Activation, 20 SMB cycles | 59.7 s |
| Archive, 2 optimized installed cycles | 72 s |
| Transfer, 2 installed cycles | 28 s |
| Opening, 2 installed cycles | about 8 s of cycle work |

The seven recorded activation contexts alone total 1,438.7 seconds, or nearly 24 minutes, even though its 100-cycle in-process layer takes only 5.108 seconds. Repeating GUI journeys dominates campaign cost.

## Canonical Test Layers

### Layer 0: static and architecture checks

Purpose: reject structural violations before runtime work.

- Compilation and strict lint.
- Qualification matrix and filter ownership audits.
- Refresh-authority and destructive-path architecture checks.
- No fixtures, live providers, or GUI.

Interactive budget: 30 seconds when cached. A longer clean build is reported separately and reused by all later layers.

### Prompt-free protected-provider policy

Purpose: make a macOS consent dialog a mechanically detected run failure instead of an operator interruption.

- Qualification never runs `tccutil reset`. Apple documents that resetting protected-resource access causes the system to ask again; the matrix audit rejects any reset added to `qualification*.sh`.
- XCUI never receives an APFS, iCloud, or SMB root. Installed UI proof uses the guarded local root. Real APFS, iCloud, and SMB boundaries are proved by Layer 2 provider contracts, while live Linux, Intel Mac, and Windows UI paths keep the XCUI runner's root local.
- XCUI is also network-incapable: UI-test source may not launch `ssh`, `sftp`, `scp`, `curl`, or `nc`, instantiate `NWConnection`, or use `URLSession`. Remote fixture creation, mutation, Git setup, sentinel verification, and cleanup cross the guarded local control-file seam and execute inside the already-consented Detours app. The matrix audit rejects a runner-side network client before any test launches, and the live sentry cancels if a forbidden network helper appears as a runner child.
- XCTest interruption monitors and automatic `Allow` clicks are prohibited. They cannot protect a runner blocked in direct `FileManager` access because XCTest invokes interruption monitors only when an XCUI element interaction is blocked.
- Before fixture mounting, test work, or app launch, the runner starts two independent prompt channels and verifies both are ready and alive: the `tccd` unified-log stream and a CoreGraphics scan of on-screen `UserNotificationCenter` windows. The window scan uses no Apple Events, Accessibility, Screen Recording, screenshots, or UI automation, so checking for a dialog cannot create another consent request. No workflow function runs without both channels.
- A `display_prompt: called` event or any on-screen `UserNotificationCenter` window records the authoritative evidence, invokes the exact run's canonical `cancel` route, terminates the campaign parent, and proceeds through guarded cleanup. Either detector ending unexpectedly is also a fail-closed cancellation.
- The GUI parent independently scans XCResult staging continuously. A dialog owned by `com.apple.UserNotificationCenter` is an immediate failure; it is never deferred until test completion. XCTest's generic `Found N interrupting element` line is not sufficient because XCTest also emits it for ordinary Detours sheets and popovers; the owner line distinguishes an operating-system consent window from expected app UI.
- After cleanup, the runner queries the exact unified-log interval, scans all XCUI staging logs, and performs a final visible-window scan. A run can record zero prompt events only when all three channels are green.
- `qualification-foundry.sh cancel` is secret-free and never waits for Doppler or Touch ID. Cancellation must remain available when authentication is unavailable.

The sentry is a containment guard, not a prompt handler. A detected dialog is never clicked, retried, or converted into a pass.

On 2026-07-22 a local-network prompt from `DetoursUITests-Runner` exposed the single-channel design defect: the dialog was visibly owned by `UserNotificationCenter` and XCTest logged an interrupting element, but no `tccd display_prompt` line matched the guard predicate, so the old audit incorrectly wrote `prompt_events=0`. That result is invalid. Local-network consent and future non-TCC dialog paths are why visible-window detection, live XCUI interruption detection, and cross-channel post-run evidence are mandatory.

### Layer 1: pure behavior and state-transition tests

Purpose: own all deterministic state, edge cases, and high repetition.

- No `NSWindow`, AppKit process lifecycle, filesystem, network, iCloud, SMB,   SSH, PowerShell, watcher, polling, or sleep.
- Inputs are snapshots, actions, provider events, and timing values.
- Outputs include reconciliation plans, selection, expansion, filter and sort   results, hidden state, Git state, refresh/activity state, and redraw count.
- Use an explicit deterministic parameterized and pairwise case table rather   than repeated copies of one scenario; do not add a generic test generator.
- Hundreds or thousands of cases are acceptable only at this layer.

Blocking budget: 10 seconds.

#### Tests that need the logged-in session

A few tests exercise services that belong to the console user's login session rather than to the process. `NSPasteboard` is the one that matters: over SSH `NSPasteboard.general.setString` returns false and reads come back nil, so every clipboard test fails for a reason unrelated to the code under test. `ClipboardManagerTests` and `DroppablePathControlTests` are the current cases.

Run exactly those classes through `resources/scripts/gui-test.sh --filter '<class>|<class>'`, which submits `swift test` into the console user's launchd domain. Everything else keeps running over SSH with `swift test`.

Never widen that filter to the whole suite. The suite falls back to the real home directory when no session is saved, and enumerating it reaches TCC protected folders, so a full run in the session asks macOS for Desktop access under Xcode's identity. `gui-test.sh` carries the same sentry contract as the qualification runner: a consent prompt cancels that exact run and fails closed, and is never answered, dismissed, or waited out. Granting that access to silence the prompt is prohibited.

Both GUI launchers use explicit one-shot jobs with automatic restart disabled. The unit helper starts both independent detector channels before submitting work, supervises their health and requires a healthy shutdown acknowledgement and final zero-prompt audit before accepting success. Its evidence remains under `.build/qualification/gui-unit-<UUID>/`. `GUIJobLauncherTests` covers readiness, detector loss, completion failures and late visible evidence through the real shell entry points.

### Layer 2: provider contract tests

Purpose: prove that each real provider translates its boundary into the same production contract.

Applicable providers:

- local filesystem;
- APFS volume;
- iCloud/File Provider;
- SMB volume;
- Linux SSH/SFTP;
- Intel macOS SSH/SFTP;
- Windows SSH/SFTP/PowerShell.

Each provider proves only boundary behavior that a pure test cannot prove: initial listing, create/rename/delete/modify notification, unchanged refresh, timestamp delivery, watch setup/cancellation, disconnect/reconnect where applicable, cleanup, and outside-root integrity.

Independent contracts use isolated fixtures and may run concurrently after one build. They do not create windows or drive XCUI.

Blocking wall-clock budget: 75 seconds.

### Layer 3: installed-app XCUI boundary

Purpose: prove that production behavior is connected to visible and accessible UI controls.

- Run one complete local journey per workflow, not 20 copies.
- Never point the XCUI runner at APFS, iCloud, or SMB. Direct access from an ad-hoc rebuilt test runner has unstable TCC identity and can generate consent dialogs that no application UI handler can clear.
- Provider reachability belongs to Layer 2 and is not repeated through XCUI in   the default blocking gate.
- Do not repeat filter, sort, expansion, hidden-file, Git, focus, selection, or   generic provider wiring after the representative journey proves the UI   contract.
- Run a focused provider-specific XCUI boundary only when a changed UI adapter   cannot be proved by the local journey and that provider's Layer 2 contract.
- Reuse one build and the minimum safe app/session setup.
- Use immediate condition checks followed by bounded condition-based waits;   fixed sleeps are prohibited.
- Drag with `click(forDuration:thenDragTo:)`. On macOS 27 `press(forDuration:thenDragTo:)` posts no mouse events, so no drag begins, and a test asserting that a drop is refused passes without dragging.
- The fake remote (`DETOURS_UI_TEST_REMOTE`) lists through `UITestRemoteProvider` and sends renames and moves to the app's bundled helper, started locally with `--operation-home` inside the control folder so its operation records stay in the run root.

Blocking wall-clock budget: 140 seconds for the single eight-journey whole-app batch. A focused one-journey gate retains its 90-second ceiling.

### What the XCUI runner may and may not do

Xcode signs the generated `DetoursUITests-Runner.app` with the App Sandbox and a read-only file-system exception. Confirm it with `codesign -d --entitlements -` against the built runner. Three consequences follow, and they are not negotiable by choosing a different fixture location:

- The test process can read any path but can write only inside its own container. Fixture files, directories and control commands it needs on disk are created either by the harness before launch or by the app across the control-file seam.
- Control files live under the runner's container (`RUNNER_CONTROL_PARENT`). The app reads and writes them through its control directory, so a test that writes one into the fixture root works only where those two paths coincide, and fails under the qualification runner.
- Fixture roots live under `/Users/Shared`. The app writes them, the test process only reads them, and no per-user privacy category is involved.
- The app's preference domain is subject to the same rule, and this one is silent. A `defaults write com.detours.app ...` from a test lands in `~/Library/Containers/MAF.DetoursUITests.xctrunner/Data/Library/Preferences/com.detours.app.plist`; the app reads the real domain and never sees it, and no error is raised. A test that seeds its own saved state therefore proves nothing, and will keep passing while asserting against an app that started from defaults. Saved window frames and split layouts are planted by `seed_geometry_defaults` in `resources/scripts/qualification-workflows.sh`, which runs unsandboxed immediately before the run and picks the layout from the selected test. Anything else a test needs in that domain belongs there too.

Disabling the sandbox on the UI test target would lift the write restriction. It is rejected: re-signing the runner invalidates the Automation grant that TCC keys to its signature, and the next run raises the consent dialog that the sentry must cancel and that nobody may answer.

### Every test in the target runs under the runner

`qualification.sh installed-all LOCAL_ROOT` runs the whole XCUI target once under the same preflight, sentry, outside-root comparison and cleanup as the workflow campaigns.

The shared batch excludes only the five cases that need state seeded before launch: the three that require distinct saved preferences (oversized window, off-screen window, and unusable split frames), the sidebar eject check, for which the runner attaches the two screenshot demo disk images that `resources/scripts/screenshot-setup.sh` leaves in `~/Projects/Volumes` on Foundry and detaches them afterwards, and the accessibility capture, for which it turns on Increase Contrast, Differentiate Without Color, Reduce Motion and keyboard navigation and puts the recorded values back afterwards. After that batch passes, the runner executes each through the seeded single-case launcher, reusing the build and writing a separate result bundle for each. These cases remain part of whole-target qualification; they are not omitted from coverage. Tests requiring a live host or screenshot fixture can still skip in `LOCAL_ROOT`, so that run does not replace a required provider-specific check.

The full unit suite includes live Windows tests that need `detours-windows` (VM 707 on atticus) running. Supply `DETOURS_7ZIP_FIXTURE` with the Windows `7z.exe` and `7z.dll` extracted by `7zz e` from the official [7-Zip 26.02 x64 installer](https://github.com/ip7z/7zip/releases/download/26.02/7z2602-x64.exe). This is the verified RAR fixture matching the bundled SDK. The old 23.01 fixture lacks required RAR metadata. Do not substitute a newer release when running the established qualification.

The independent RAR fixture check also needs `DETOURS_RAR_REFERENCE_7ZZ` set to the full `7zz` executable from the official [7-Zip 26.02 macOS archive](https://github.com/ip7z/7zip/releases/download/26.02/7z2602-mac.tar.xz). Homebrew's executable lacks the RAR decompression codecs and cannot qualify this reference.

Run the unit suite and installed UI qualification sequentially. Installed cleanup rejects a remaining `xctest` process, including one from a concurrent unit run. The prompt guard explicitly stops its detectors before returning from live monitoring and clears its exit trap during cleanup.

This exists because for two weeks only the eight workflow tests ever ran under the guarded runner. The rest of the target kept passing under assumptions the runner does not hold, and nobody could see it: tests wrote fixtures directly, wrote control files into the fixture root, and reached the fixture root by opening one row in the home directory. A harness that covers a subset while reading as the qualification hides that rot. After changing the runner, roots or control seam, fix and prove affected cases individually, then request approval for whole-target qualification.

Supervision of a whole-target run is deliberately thin: xcodebuild reports per-test progress, the live scanners report a failure or a consent dialog the moment it appears, an elapsed line proves the run is not silent, and one absolute deadline bounds it. Counting per-iteration heartbeats belongs to the repetition campaigns that write them; applied to a whole-target run it once failed a run in which every test passed.

### Layer 4: separately authorized reliability exercise

Purpose: detect timing-dependent, resource-lifetime, and environmental failures that focused blocking tests cannot establish.

- Existing 20/100 repetition machinery moves here.
- It is never used to diagnose a code change interactively.
- It is non-blocking for focused development and runs only after the blocking   qualification is green.
- It stops on the first failure, preserves evidence, and does not retry into a   pass.
- Independent contexts are sharded where fixture and app isolation permit.

Marco removed the 12-hour soak from the current qualification on 2026-07-22. It is not a completion gate. The `soak` command fails closed, and any future long-running reliability exercise requires separate explicit authorization and a newly stated duration and scope.

## Coverage Model

`VolumeEjectionErrorTests` covers busy disks, space and permission failures, unknown reasons, recovery advice, localized system errors and capture of both command output streams. Its nine focused checks passed on Foundry on 8 December 2026. `VolumeEjectorTests` covers how Detours finds the disk behind a mounted disk image, which shares belong to a server and the alert text for one or several failed ejections. Its eight focused checks passed on Foundry on 8 December 2026. A separate guarded `QuickNavUITests/testArrowKeysMoveSelectedResult` check verified launch and keyboard navigation. See `Tests/TEST_LOG.md`.

`ServerOperationCrossVolumeTrashTests` exercises a real mounted filesystem on Foundry for remote Trash and restore, symbolic links, replacement recovery, shared sticky Trash and refusal of unsafe private storage. `ServerOperationTrashTests` and `ServerOperationBackupTests` retain home-Trash and saved-receipt compatibility coverage. `RemoteErrorMessagingTests`, `RemoteOperationPresentationTests` and `RemoteTrashExplainerTests` cover named failure reasons, uncertain outcomes and volume-specific help. These focused checks passed on 4 November 2026. The guarded `QualificationConnectionUITests/testRemoteFolderResultShowsRecordedDestinationAndUndo` run against wraith separately proved the visible saved-result and Undo controls, with its capture inspected and no prompts; it did not exercise a separate remote volume. See `Tests/TEST_LOG.md`.

`FileListResponderTests/testSelectedFileDestinationSurvivesEverySelectionOrigin` covers a single selected file's containing folder for local and remote destinations, including restored and operation-result selections. The existing remote paste test retains the automatic-folder restriction. `CopyDestinationUITests/testRepeatedCrossPaneCopyUsesSelectedFileParent` proves two successive F5 copies into an expanded folder in the installed app. `DiskImageDropTests/testReadOnlyImageApplicationsLinkCopiesWithoutRemovingSource` mounts a read-only image on Foundry, resolves its Applications link, checks the copy decision and copies through the real queue while preserving source bytes. All four focused checks and the installed check passed on 22 October 2026; the native capture, zero-prompt audit and cleanup are recorded in `Tests/TEST_LOG.md`.

`DetoursPDFPreviewTests` covers scalable annotation content, preserved rotation and page boxes, external links, page selection, keyboard focus, the initial first-page position, document replacement and unchanged source bytes. `FileListResponderTests/testPDFUsesDetoursViewerWithPageThumbnails` covers PDF routing. The focused checks passed on Foundry on 5 November 2026; the reported signature and note were also inspected in the installed reader at enlarged scale with the second thumbnail selected.

The 7 November 2026 Foundry checks extend this coverage to lazy page preparation, reuse of recent documents and drawn reader views, retention across text previews, release on close, eviction and invalidation after edits or replacement. `DetoursScannedPDFPageTests` covers full-resolution scan reuse, searchable text and geometry, colour and crop fidelity, and fallback to PDFKit for other content. All 19 focused PDF checks passed at `985091f0`.

The guarded `RarInteractiveUITests/testInteractiveSession` run `rar-manual-pdf-reuse-final-261107` used native keys to switch between the reported scan, a second PDF and Markdown. The first return captures showed the correct page content at 0.376–0.444 seconds, including key dispatch and screenshot capture. The cold opening capture showed content at 0.770 seconds. These are observed capture times for those documents, not a general opening-time guarantee. All first return frames were inspected, with zero prompt events and successful cleanup. Direct preparation timings are recorded separately in `Tests/TEST_LOG.md` and do not measure visible content.

`RealRemoteFileOperationsUITests/testRemoteQuickLookArrowsCrossPDFAndMarkdownPreviews` uses native Up and Down keys to navigate between remote PDFs and Markdown. It checks selection and preview content, checks the shared window frame across viewer changes, and moves both viewers before checking the handoff again. The 5 November 2026 Foundry run passed with the native PDF reader, inspected captures and no prompt events; see `Tests/TEST_LOG.md`.

`ApplicationTerminationTests` covers asynchronous quit cleanup, one termination reply, the deadline, Finder script compilation, skipping Finder when no windows were opened, and stopping a stalled child. `RemoteConnectionTeardownTests` covers connection teardown. `RealRemoteFileOperationsUITests/testQuitWithRemoteConnectionCompletesWithoutTimeout` is the installed boundary: the recorded 2026-10-16 Foundry run quit in 0.317 seconds from a populated, idle remote home listing with one active watch. That is one measured run, not an endurance or general latency guarantee.

`QuickNavUITests/testArrowKeysMoveSelectedResult` drives native XCUITest Up and Down keys and asserts the selected result's path changes and returns while the query stays unchanged. Its capture shows the second row selected after Down. `QuickNavController` checks only Command, Control, Option and Shift when deciding whether a key is modified; arrow-key metadata must not block navigation. The earlier process-posted arrow checks never reached the panel monitor and are not verification evidence. See the 2026-10-15 entries in `Tests/TEST_LOG.md`.

Remote change recovery is covered by `ServerWatchRecoveryTests` for missed events, in-place edits, directory replacement and shared subscriptions, and `RemoteRefreshRecoveryTests` for disappearance, reconnect reloads, automatic retries and error layout. `RefreshAuthorityRemoteRenameUITests/testRefreshErrorIsReadableAboveListingAndRetryRecovers` is the focused installed boundary: repeated injected failures prove the compact banner and Retry control, then a watcher-triggered rename proves recovery without manual refresh. The fake provider consumes its failure request from the runner control directory, not the fixture root.

`RemoteGitStatusTests/testUnchangedRemoteListingClearsModifiedBadge` proves that an unchanged remote listing still clears a stale modified marker without replacing the row. `RemoteGitStatusTests/testDirectorySnapshotsDoNotRetainOverlappingStatuses` proves that each directory owns only its immediate children's statuses, preserves sibling results and excludes other hosts. `QualificationRefreshUITests/testRefreshStateRemainsCoherentAcrossExternalChanges` covers modified-to-clean Git status in an expanded folder through the installed app and retains a clean-state screenshot. All three checks passed on Foundry on 3 November 2026; the installed check used devtest, preserved selection and expansion, and recorded zero prompt events. See `Tests/TEST_LOG.md`.

`GitStatusTests/testGitStatusRefreshKeepsSymlinkAndTargetBadgesSeparate` refreshes a real local repository with a staged file and an untracked symbolic link to it. The two rows keep their own marks when shown through a linked parent directory. The check passed on Foundry on 28 November 2026. See `Tests/TEST_LOG.md`.

`RestoredRemoteConnectionTests` proves that a restored tab keeps its connection alive beyond the idle deadline and releases that ownership on close. `QualificationRefreshUITests/testRefreshProviderBoundary` verifies external creation through the real provider watcher before manual refresh and retains a screenshot of that state. `BuildCacheTests` covers selection of the current build's executable and inclusion of all three seeded geometry cases in whole-target qualification.

`RemoteIntegrationTests/testRepeatedGitRefreshReleasesHelperDescriptors` checks the Linux helper's process cleanup on one persistent SSH connection. After one warm-up Git refresh, it counts `/proc/self/fd`, runs 32 more Git refreshes, allows at most two additional handles, and verifies that the repository can still be listed. The unfixed helper grew from 20 to 84 handles; the fixed helper passes the same assertion. Foundry verification on 2026-09-24 also passed the Git checks, full SSH suite and installed Linux refresh check; 14 Windows live cases skipped because their host was unreachable. See `Tests/TEST_LOG.md` for results. This proves the reproduced leak is caught and fixed, not multi-day endurance or cleanup of a child that ignores termination.

The capability matrix remains the contract for what must be proved. The test layer is chosen separately from the capability.

For refresh, the combination model includes:

- provider;
- manual or watcher trigger;
- create, rename, delete, modify, or no-op event;
- expanded or collapsed branch;
- filter absent, matching, or excluding;
- ascending or descending sort;
- hidden files shown or concealed;
- selection present, deleted, or replaced;
- Git unchanged or modified;
- foreground or idle-background pane.

Layer 1 uses deterministic pairwise coverage across these dimensions plus explicit higher-order cases for known interactions. Layer 2 applies the provider dimension to its real boundary. Layer 3 proves the UI wiring once and provider reachability once. A matrix row passes only when its assigned checks pass; no manual assertion, skip, retry, warning, or log-only claim counts.

Layer 3's provider reachability claim is composed from the Layer 2 real-provider contract and the single installed-app wiring journey. It does not require the same installed journey to be relaunched with seven environment values.

## Execution Safety

Qualification orchestration is shell-only. The audit rejects Python and Ansible entry points in `qualification*.sh`, and UUID generation requires macOS `uuidgen`. This prevents the reported macOS failure mode where a Python multiprocessing child entered `_scproxy` and CoreFoundation after `fork()` but before `exec()`, causing Objective-C fork-safety termination and visible crash reports. Do not suppress that protection with `OBJC_DISABLE_INITIALIZE_FORK_SAFETY`; remove the Python fork path instead.

Credential-bearing Foundry launches require `resources/scripts/qualification-foundry.sh --warm-doppler` first. A successful warm-up writes a non-secret, one-use timestamp marker with a 60-second safety margin inside the fixed 15-minute Doppler cache window. The launch consumes that marker before fetching the secret and fails immediately when the marker is missing or stale. It never probes the token cache and never starts an implicit Touch ID flow.

Blocking GUI work receives an absolute layer deadline. The runner removes the scoped launchd job when that deadline is reached, then executes guarded campaign cleanup. A budget is a stop condition, not a measurement made after an unbounded command eventually returns.

Every Foundry GUI campaign must prove that the expected user owns an unlocked console before reset, build, fixture creation, or XCUI launch. The campaign holds display-idle and user-active assertions for its process lifetime so a long in-process layer cannot leave the subsequent XCUI layer behind a lock screen. A locked console is an environment-preflight failure, never an XCUI retry.

## Operator-directed RAR exploration

`RarInteractiveUITests/testInteractiveSession` is an opt-in interactive bridge, selected through guarded `installed-smoke archive` with a run ID beginning `rar-manual-`. It accepts one numbered `manual-N.json` command at a time in the runner's existing control directory. Each action saves a screenshot, accessibility tree and completion record there, with screenshots also retained in XCResult. The operator inspects each result before choosing the next UI action. This is exploratory evidence, not an automated RAR correctness assertion.

The bridge supports visible element clicks, typing, keyboard shortcuts and menus, plus the existing guarded fixture and pane-state commands. It does not launch network clients or answer operating-system prompts. The ordinary runner sentries and cleanup stay active. Send `finish` to end the session; absence of the next command for three minutes or a session lasting 25 minutes fails the run.

Before remote fixture cleanup, navigate both panes outside the owned scenario and inspect the settled listing. Windows refuses to move an ancestor of a directory with an active filesystem watcher. Leaving the scenario retires the current watch, but an interrupted installed-app session can leave an older watcher alive. Identify its Detours command and exact process start time before retiring a task-owned orphan; never kill unrelated PowerShell processes. Then retry ordinary Trash cleanup and compare the home listing with its baseline.

## Failure Protocol

1. Stop the first failing broad gate. Never rerun it immediately.
2. Preserve the exact seed, context, state, filesystem delta, log, and cleanup    result.
3. Reduce the failure to the lowest layer that can reproduce the behavior.
4. Add a deterministic regression that fails for the defect.
5. Fix the defect and pass that focused regression.
6. Run the affected provider contract if the failure crossed a provider boundary.
7. Run one affected XCUI boundary check only if UI wiring was involved.
8. Run the three-minute blocking qualification once after the workstream is stable, only when the active spec names it or Marco explicitly approves it.
9. Leave repetition to a separately authorized reliability exercise.

A single installed-app regression may be selected with `qualification-foundry.sh installed-smoke <group> <context> --smoke-repetitions 1 --test-filter <Class/testMethod> ...`. The filter accepts one XCTest class/method identifier, still performs the normal preflight, fixture, result-bundle, outside-root, and cleanup checks, and is never a reason to replay the full workflow during diagnosis. Repetition markers are checked only when the filter is the group's own workflow test, because only that test writes them; a substituted filter is proved by its result bundle, and the runner records that the marker check did not apply.

A focused feedback step must not take a minute. If a selected check approaches 30–60 seconds, reduce it further or move it to the provider layer or a separately authorized reliability exercise. Output must stream while longer approved work is active.

### Failure visibility is a design gate

The primary purpose of test-runner output is to expose a failure at the earliest moment the harness can know about it. A runner that line-buffers, captures, or withholds its only actionable log until test completion is invalid, even if it eventually produces a complete report. Do not approve, repeat, or build further qualification work on that design. Add an independent live failure channel first.

Before any repeated or longer-running test is authorized, demonstrate all of the following with a deliberately failing probe:

1. The parent reports the failing workflow, context, iteration, and assertion while the test process is still running.
2. The parent terminates that exact test process and its descendants immediately; no later iterations execute.
3. A separate flushed progress channel reports successful progress at least every 30 seconds and is not derived from completion-buffered XCTest output.
4. Silence, malformed progress, loss of the diagnostic source, or result-finalization overrun is itself a hard failure with a bounded deadline.
5. The preserved result bundle and logs remain post-run evidence, but they are never the first place an operator learns that the run failed.

This probe is a prerequisite for repetition, not another qualification loop. If the live channel cannot be demonstrated, run only one focused case while repairing the harness.

Run that prerequisite on Foundry with `qualification-foundry.sh visibility-probe --commit <sha> --run-id <id>`. It uses a synthetic two-iteration GUI job: iteration one emits a real parent-observed heartbeat and then a deliberate XCTest-shaped assertion in the live result staging area; iteration two is a delayed canary that must never execute. The command passes only when the assertion is reported within eight seconds, the launchd job and its recorded descendant are gone, the canary is absent, cleanup is green, and the prompt audit records zero dialogs.

Repeated tests must be fail-fast and observable by construction. Their purpose is to reveal and localize a defect quickly, not merely to produce a result after a long loop. No repeated workflow may be opaque between XCTest start and completion, buffer all useful output until the group ends, or defer an iteration failure behind later work. Each failure is emitted immediately with its workflow, iteration, context, and replay seed; successful work emits a flushed heartbeat often enough that approved repetition is never silent for more than 30 seconds.

In-process campaigns currently meet that contract by disabling XCTest continuation after failure and writing a flushed evidence heartbeat after iteration 1, every third completed iteration, and the final iteration, naming the workflow, completed/total count, and replay seed. The parent shell—not `swift test`'s captured stdout—streams and validates that file and cancels the exact descendant tree after 30 seconds without progress. Installed workflows are supervised more coarsely: the parent prints a checked `qualification-progress phase=running elapsed=Ns` line every 60 seconds and the run's blocking deadline is the termination authority; the 30-second silence watchdog applies to in-process campaigns only. The controller also watches the live XCResult diagnostic staging files and reports an XCTest assertion as soon as it appears, without waiting for Xcode attachment finalization. Any new repeated design must define and verify its progress signal, maximum silence interval, per-iteration failure surface, and descendant-killing deadline before its repetition count is authorized. If a heartbeat stops while the process remains alive, the silence watchdog fails the run and the absolute deadline remains a second termination authority; never infer progress from an unchanged log, watch an app that is not exposing checked progress, or restart the same broad loop to investigate it.

## Known-Defect Replay

The replacement suite must deterministically detect these defects found by the current qualification work:

1. A second cycle inherits descending sort and a blind header click produces    ascending order.
2. SMB omits `contentModificationDate` and listing ingestion invents the    current time.
3. Consecutive SMB listings differ by 8.5 ms and cause a false redraw.
4. An unchanged refresh changes listing mutation count.

Replay uses injected snapshots and boundary values. It must not revert production code, repeatedly exercise a live SMB share, or depend on a rare timing window.

The old blocking gate is not retired until every known defect is caught by the replacement and the replacement passes with the fixes present.

## Timing Acceptance

Timing begins after the shared build and ends after cleanup/evidence validation. The runner records layer, context, case count, test time, setup time, cleanup time, and wall time.

| Layer | Maximum wall time |
| --- | ---: |
| Prompt sentry readiness and post-run audit | 5 s |
| Pure behavior/state | 10 s |
| Provider contracts | 75 s |
| Installed XCUI boundary | 140 s |
| Runner/evidence allowance | 20 s |
| Total | 180 s |

The per-layer values are fail-closed cancellation ceilings, not an additive time allocation. The independently measured end-to-end total remains authoritative and must not exceed 180 seconds.

Acceptance requires all of the following:

- total blocking test time is at most 180 seconds;
- the improvement over the 2,153.055-second baseline is at least 10x;
- all four known defects are detected by replay;
- all 102 capability rows retain an automated owner;
- every applicable provider boundary is exercised;
- every test and fixture runs on Foundry or its designated remote target;
- prompt detection and cleanup remain fail-closed;
- no warning, skip, retry-derived pass, leaked process, leaked watch, leaked   mount, or outside-root change remains.

If the replacement exceeds the budget or misses a known defect, it is rejected and must be redesigned before qualification resumes.

## Authorization Gates

### Gate 0: runbook and baseline

Authorized on 2026-07-21. This document and the read-only baseline inventory are the only authorized work. No new test, runner, fixture, qualification run, or product change is included.

### Gate 1: implementation and proof

Authorized by Marco on 2026-07-21. Scope:

- implement the layered coverage and pairwise refresh cases;
- implement known-defect replay;
- implement timing records and the 180-second fail gate;
- retain repetition only behind explicit campaign authorization;
- verify the replacement on Foundry against one synchronized commit.

### Gate 2: resume whole-app qualification

Authorized by Marco on 2026-07-22 after Gate 1 reported measured runtime, known-defect sensitivity, capability ownership, provider coverage, and cleanup results. This authorizes the bounded whole-app blocking qualification and final evidence work. It does not authorize Layer 4 repetition; that requires a separately stated scope and duration. The 12-hour soak is not part of this gate.

Every campaign must establish the independent prompt sentry after the shared build and before fixture mounting, test work, or app launch. Sentry readiness failure stops the campaign before behavioral work. The bounded `blocking`/`run` commands need no separate repetition authorization, but still require the current test-selection approval stated under Authority. Legacy repetition commands retain the one-invocation authorization guard and are not used for completion.

Each 100-cycle in-process workflow has a 600-second absolute deadline enforced by the same descendant-aware watchdog as Gate 1. Installed contexts share the run's blocking deadline (2400 seconds by default across all installed contexts) and keep the exact launchd cancellation record. The external `cancel` route terminates either active form before guarded campaign cleanup; interrupting the launcher must not leave XCTest descendants, mounts, or fixture roots behind.

### Prompt incident that established this policy

On 2026-07-21 Foundry's unified log recorded the signed Detours app receiving user-consented network-volume access at 09:11:08. At 09:11:10 the separately signed, ad-hoc `MAF.DetoursUITests.xctrunner` requested `kTCCServiceSystemPolicyNetworkVolumes`, received an unknown result, and `tccd` emitted `display_prompt: called`. The runner was blocked in direct `FileManager` access, so the registered XCUI interruption monitor never ran; the dialog remained until an operator response at 09:24:43. This evidence is why protected-volume XCUI and automatic prompt acceptance are prohibited rather than treated as timing problems.
