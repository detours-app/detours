# Open With accent icons

## Meta

- Status: Complete
- Branch: main

## Business

### The idea

Open With shows each application as a line icon in Detours' current highlight colour.

### What it's for

Recognise the offered applications while keeping the menu's colours consistent with Detours.

### How it works

- Open With beside a local or remote selection shows application icons next to their names.
- The icons show the outlines of the application's artwork, with transparent interiors and no filled tile.

### Acceptance Criteria

- [x] **A1** Local and remote Open With choices show application outlines in the current highlight colour, without filled tiles.
- [x] **A2** The line icons remain readable when an application row is highlighted, and choosing an application still opens the complete selection.

### Out of scope

Changing other context-menu icons or application choices.

## Technical

### Approach

Both builders in FileListViewController+OpenWith.swift supply NSWorkspace icons and explicitly request visible images on macOS 27. OpenWithApplicationIcon uses CILineOverlay to extract contours from a 64-pixel source raster over an infinite white background, then crops to the source extent. CIColorMatrix applies the current accent while preserving the contour alpha. The logical size remains 16 points and the image is non-template. Resolve the accent and native menu item's highlighted state during drawing, without image caching. Selected rows use a lighter accent shade. Keep native menu rows, selection and launch handling.

### Approach Validation

The local macOS SDK documents automatic image hiding in macOS 27. [Apple's menu image documentation](https://developer.apple.com/documentation/appkit/nsmenuitem/image) recommends explicit visible image preference. The user's correction replaces shaded app tiles with line icons. [Apple's line overlay filter](https://developer.apple.com/documentation/coreimage/cifilter-swift.class/lineoverlay%28%29) produces contours with transparent non-outline regions. UI review recommends a general contour renderer so arbitrary local applications retain their own identity. Existing OpenWithUITests capture real local and remote menus and exercise their actions.

### Risks

Contour extraction can retain unwanted texture or lose fine artwork at menu size. Inspect ordinary and highlighted choices in native Foundry captures.

### Implementation Plan

- [x] **C1** Restore visible application icons and apply accent shading to local and remote Open With choices.
- [x] **C2** Replace filled shading with transparent accent outlines in OpenWithApplicationIcon and update the image regression and documentation.

## Testing

- [x] **T1** (C1) Run OpenWithTests on Foundry, including an icon regression for visibility, shading, alpha and appearance changes.
- [x] **T2** (C1) Build on Foundry and run guarded OpenWithUITests/testMultipleDocumentsUseMenuAndOtherPicker and OpenWithUITests/testRemoteFolderUsesNativeEditorFolderURL; inspect menu captures before the final Spectre install.
- [x] **T3** (C2) Run OpenWithTests/testApplicationIconsStayVisibleAndUseAccentOutlines on Foundry to prove empty interiors, visible contours, accent colour and selected-state redraw.
- [x] **T4** (C2) Build on Foundry, run the two T2 menu checks and inspect line-icon captures in light and dark appearances before the final Spectre install.

## Build Log

- **C2 correction** The user clarified that the desired treatment is line icons, replacing the delivered shaded tiles. Reopened acceptance for outline rendering and transparent interiors.
- **C2 implementation** Replaced surface shading with line extraction and solid accent colour on the contour alpha. The regression now rejects opaque flat interiors and checks internal contours, accent hue and selected-state redraw. Updated the design system and regenerated the checked user guide; SwiftLint passed.
- **T3** The focused outline image test passed on Foundry at f6bbf4c5 in 0.156s. Empty interiors, internal contours, current accent and selected-state redraw passed. Inspected the regenerated user guide in the browser.
- **T4 correction** The light menu journey passed, but its capture exposed an empty TextEdit icon. Trace the source over an infinite white background so dark opaque artwork retains its boundary, then crop the contours back to the original extent. A finite white canvas produced a false contour at its boundary, unchanged by the threshold. [Apple's extent documentation](https://developer.apple.com/documentation/coreimage/ciimage/clampedtoextent%28%29) explains the transparent black samples outside finite inputs. The regression now rejects an empty real application icon and verifies transparent exterior pixels.
- **T4 stroke width** Enlarged captures confirmed the restored TextEdit outline, but showed merged strokes in other artwork. Increase tracing resolution to 64 pixels while keeping the 16-point output. T3 now writes a small diagnostic sheet of available TextEdit, Brave and Redmargin icons for inspection before the full installed-app run.
- **T3 final** The 64-pixel outline regression passed at 73652511 in 0.271s. Inspected the diagnostic sheet at native and enlarged sizes: tile interiors are transparent, app artwork is outlined and selected icons use the lighter accent.
- **T4 verification** The final dark remote menu passed at 98d6c943 and the light local menu at 974344bf, with no failures, skips, runtime warnings or prompts. Cleanup passed. Inspected ordinary and selected captures in both appearances: thin accent contours and transparent interiors remain readable. Opening the complete selection, the picker and remote folder routing passed.
- **T4 line-icon delivery** The normal Spectre build at 80d4e3d8 compiled in 51.61s, signed, installed and relaunched Detours. Strict signature verification passed and built/installed executable UUIDs match 0DA4887D-3B4C-3A91-B927-941322F0439E.

- **C1** Added explicit image visibility for macOS 27 and a shared accent renderer preserving icon shading. The existing local and remote menu journeys now capture light, dark and highlighted choices. Source readback and SwiftLint passed; Foundry verification follows.
- **T1** Four selection/launch checks passed initially; the image check caught cached light-mode tint. Disabling the generated image cache fixed it, and the single rerun passed in 0.128s on Foundry at 502ee175. All five focused cases are green.
- **T2** Both installed-app journeys passed, but visual inspection found dark artwork too dim in the dark menu. Compress the source shading to lift its darkest tones before applying the accent, then repeat the image regression and both menu captures.
- **T2 contrast** The revised ordinary icon was visible, but blended into the selected row. Resolve the native menu item's highlighted state during drawing and use a lighter accent shade for selection; ordinary rows retain a wider shading range. [Apple's colour controls](https://developer.apple.com/documentation/coreimage/cicolorcontrols) provide brightness and contrast adjustment before tinting.
- **A1/A2 verification** The final image regression passed in 0.152s. Foundry's dark remote menu passed at edec905f and the light local menu at 0409da84, with no failures, runtime warnings or permission prompts; both cleanup checks passed. Inspected ordinary and highlighted captures in both appearances: accent artwork remains visible and selection uses a lighter accent shade. Full-selection opening, the Other picker and native remote folder routing passed.
- **T2 delivery** The normal Spectre build at 59d6aa11 compiled in 59.05s, signed, installed and relaunched version 1.17.3. Strict signature verification passed and built/installed executable UUIDs match D51D6CB3-E10D-3C73-B662-8F7F4DCB5B5E.
