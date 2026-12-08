# Remote Trash on separate volumes

## Meta

- Status: Complete
- Branch: main

## Business

### The idea

Deleting remote files works on separate volumes and remains undoable. Failed operations explain which file failed and why.

### What it's for

Files on mounted client volumes can be moved to Trash from Detours.

### How it works

- Delete a remote file. It disappears from the folder and Undo brings it back.
- If deletion fails, the dialog shows the file and the recorded reason.

### Acceptance Criteria

- [x] **A1** Remote files on a separate volume move to Trash and can be restored with their contents intact.
- [x] **A2** Replacing a remote file on a separate volume keeps its original recoverable.
- [x] **A3** Failed remote operations explain their recorded reason in the dialog and operation details.

### Out of scope

Emptying remote Trash and changing Windows deletion.

## Technical

### Approach

Keep the existing home Trash for sources on its filesystem. In ServerOperationTrash, select a private Trash on the source filesystem for other sources, using the FreeDesktop volume layout. Resolve the source parent without following the selected final symlink, compare filesystem identities, and find the mount root. Validate shared .Trash sticky-bit and non-symlink properties before using its user directory; otherwise use .Trash-uid. Retain private-directory checks, exclusive moves, receipts and recorded Undo locations. Never copy then permanently remove a source.

Trash, replacement handoff and restore cleanup must share the selection and validation. Keep old home-Trash receipts readable. Preserve original path bytes in metadata and report a readable cause when Trash preparation fails.

Expose saved failure reasons through RemoteBatchFailure.failureReason and RemoteOperationPresentation.status, keeping unknown-result wording intact. Name Window > Remote Operations as the recovery route. The alert layout remains unchanged.

### Approach Validation

The two failed operations on wraith recorded unsupported with no changes. Read-only inspection confirmed the client folder and home Trash have different device identities and correct ownership. The existing helper rejects that combination. The [FreeDesktop Trash specification](https://specifications.freedesktop.org/trash/latest/) defines per-volume Trash, private user storage and metadata. Existing mounted-volume test helpers provide a real filesystem regression; existing Trash tests cover cancellation, changed objects and Undo conflicts. UI review confirmed that both the alert and details omit saved failure reasons.

### Risks

Selecting or cleaning the wrong Trash location could affect recovery. Keep identity checks, test private-directory rejection, and exercise real mounted-volume deletion, replacement and restoration.

### Implementation Plan

- [x] **C1** Select and validate same-filesystem remote Trash in ServerOperationTrash and keep replacement and restore paths consistent.
- [x] **C2** Show named saved failure reasons in remote operation alerts and details; correct remote Trash help text.

## Testing

- [x] **T1** (C1) Run ServerOperationCrossVolumeTrashTests on Foundry, covering real mounted-volume delete, restore, replacement handoff, shared Trash and unsafe storage rejection.
- [x] **T2** (C1) Run ServerOperationTrashTests and ServerOperationBackupTests on Foundry for home-Trash, journal replay, conflict and cleanup compatibility.
- [x] **T3** (C2) Run RemoteOperationPresentationTests, RemoteErrorMessagingTests and RemoteTrashExplainerTests on Foundry.
- [x] **T4** (C1, C2) Build with build.sh on Foundry and run guarded QualificationConnectionUITests/testRemoteFolderResultShowsRecordedDestinationAndUndo with INTEL_MAC_TARGET; inspect its capture and perform the normal Spectre install.

## Build Log

- **C1** Added volume-local private Trash selection, byte-preserving mount-relative metadata, shared-directory validation, and cleanup from recorded paths. Replacement handoff uses the same selection. New mounted-volume regressions cover deletion, links, restore and replacement; execution follows on Foundry.
- **C2** Alerts and details now include saved reasons and name the affected item; unknown outcomes retain uncertainty. Help explains volume-local storage. Read back the diff and passed SwiftLint; Foundry checks follow.
- **T1, A1, A2** Foundry at b6a05dbe: five mounted-volume cases passed in 7.853s. Corrected the first run's URL-alias comparisons to compare filesystem identity; deletion, links, metadata, Undo, replacement and unsafe storage all pass.
- **T2** Foundry at b6a05dbe: 10 Trash tests passed in 0.106s and nine replacement tests passed in 0.222s, including partial rollback and older home-Trash receipt behavior.
- **T3, A3** All 11 presentation, nine alert-message and three explainer checks passed on Foundry. Corrected one test fixture that combined an unknown deletion with a confirmed, undoable copy; its isolated rerun passed at ecc82504.
- **T4** Signed Foundry builds passed; the guarded installed check against wraith passed one test with no skips, runtime warnings or prompts and clean fixture removal. Inspected its saved result and Undo capture. Spectre's normal build installed and relaunched the fix; signature and executable UUID checks passed. Evidence: remote-volume-trash-261104. All task temporary files on Foundry were removed.
