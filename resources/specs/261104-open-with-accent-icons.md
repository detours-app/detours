# Open With accent icons

## Meta

- Status: Complete
- Branch: main

## Business

### The idea

Open With shows each application's icon in shades of Detours' current highlight colour.

### What it's for

Recognise the offered applications while keeping the menu's colours consistent with Detours.

### How it works

- Open With beside a local or remote selection shows application icons next to their names.
- The icons retain their artwork and shading, using the current highlight colour.

### Acceptance Criteria

- [x] **A1** Local and remote Open With choices show recognisable application icons in the current highlight colour.
- [x] **A2** The icons remain readable when an application row is highlighted, and choosing an application still opens the complete selection.

### Out of scope

Changing other context-menu icons or application choices.

## Technical

### Approach

Both builders in FileListViewController+OpenWith.swift supply NSWorkspace icons. On macOS 27, explicitly set preferredImageVisibility to visible for application choices, guarded for older supported systems. OpenWithApplicationIcon adjusts source brightness and contrast before applying CIColorMonochrome at full intensity with Theme.currentSnapshot().accent. Retain alpha and interior shading, keep the logical size at 16 points and the image non-template. Resolve the accent and native menu item's highlighted state during drawing, without image caching. Selected rows use a lighter accent shade to remain visible against the selection background. Keep native menu rows, selection and launch handling.

### Approach Validation

The local macOS SDK documents automatic image hiding in macOS 27. [Apple's menu image documentation](https://developer.apple.com/documentation/appkit/nsmenuitem/image) recommends explicit visible image preference when icons must appear. [CIColorMonochrome](https://developer.apple.com/documentation/coreimage/cicolormonochrome) supplies the tint operation. UI review favours preserving luminance over a flat fill, which would erase artwork inside opaque application tiles. Existing OpenWithUITests capture real local and remote menus and exercise their actions.

### Risks

Tint can reduce contrast against a highlighted row. Inspect ordinary and highlighted choices in native Foundry captures.

### Implementation Plan

- [x] **C1** Restore visible application icons and apply accent shading to local and remote Open With choices.

## Testing

- [x] **T1** (C1) Run OpenWithTests on Foundry, including an icon regression for visibility, shading, alpha and appearance changes.
- [x] **T2** (C1) Build on Foundry and run guarded OpenWithUITests/testMultipleDocumentsUseMenuAndOtherPicker and OpenWithUITests/testRemoteFolderUsesNativeEditorFolderURL; inspect menu captures before the final Spectre install.

## Build Log

- **C1** Added explicit image visibility for macOS 27 and a shared accent renderer preserving icon shading. The existing local and remote menu journeys now capture light, dark and highlighted choices. Source readback and SwiftLint passed; Foundry verification follows.
- **T1** Four selection/launch checks passed initially; the image check caught cached light-mode tint. Disabling the generated image cache fixed it, and the single rerun passed in 0.128s on Foundry at 502ee175. All five focused cases are green.
- **T2** Both installed-app journeys passed, but visual inspection found dark artwork too dim in the dark menu. Compress the source shading to lift its darkest tones before applying the accent, then repeat the image regression and both menu captures.
- **T2 contrast** The revised ordinary icon was visible, but blended into the selected row. Resolve the native menu item's highlighted state during drawing and use a lighter accent shade for selection; ordinary rows retain a wider shading range. [Apple's colour controls](https://developer.apple.com/documentation/coreimage/cicolorcontrols) provide brightness and contrast adjustment before tinting.
- **A1/A2 verification** The final image regression passed in 0.152s. Foundry's dark remote menu passed at edec905f and the light local menu at 0409da84, with no failures, runtime warnings or permission prompts; both cleanup checks passed. Inspected ordinary and highlighted captures in both appearances: accent artwork remains visible and selection uses a lighter accent shade. Full-selection opening, the Other picker and native remote folder routing passed.
- **T2 delivery** The normal Spectre build at 59d6aa11 compiled in 59.05s, signed, installed and relaunched version 1.17.3. Strict signature verification passed and built/installed executable UUIDs match D51D6CB3-E10D-3C73-B662-8F7F4DCB5B5E.
