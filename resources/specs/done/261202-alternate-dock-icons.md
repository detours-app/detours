# Alternate Dock icons

## Meta

- Status: Implemented
- Branch: feature/alternate-dock-icons
- Review base: e72d781d

## Business

### The idea

Detours offers the selected Switchback and Detour D artwork as choices in its existing Dock icon setting.

### What it's for

Marco can use either winning teal design while Detours runs.

### How it works

- Marco opens Appearance settings and chooses Switchback or Detour D in the Dock icon menu.
- The Dock shows the selected artwork immediately and restores that choice when Detours opens again.

### Acceptance Criteria

- [x] **A1** Appearance settings offer Switchback and Detour D alongside the existing choices.
- [x] **A2** Each new choice changes the running app icon and survives reopening Detours.
- [x] **A3** The two icons match selected artwork 13 and 18, with transparent surroundings and the normal Mac icon size and outline.
- [x] **A4** The verified app is installed on Enigma and opens successfully.

### Out of scope

Replacing the default app icon, adding rejected designs or changing the selected artwork.

## Technical

### Approach

Extract approved images 13 and 18 from resources/docs/archive/design/261202-icon-explorations.html. Preserve their artwork and teal colour matrices. Prepare full-bleed source images by removing the presentation margin, then use the existing single-layer Icon Composer technique on Foundry to produce system-rendered PNGs for macOS 26 and later and pre-26 systems. Disable additional glass, highlights and internal shadows so the selected rendered artwork is not restyled. Inspect the result against the source and the existing default icon geometry.

Add switchback and detourD to DockIcon in src/Preferences/Settings.swift. The existing CaseIterable picker supplies the two new display names without a new control. Bundle the new resources through resources/scripts/build.sh and load the correct rendition in DockIconManager. Continue using NSApplication.applicationIconImage and the existing saved preference. Extend the existing image comparison diagnostic to identify the displayed choice among all available icons, retaining the older deep-sea diagnostic for existing callers.

UI review follows the ui-architect brief. Reuse the native menu, its existing keyboard behaviour and dockIconPicker identifier. Use descriptive names rather than concept numbers. No layout change or additional settings are needed.

### Approach Validation

The implemented deep-sea alternate already uses the required mechanism. [Apple documents applicationIconImage](https://developer.apple.com/documentation/appkit/nsapplication/applicationiconimage) as the running app icon and nil as the way to restore the original. [Icon Composer](https://developer.apple.com/icon-composer/) provides native enclosure and appearance rendering. The earlier Quiet Pro spec records the successful flattened-image approach and the failure of comparing AppKit's reported image to Finder's different rendering. Retain comparison against the image AppKit reports at launch. No external user-feedback research changes this small extension of an existing preference.

### Risks

The concept images include a presentation backdrop and baked material shading. Asset preparation must remove that backdrop and avoid adding a second set of material effects.

### Implementation Plan

- [x] **C1** Prepare the two approved source artworks and native modern and pre-26 Dock renditions on Foundry.
- [x] **C2** Add both choices, bundled resources, image diagnostics and focused persistence and installed-app checks.
- [x] **C3** Install the intact verified signed app on Enigma once and update the design system and implementation evidence.

## Testing

- [x] **T1** (C2) Run PreferencesTests/testBandingAndDockIconDefaults on Foundry for existing defaults, both new saved values and invalid-value recovery.
- [x] **T2** (C2) Run guarded installed-smoke activation LOCAL_ROOT with QuietProUITests/testDockIconPreference on Foundry for immediate switching, image identity, relaunch persistence and restoration of Default, including Dock captures.

## Build Log

- **C1** Extracted approved images 13 and 18 without redrawing. Cropped their presentation margins at 96 and 84 pixels respectively, then rendered single opaque layers on Foundry with extra glass, highlights and internal shadows disabled. Inspected both modern and pre-26 PNGs with transparent surroundings and native tile geometry. Updated the stale Icon Composer tool location to the SDK-resolved executable.
- **C2 preparation** Added Switchback and Detour D to the existing picker, saved values and runtime image selection. Extended thumbnail identification to all four choices and the existing unit and installed-app tests to cover both additions. Source readback and SwiftLint passed before the required Foundry build.
- **T1** PreferencesTests/testBandingAndDockIconDefaults passed on Foundry at 2492eaa8 with one test and zero failures. Both new raw values persisted and decoded, and existing defaults and invalid-value recovery passed.
- **T2** Guarded run alternate-dock-icons-261202-1 passed on Foundry at 77ed5b55 with one test, zero failures and zero skips. The release bundle was built and signed through build.sh. Deep sea, Switchback and Detour D each changed AppKit's reported image, survived relaunch and returned to Default. Guarded cleanup passed.
- **Review** Reviewed the change against e72d781d and this spec using code-review. The existing picker, settings persistence, platform-specific assets and runtime image selection satisfy the request. No further defects were confirmed. Inspected the captured Switchback and Detour D icons in the actual Foundry Dock.
- **C3** Installed the intact Foundry-verified signed app on Enigma by atomic bundle swap and one relaunch. The archive and executable hashes matched, strict signature verification passed, and both copies have executable UUID 6FF67D5B-6443-35FF-BD0C-CD3609D38F63. Updated the design system and user guide, regenerated the standalone guide and validated it. No release was requested and the changelog has no Unreleased section.
