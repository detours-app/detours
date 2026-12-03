# December code audit repairs

## Meta

- Status: In progress
- Branch: fix/code-audit-repairs
- Review base: 663e4665
- Source report: resources/docs/261202-audit-code.html

## Business

### The idea

Detours handles the thirteen audited failure cases safely, and its verification tools report failures reliably.

### What it's for

Marco can restore and move files, move remote tabs, view Git badges and preview documents without the audited wrong destinations, missing content or crashes.

### How it works

- Marco undoes and redoes a deletion after a naming conflict and the competing file stays untouched.
- Marco restores a symbolic link from Trash and gets the original link back.
- Marco moves a remote tab between panes and its connection returns after restarting.
- Marco drops a file onto a remote tab and the file reaches that remote folder.
- Marco opens a large text file and sees the beginning and end without loading the complete file.
- Marco previews a damaged Office document and Detours falls back safely.
- Marco extracts a supplied remote archive and its files have ordinary access permissions.
- A verification run ends once and fails if its consent detector stops.

### Acceptance Criteria

- [x] **A1** Conflict restoration and Redo preserve the competing file, and symbolic-link restoration succeeds.
- [x] **A2** Remote tab transfers retain their connection state and remote header drops reach the intended remote folder.
- [x] **A3** Large Git results finish and subsequent badge requests remain responsive.
- [x] **A4** Large text previews use bounded excerpts and all excerpt pages remain accessible.
- [x] **A5** Malformed Office offsets, spreadsheet coordinates and date values are rejected without terminating Detours.
- [x] **A6** Extracted untrusted archives cannot grant another account the extracting account's identity.
- [x] **A7** One-time verification jobs run once and cancel if consent monitoring becomes unavailable.
- [ ] **A8** The repaired app opens successfully on Foundry and the verified signed copy is installed on Enigma.
- [x] **A9** The audit report records the repair and verification of all thirteen findings.
- [x] **A10** A journal tied to a different account refuses the connection immediately without repeated attempts.
- [x] **A11** ZIP files retain source modification times when files from winter and summer are extracted.

### Out of scope

New features, visual redesign, releases and unrelated refactors.

## Technical

### Approach

Repair CODE-01 through CODE-13 from the source report. Preserve existing public behaviours and graceful preview fallback.

Update each report entry immediately after its repair or verification result. A committed repair stays in progress until its relevant Foundry check passes. Record any further correction in that entry before continuing.

For CODE-12 and CODE-13, replace launchctl submit with explicit one-shot jobs using RunAtLoad true and KeepAlive false. Reuse shared plist creation and the existing independent prompt lifecycle for qualification and GUI unit tests. Start detection before work, supervise both channels and inspect final evidence. Cancellation targets the exact job. Keep command arguments structured and logs intact.

For CODE-01 and CODE-04, return actual restored URLs from restoreFromTrashSync, use them for Redo and result announcements, and inspect Trash entries without following symlinks. Cover fast and queued local deletion.

For CODE-02, move pane-owned host and pending reconnect records with the PaneTab before destination selection. For CODE-03, use Location destinations and the existing provider-aware drop resolver so remote tab headers never use their retained local URL. For CODE-05, drain Git output while its process runs and bound process completion using existing process utilities.

For CODE-08, strip setuid and setgid from archive-derived modes at the extraction boundary while retaining trusted copy metadata behaviour. Exercise accepted extraction through its existing service.

For C4, convert each UTC file timestamp to its historical local time when producing Unix ZIP DOS metadata. Keep the existing DOS rounding and range handling and retain precise UTC extra fields.

For CODE-06, use bounded FileHandle reads for rich input and first/final excerpts, with encoding-aware UTF-16 boundaries and cooperative cancellation. For CODE-07, publish fallback chunks through the normal document-writing path. For CODE-09, use exact integer conversions and subtraction-based bounds checks throughout ZIP64 parsing. For CODE-10, validate full cell references and apply coordinate and total-cell budgets before dense allocation or header construction. For CODE-11, bound finite date serials before exact conversion and preserve invalid values or reject cleanly.

All source edits and commits occur on Enigma. Push the repair branch to origin and synchronize Foundry through a clean ff-only pull before executing checks. Every build uses resources/scripts/build.sh on Foundry. Install the intact verified signed bundle on Enigma once at completion.

### Approach Validation

The source audit traced every candidate through callers and existing tests and independently scored each. Repairs follow those established contracts. Apple's [launchd guide](https://developer.apple.com/library/archive/documentation/MacOSX/Conceptual/BPSystemStartup/Chapters/CreatingLaunchdJobs.html) confirms explicit job configuration. Apple's [bounded file read](https://developer.apple.com/documentation/foundation/filehandle/read(uptocount:)) and [exact numeric conversion](https://developer.apple.com/documentation/swift/int/init(exactly:)-77kq8) provide the required failure boundaries. Existing Linux permission documentation in the audit establishes the archive metadata effect. User-feedback research does not add useful evidence to these specific reproducible defects.

The UI brief follows the existing native drag feedback and preview presentation. Reuse existing destination resolution, modifier rules, fallback messages and colours. No new control, layout or preference is introduced.

Microsoft's [file-time documentation](https://learn.microsoft.com/en-us/windows/win32/sysinfo/file-times) states that FileTimeToLocalFileTime uses current daylight-saving settings. Apple's [localtime documentation](https://developer.apple.com/library/archive/documentation/System/Conceptual/ManPages_iPhoneOS/man3/localtime.3.html) describes conversion for a specified instant and the reentrant localtime_r variant. The Unix ZIP conversion must use the file's own instant rather than the current offset.

Security review follows the code-quality-reviewer brief. Validate untrusted values before allocation, arithmetic or permission application. Keep containment, host trust and account identity contracts intact. Test strategy follows the test-engineer brief with small failing regressions and real temporary files only where the filesystem contract requires them.

### Risks

Changing restoration and remote-drop routing can affect the selected Undo manager and refresh destinations. Focused regressions check the actual destination and competing contents. Parser limits must not reject ordinary sparse sheets or supported dates. Boundary and existing valid-document cases cover those behaviours.

### Implementation Plan

- [x] **C1** Repair all thirteen findings across the GUI launchers, file operations, remote tabs, Git, extraction and previews, with independent code areas implemented together.
- [ ] **C2** Reconcile the audit report and maintained behaviour docs, review the complete change and deliver the verified signed app.
- [x] **C3** Return the existing typed incompatible-account reply when journal construction rejects its saved identity, preserving every identity check.
- [x] **C4** Preserve historical daylight-saving offsets when creating ZIP DOS timestamps on Unix.
- [x] **C5** Correct the Windows live Undo failure found during T13, preserving restored-content, source and conflict assertions and awaiting completion before later mutations or fixture teardown.
- [x] **C6** Align the Windows live unwatch assertion with the established five-second worker shutdown contract, retaining the replacement-watch assertions.

## Testing

All executable checks run on Foundry. Add regressions next to existing tests and run the smallest named method during diagnosis. Record every run in Tests/TEST_LOG.md immediately. A pre-repair probe must not launch unsafe GUI work or deliberately strand a subprocess. Use bounded child isolation where a malformed input would terminate a test process.

- [x] **T1** (C1) GUIJobLauncherTests proves one-shot configuration, preserved arguments and failure logs, detector readiness, detector-loss cancellation and final evidence rejection.
- [x] **T2** (C1) Run the repaired gui-test entry point with ClipboardManagerTests and DroppablePathControlTests only.
- [x] **T3** (C1) FileOperationQueueTests covers conflict Undo then Redo in both local paths and relative-link Undo without following its target.
- [x] **T4** (C1) PaneViewControllerTests covers connected and pending remote-tab transfer and a local file dropped on a remote header through its real delegate.
- [x] **T5** (C1) GitStatusTests covers output larger than a pipe and completion of a following request with bounded cleanup.
- [x] **T6** (C1) ServerOperationExtractionTests covers published archive permission sanitization and ordinary permission preservation.
- [x] **T7** (C1) DetoursPreviewGeneratorTests covers bounded large UTF-8 and UTF-16 excerpts and all long-fallback chunks including the final marker.
- [x] **T8** (C1) DetoursOfficeArchiveTests covers oversized ZIP64 locator, directory and member metadata with clean rejection.
- [x] **T9** (C1) DetoursExcelWorkbookTests covers invalid and oversized coordinates, total-cell budget and excessive or nonfinite date serials alongside normal sparse sheets and dates.
- [x] **T10** (C1) Run the named affected classes after their focused regressions pass, SwiftLint and the signed Foundry build.
- [x] **T11** (C1) Run PreviewWindowUITests/testMarkdownPreviewAlsoOpensInTheDetoursWindow through guarded installed-smoke opening with one repetition and inspect its captured result.
- [ ] **T12** (C2) Run code-review against the review base, verify every report resolution, inspect the updated HTML and confirm the single Enigma installation opens successfully.
- [x] **T13** (C2) Run the approved full unit suite over SSH on Foundry with the live Windows target available and both Windows 7-Zip and full macOS RAR-reference fixtures supplied. Exclude only ClipboardManagerTests and DroppablePathControlTests, already proven through their required GUI launcher under T2.
- [x] **T14** (C3) ServerOperationHomeTests rejects an owned temporary journal with a different saved account through the typed incompatible-account reply. Reproduce the raw error first, then pass the regression and the failed live Unix reconnect check.
- [x] **T15** (C4) Reproduce ServerOperationArchiveTests/testAcceptedArchivePreparesPrivatelyAndCommitsOnceWithoutPersistingPassword with format context and testZIPTimestampRoundTripsAcrossWinterAndSummerDates. Pass both checks after the historical-time correction, preserving exact extracted timestamps, UTC extra fields and existing archive behaviour.
- [x] **T16** (C5) Diagnose and rerun WindowsRemoteLiveTests/testCopyMoveUploadConflictAndUndoOnExistingTarget on Foundry. Prove the failing asynchronous transition through the existing test and queue contract before completing the final full suite.
- [x] **T17** (C5) Run the failed WindowsRemoteLiveTests/testTrashRestoreBestEffort individually after applying the same Undo completion contract.
- [x] **T18** (C6) Run the failed WindowsRemoteLiveTests/testUnwatchCancelsIdleReadAndNextWatchAcceptsWork individually against the two-second graceful exit plus three-second termination contract in the completed reliability spec.

Marco explicitly approved the full suite on 2 December after the targeted checks passed. He started the Windows VM before the run, and Foundry confirmed SSH access to Windows, Linux and the Intel Mac target. The official 7-Zip 23.01 fixture installer matched the previously recorded hash.

## Build Log

- **C1** All thirteen repairs are implemented. Pre-repair checks reproduced thirteen benign cases and the launcher defect, then independent review added Git ordering and consent-shutdown corrections. Every finding is updated immediately with its current evidence.
- **T1** Six launcher and detector-lifecycle checks passed on Foundry at 767ea958. Native GUI execution remains under T2.
- **T2** The actual one-shot GUI launcher passed nineteen clipboard and path-control tests at 599b4730. Both channels, shutdown acknowledgement and final audits passed with zero prompt events.
- **T3** Both conflict Redo paths, partial restoration and both link-entry cases passed on Foundry at 767ea958.
- **T4** Connected and pending remote tabs passed at 767ea958. The real remote header drop passed at 25512830 after its async test stopped blocking the main actor.
- **T5** Eight focused Git methods passed on Foundry at 599b4730. The large-output case completed in 1.085 seconds and all deterministic invalidation, overlap and cancellation cases passed.
- **T6** Accepted extraction removed privilege bits and retained ordinary permissions on Foundry at 767ea958. The signed helper rebuild also passed its 128 mandatory Linux checks.
- **T7** Six bounded-input and encoding cases and the complete fallback-chunk case passed on Foundry at 767ea958. A sparse gigabyte input required only its bounded excerpts.
- **T8** All sixteen Office archive cases passed on Foundry at 767ea958, including oversized and valid ZIP64 metadata.
- **T9** All twenty-three workbook methods passed at 599b4730, covering malformed inputs and ordinary sparse cells, strings and date systems.
- **T10** The related classes passed 250 checks, including two adjacent remote Git cases. Full SwiftLint was clean and the signed Foundry debug build passed. No passed class was repeated without a new change or failure.
- **T11** The guarded release-app preview case passed at bdf5db31 with a retained window capture. The inspected image shows the rendered heading and document, with zero runtime warnings or prompts and successful cleanup.
- **T13** The first approved suite attempt recorded 1,036 passing cases before cancellation after repeated Unix identity refusals. The corrected backing-state source scan and configured full RAR reference each passed their focused check at 1ec6a202. After Marco's explicit approval, devtest's journal from a previous machine identity was preserved intact under operations-before-machine-id-repair-261202. The next connection will create a fresh journal for the current identity. The verified signed release app remains staged on Enigma, with installation pending completion of this check.

The refusal also exposes a separate error-classification defect. Journal construction can throw an identity mismatch before the bridge returns a typed incompatible-account reply. The client then retries it as a transport failure for about 49 seconds. C3 returns the existing incompatible-account reply from that constructor boundary and proves it with an owned temporary journal. It preserves every identity check. An account owner who changes their own journal can still deny their own connection until reconciliation, with no added access. Marco explicitly approved both the preserved-journal reset and this correction on 2 December.

- **C3 and T14** The typed constructor refusal in 16c3e5ed passed its unchanged pre-repair regression at 0bbc8a31 in 0.004 seconds, preserving the old epoch bytes and account. Independent review confirmed the existing client stops retrying this compatibility refusal. The real Unix reconnect case passed in 3.044 seconds against devtest's fresh journal. The signed build passed, including 128 mandatory Linux helper checks with zero failures.

- **C4 and T15** Both pre-repair date regressions failed on Foundry, identifying unencrypted ZIP and its summer date. The historical conversion in 5f312cfd passed both cases at 330c0b16 in 0.096 and 1.500 seconds, including native UTC metadata and external unzip. The signed build and 129 Linux helper checks passed. Independent review confirmed fractional ticks, existing DOS rounding and clamping, and unchanged Windows and UTC metadata.

- **C2 and T12** Final release-app proof at c1751ad5 passed the guarded existing preview case with its capture inspected and zero prompts or runtime warnings. The intact signed bundle is staged on Enigma and both hashes match Foundry. The report displays 13 fixed findings and posture A on desktop and mobile. T13 and the single Enigma installation remain pending.

- **T13 access** Atticus answered at 06:02 on 3 December after its scheduled wake. Foundry can reach devtest and wraith. Windows remains unreachable and its documented configuration disables automatic startup. Starting VM 707 needs Ansible sudo access. The Doppler warm-up was dismissed while Enigma was locked, so no further credential request was made. The alcazar git server is also awaiting its encrypted volume unlock, with its mapper absent and service inactive. Documentation updates remain local pending that unlock. The existing full run is prepared with both verified 26.02 fixtures. No new tests or transport diagnostics are required.

- **T13 resumed** At 09:30 Marco resumed the work. Native Touch ID succeeded, the alcazar git server was available and Foundry synchronized cleanly to 9f1faccb. Ansible started Windows VM 707 and Foundry confirmed all three live targets reachable. The existing approved full suite is running as full-suite-04 with both established 26.02 fixtures. The unused Windows diagnostic file was removed through Foundry's existing SFTP access.

- **C5 and T16** The existing Windows copy/move Undo case failed two 20-second waits in full-suite-04 and continued into later mutations. Fixture teardown then removed its endpoint while Undo remained active, producing the saved-host-unavailable error. The positive 20-family RAR corpus and its containment case both passed unchanged. Remaining full-suite cases are still being collected before the focused reproduction.

- **C5 and C6 implementation** Full-suite-04 completed after 3131.585 seconds with five failed assertions across three Windows cases. The existing Undo checks now await the queue's completion callback, propagate its error and verify restored content afterward. A completion timeout cancels the queued operation and bounds the shutdown wait to five seconds before failing. The watcher assertion now uses the completed reliability spec's two-second graceful exit plus three-second termination contract. The three failed methods are the next individual checks.

- **T16** The existing copy/move Undo case passed at 7c997e0a in 128.642 seconds, preserving exact restored destination contents, sources and both merged children. The signed build passed and no new test method was added.

- **T17 and C5** The existing Trash Undo case passed at 7c997e0a in 32.118 seconds. Both failed Undo cases are corrected and individually verified through the existing completion callback and restored-file assertions.

- **T18 and C6** The existing unwatch case passed at 7c997e0a in 10.084 seconds, meeting the established shutdown bound and receiving a change through the replacement watch. All three failed methods now pass individually. The final full-suite confirmation remains under the existing T13 approval.

- **T13 final confirmation** Full-suite-05 passed at 4e927887 in 1862.706 seconds. All 1544 app XCTest cases, 21 process cases and 47 Swift Testing cases passed with zero failures or skips, including all three corrected Windows cases. Both established 26.02 fixtures were supplied. The two GUI-only classes were already proven under T2. The signed release app remains ready for the single Enigma installation.
