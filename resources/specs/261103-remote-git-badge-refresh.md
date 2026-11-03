# Remote Git badge refresh

## Meta

- Status: Complete
- Branch: main

## Business

### The idea

Remote Git dots reflect the current file status after a refresh, including files inside expanded folders.

### What it's for

A committed file stops appearing modified.

### How it works

- Refresh the remote pane after committing. The modified dot disappears.
- Expand several folders. Each file keeps its own current status.

### Acceptance Criteria

- [x] **A1** A refresh clears a committed file's dot even when its size and date have not changed.
- [x] **A2** Expanded folders cannot retain another folder's outdated dots.

### Out of scope

Git commands and badge appearance.

## Technical

### Approach

In FileListViewController+RefreshScheduling.swift, fetch remote Git status before returning for an unchanged listing, matching the local refresh path. In FileListDataSource+GitStatus.swift, retain only immediate children in each directory's status snapshot. Both remote providers return repository-wide results; disjoint directory snapshots prevent an older expanded-directory result from retaining a clean file's badge. Expansion already fetches status for each loaded directory.

### Approach Validation

Inspected the existing local unchanged-listing regression, remote snapshot merger, expansion fetches and Unix Git helper. This is an internal refresh correction with no new interface or external dependency.

### Risks

Filtering must retain sibling directories' independently fetched statuses and respect host identity.

### Implementation Plan

- [x] **C1** Refresh Git on unchanged remote listings and restrict each retained snapshot to that directory's immediate children.

## Testing

- [x] **T1** (C1) Run RemoteGitStatusTests/testUnchangedRemoteListingClearsModifiedBadge on Foundry.
- [x] **T2** (C1) Run RemoteGitStatusTests/testDirectorySnapshotsDoNotRetainOverlappingStatuses on Foundry.
- [x] **T3** (C1) Build using build.sh on Foundry and run guarded QualificationRefreshUITests/testRefreshStateRemainsCoherentAcrossExternalChanges with LINUX_TARGET; inspect its capture, then perform the normal Spectre install.

## Build Log

- **C1** Moved remote status fetching before the unchanged-listing return and filtered retained results by immediate parent and host. Read back the diff; Foundry checks follow.
- **T1, A1** Foundry at 06881b06: one test passed in 0.091s; unchanged metadata clears the modified badge and retains the file row.
- **T2, A2** Foundry at 06881b06: one test passed in 0.001s; parent and child snapshots clear independently, siblings survive and foreign-host results are excluded.
- **T3** Foundry at c86757bd: signed build and one installed remote refresh test passed with zero failures, skips, runtime warnings or prompts. Inspected its saved capture: clean tracked file has no dot, selection and expansion remain intact. Normal Spectre build installed and relaunched the fix; signature passed and installed/build UUIDs match. Evidence: remote-git-badge-261103.
