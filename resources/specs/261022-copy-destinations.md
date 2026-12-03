# Copy destinations and disk-image installation

## Meta

- Status: Implemented
- Branch: main

## Business

### Goal

Copy files into the folder indicated by the target selection and install apps from disk images without a false read-only error.

### Proposal

Use a single selected file's containing folder even after that selection was restored or selected by an operation. Resolve the Applications link before choosing whether a drag copies or moves.

### Behaviors

A single selected file inside an expanded folder directs copying and pasting into that folder. Only a deliberately selected folder directs a copy into the folder itself; automatic folder selections retain their current behavior. Empty and multiple selections retain their current behavior.

Dragging an app from a mounted disk image onto its Applications link copies it into Applications and leaves the source on the image untouched. Ordinary same-volume drags and keyboard modifiers retain their current behavior.

### Acceptance Criteria

- [x] **A1** Copying with planning/retest-plan.md selected places the copy in planning, including after a previous operation or restored selection.
- [x] **A2** Automatic folder selections, empty selections and multiple selections retain their destination behavior.
- [x] **A3** Dragging an app onto the Applications link copies it successfully without a subsequent read-only error.
- [x] **A4** The verified app runs on Foundry and is installed on Spectre.

### Out of scope

New copy commands, changes to explicit move commands, and application installation features.

## Technical

### Approach

In FileListViewController+SelectionState.swift, apply the selection-origin restriction to directories only, retaining the single-selection rule. Keep the location-based destination shared by cross-pane copying, moving and clipboard paste. Preserve remote host identities.

In FileItem.dropDestinationLocation, resolve local directory symlinks before passing the destination to validation, volume comparison and the operation queue. Preserve Finder alias resolution and remote directory behavior. This makes the destination volume reflect the link target rather than the disk containing the link.

### Approach Validation

Existing remote paste tests document the intentional automatic-folder restriction. The UI specialist confirmed that selected files can supply their parent without removing that restriction. Apple's [symlink resolution documentation](https://developer.apple.com/documentation/foundation/nsurl/resolvingsymlinksinpath) supports resolving the directory before reading its volume. Apple's [drag operation documentation](https://developer.apple.com/documentation/appkit/nsdragoperation) distinguishes copy from move. The reported DMG case is reproduced against a real read-only mounted fixture rather than inferred from an error string. The familiar selection and drag interactions need no prototype.

### Risks

Resolving the source link would change what is copied. Resolve only the destination directory. Automatic folder selections intentionally do not redirect a paste; retain that restriction and its regression test.

### Implementation Plan

- [x] **C1** Fix single-file destination selection in src/Detours/FileList/FileListViewController+SelectionState.swift and add local/remote selection-origin regression coverage.
- [x] **C2** Resolve local folder drop links in src/Detours/FileList/FileItem.swift and add a read-only disk-image copy regression.
- [x] **C3** Add a focused installed cross-pane regression that copies twice into an expanded folder and captures the resulting selection.

## Testing

All executable checks run on Foundry after committing on Spectre and synchronizing clean checkouts. Use resources/scripts/build.sh for builds, swiftlint for lint, and record each run immediately in Tests/TEST_LOG.md. The read-only image fixture is created, mounted, detached and cleaned only on Foundry.

- [x] **T1** (C1) FileListResponderTests/testSelectedFileDestinationSurvivesEverySelectionOrigin covers local and remote files and empty/multiple selections.
- [x] **T2** (C1) FileListResponderTests/testRemotePasteUsesExplicitFolderFileParentOrCurrentDirectory preserves the existing automatic-folder rule.
- [x] **T3** (C2) DiskImageDropTests/testReadOnlyImageApplicationsLinkCopiesWithoutRemovingSource reproduces the operation choice and verifies copied bundle contents and the untouched source on a real read-only image.
- [x] **T4** (C2) FileListDragDropTests/testBoundaryAndModifierRules retains ordinary volume and modifier choices.
- [x] **T5** (C3) CopyDestinationUITests/testRepeatedCrossPaneCopyUsesSelectedFileParent runs once through guarded installed-smoke transfer LOCAL_ROOT and supplies a native screenshot for inspection.
- [x] **T6** (C1, C2, C3) Run the normal Spectre build and signature check after all focused Foundry checks pass.

## Build Log

- **C1** A single selected file now supplies its containing folder for every selection origin; folder, empty and multiple selection rules are retained. The unfixed Foundry test reproduced six wrong-root assertions.
- **C2** Local directory drop targets resolve symbolic links before validation and volume comparison; remote targets and Finder alias handling are retained. Added a real read-only image regression with an Applications link to a fixture-owned destination.
- **C3** Added one installed F5 check that selects a file in expanded FolderA, copies one file, then copies a second while the first result remains selected. It checks bytes, selected result paths and absence of an error dialog, and retains a native screenshot.
- **T1** The fixed Foundry test passed in 0.107s at 3ee71055. Signed build and warning-free test compilation passed.
- **T2,A2** The existing folder destination regression passed in 0.099s on Foundry at 3ee71055; empty and multiple selections also passed T1.
- **T3,A3** The read-only image regression passed in 10.798s on Foundry at 3ee71055: resolved target, copy operation, real queue success, matching bundle bytes and untouched source. The mounted image detached and fixture cleanup passed.
- **T4** Existing drag boundary and modifier assertions passed in 0.001s on Foundry at 3ee71055.
- **T5,A1** Guarded Foundry installed check passed at b9520198: one test, zero failures/skips/runtime warnings, 14.649s result interval. Inspected the native screenshot showing both copied files inside expanded FolderA and the second selected. Prompt channels recorded zero events and cleanup passed. Evidence: copy-destinations-261022. T1 proves restored selections on local and remote paths.
- **T6,A4** Normal Spectre build passed in 70.06s at e2a8382a, signed and installed the app, and relaunched Detours after all Foundry checks passed. Strict deep signature verification passed; built and installed UUIDs match. No Spectre tests or fixtures ran. Foundry temporary scripts and logs were removed and absence checked; its checkout is clean.
