# December code audit repairs

## Meta

- Status: Implemented
- Branch: fix/code-audit-repairs
- Review base: 663e4665
- Source report: resources/docs/archive/audits/261202-audit-code.html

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
- [x] **A8** The repaired app opens successfully on Foundry and the verified signed copy is installed on Enigma.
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

For C3, map journal-construction identity refusal to the existing incompatible-account reply without changing validation. For C5, await the existing queue completion callback before verifying restored files and bound timeout cleanup. For C6, use the established five-second worker shutdown contract in the existing live assertion.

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
- [x] **C2** Reconcile the audit report and maintained behaviour docs, review the complete change and deliver the verified signed app.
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
- [x] **T12** (C2) Run code-review against the review base, verify every report resolution, inspect the updated HTML and confirm the single Enigma installation opens successfully.
- [x] **T13** (C2) Run the approved full unit suite over SSH on Foundry with the live Windows target available and both Windows 7-Zip and full macOS RAR-reference fixtures supplied. Exclude only ClipboardManagerTests and DroppablePathControlTests, already proven through their required GUI launcher under T2.
- [x] **T14** (C3) ServerOperationHomeTests rejects an owned temporary journal with a different saved account through the typed incompatible-account reply. Reproduce the raw error first, then pass the regression and the failed live Unix reconnect check.
- [x] **T15** (C4) Reproduce ServerOperationArchiveTests/testAcceptedArchivePreparesPrivatelyAndCommitsOnceWithoutPersistingPassword with format context and testZIPTimestampRoundTripsAcrossWinterAndSummerDates. Pass both checks after the historical-time correction, preserving exact extracted timestamps, UTC extra fields and existing archive behaviour.
- [x] **T16** (C5) Diagnose and rerun WindowsRemoteLiveTests/testCopyMoveUploadConflictAndUndoOnExistingTarget on Foundry. Prove the failing asynchronous transition through the existing test and queue contract before completing the final full suite.
- [x] **T17** (C5) Run the failed WindowsRemoteLiveTests/testTrashRestoreBestEffort individually after applying the same Undo completion contract.
- [x] **T18** (C6) Run the failed WindowsRemoteLiveTests/testUnwatchCancelsIdleReadAndNextWatchAcceptsWork individually against the two-second graceful exit plus three-second termination contract in the completed reliability spec.

Marco explicitly approved the full suite on 2 December after the targeted checks passed. Final confirmation used the established official 7-Zip 26.02 Windows and full macOS reference fixtures, with Windows, Linux and the Intel Mac target reachable from Foundry.

## Build Log

- **C1** All thirteen audited repairs are implemented. Pre-repair checks reproduced the failures, then independent review corrected Git ordering and consent-shutdown handling. Every report finding records its repair and focused proof.
- **T1** Six launcher and detector-lifecycle checks passed on Foundry at 767ea958.
- **T2** The actual one-shot GUI launcher passed nineteen clipboard and path-control tests at 599b4730. Both channels, shutdown acknowledgement and final audits passed with zero prompt events.
- **T3** Both conflict Redo paths, partial restoration and both link-entry cases passed at 767ea958.
- **T4** Connected and pending remote tabs passed at 767ea958. The real remote header drop passed at 25512830.
- **T5** Eight focused Git methods passed at 599b4730. The large-output case completed in 1.085 seconds and deterministic invalidation, overlap and cancellation cases passed.
- **T6** Accepted extraction removed privilege bits and retained ordinary permissions at 767ea958. The signed helper rebuild passed its 128 mandatory Linux checks.
- **T7** Six bounded-input and encoding cases and the complete fallback-chunk case passed at 767ea958. A sparse gigabyte input required only its bounded excerpts.
- **T8** All sixteen Office archive cases passed at 767ea958, including oversized and valid ZIP64 metadata.
- **T9** All twenty-three workbook methods passed at 599b4730, covering malformed inputs and ordinary sparse cells, strings and date systems.
- **T10** Related classes passed 250 checks. Full SwiftLint and signed Foundry builds passed.
- **T11** The final signed release at c1751ad5 passed the guarded existing preview case with its retained capture inspected, zero failures, skips, runtime warnings or prompts, and successful cleanup. Evidence is audit-code-release-preview-261203.
- **C3 and T14** The typed constructor refusal in 16c3e5ed passed its pre-repair regression at 0bbc8a31 in 0.004 seconds, preserving saved epoch bytes and account. The real Unix reconnect passed in 3.044 seconds. Marco approved preservation of devtest's old journal and this correction on 2 December. An owner can still deny their own connection by changing their journal until it is reconciled, with no added access.
- **C4 and T15** The two pre-repair checks identified unencrypted ZIP and its summer-date offset. The correction in 5f312cfd passed both at 330c0b16 in 0.096 and 1.500 seconds. Exact dates, contents, permissions and UTC metadata are preserved. The signed build and all 129 Linux helper checks passed. Independent review confirmed rounding, clamping and unchanged Windows handling.
- **C5, C6 and T16-T18** Three existing Windows verification methods failed in full-suite-04. The corrected completion callbacks and established shutdown bound passed individually at 7c997e0a in 128.642, 32.118 and 10.084 seconds. All restored-content, source, merge and replacement-watch assertions remain. Review bounded timeout cleanup and found no further defect. No new test method was added.
- **T13** Full-suite-05 passed at 4e927887 in 1862.706 seconds. All 1544 app XCTest cases, 21 process cases and 47 Swift Testing cases passed with zero failures or skips, including the three corrected Windows cases. Both established 26.02 fixtures were supplied. The two GUI-only classes were already proven under T2. Failed attempts and their causes remain in Tests/TEST_LOG.md.
- **C2, T12 and A8** Review against 663e4665 and the final corrections found no unresolved defect. The final report shows all thirteen findings fixed and posture A on desktop and mobile, without overflow or external requests. Installed the intact Foundry-verified signed release on Enigma and relaunched once. Strict signature validation and the executable hash match the retained release manifest. The installed process remains running and the previous bundle is preserved in the delivery folder.
