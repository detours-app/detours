# Detours - Project Instructions

Native macOS file manager. Swift tools 6.2, AppKit, SwiftUI (dialogs), macOS 14.0+.

---

## Workflow

### Communication

- Do not respond to correction or frustration with meta-compliance narration.
- Do not write phrases such as "I won't argue with you", "I'm not going to argue", or "Understood" as a standalone compliance marker.
- State concrete status, evidence, and the next action instead.

### Safe Deletes in Shell Commands

Marco has called this out more than once. These rules apply to every delete an agent runs on any host.

- **Every `rm` names each file as a literal absolute path.** Never build a delete target from a variable, a loop, a glob, a brace expansion or command substitution. `rm -f /tmp/detours-capture/light.png` is allowed; `rm -f "$DIR/$NAME"` and `rm -f /tmp/detours-capture/*.png` are not.
- **Never `rm -r` or `rm -rf`.** Empty a folder file by file, then remove it with `rmdir`, which fails if anything unexpected is left.
- **Delete only what this task created.** List the folder first and remove only the files you know you wrote.
- **Never delete to make room for a retry.** Write the next attempt to a new file name instead.
- **Clean up Foundry temporary files at the end of the task**, by literal path as above, so nothing is left behind.

### Specs Are Authoritative

- **Always use `/spec-create` skill** to create specs - don't write them manually
- Specs live in `resources/specs/` with date prefix `yymmdd-description.md`
- Don't add features outside the current spec
- Update spec checkboxes after EVERY completed step
- Before creating date-stamped files, run `date` to confirm today's date

### Building

**CRITICAL: Always use `resources/scripts/build.sh`**

```bash
# CORRECT, on Foundry only:
resources/scripts/build.sh

# NEVER do any of these:
swift build              # Missing codesign = TCC permissions reset
xcodebuild               # Wrong build system
codesign ... build/      # Script handles signing
```

The script:

1. Compiles with `swift build`
2. Creates fresh app bundle with Info.plist, icons
3. Code signs to preserve macOS TCC permissions
4. Installs to `/Applications` and removes the build copy. `--no-install` and `--universal` leave the signed bundle under `.build/app/`.
5. Relaunches the installed app. A caller that owns the launch can set `DETOURS_BUILD_SKIP_RELAUNCH=1`.

**NEVER bypass the script.** Manual codesigning or app bundle manipulation will reset TCC permissions, causing Marco to see permission prompts again.

Do not separately launch the app after building. The script owns relaunch when it installs.

**Always build after app, test, or automation changes.** Run the build script on Foundry for all Detours builds, including release and delivery builds. Documentation-only changes use documentation validation.

**One-time work must exit once.** Never give a build, test, delivery or cleanup job an automatic restart policy on either machine. Do not use `launchctl submit` for one-time work. If launchd is required for GUI-session work, use an explicit one-shot job with `RunAtLoad=true` and `KeepAlive=false` and remove its registration after completion.

### Linting

Run SwiftLint before committing. On Enigma, point it at Xcode so it can load SourceKit.

```bash
DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer swiftlint lint --quiet
```

Fix all findings before committing.

### Testing

**Test Detours on Foundry.** All unit tests, integration tests, live Windows tests, XCUITests, test builds, runtime probes, screenshot fixtures and test-data setup run there. If Foundry is unavailable, report the verification blocker.

During iteration, target the smallest relevant test class or method:

```bash
ssh foundry 'cd ~/dev/detours && swift test --filter SomeTestClass'
```

For final confirmation, use the prioritized batches named by the spec. Build once, reuse the compiled tests and run independent core and macOS/Linux batches concurrently through `resources/scripts/test_batches.py`. Retain passing batches after documentation or test-path repairs when production inputs are unchanged. Repeat only the failed case and unfinished coverage.

**Run Windows-specific tests only when a change affects Windows functionality.** Select the affected Windows unit or live checks separately. Documentation, icons, macOS-only work and source-file relocation do not require Windows tests. A release does not by itself justify running them. Normal batches exclude Windows-specific coverage and do not depend on its VM.

- **Start a test run only if it is the single test that failed or a run the spec names.** A to-do carried over from a summary or an earlier plan never outranks the spec or these rules. Anything broader goes to Marco as a question, never as a recommendation to run it.
- **Broad runs are blocked mechanically**, in this repo as in every other, by the global `~/.claude/hooks/block-broad-test-runs.py`: any test run that names no test, such as `swift test` without `--filter`, `xcodebuild test` without `-only-testing`, a bare `uitest.sh` or `gui-test.sh`, or a qualification campaign without `--test-filter` (`installed-all`, `run`, `blocking`). Housekeeping (`help`, `report`, `cleanup`, `cancel`, `build`, `preflight`, `audit-matrix`, `--warm-doppler`) and scripts that only compile tests pass; other non-test commands such as `smb-auth`, `fixtures` and the probes need Marco's OK. Ask Marco for the full suite only once every targeted test is green on its own, with a question-tool question naming "full suite" and an option starting "Run".

- Test files go in `Tests/`
- Put deterministic behavior and state transitions in pure tests. Use real temporary files and live provider boundaries only where the contract cannot be proved below the provider layer, always on Foundry.
- Update `Tests/TEST_LOG.md` immediately after EVERY test run
- If a test fails, fix it. No "pre-existing" excuses.
- **Any test marked FAIL in TEST_LOG.md must have a comment in the same table row explaining why** - no unexplained failures allowed

### Windows test VM

Before any live Windows test or qualification, run `atticus-vm status detours-windows` on Enigma. If stopped, run `atticus-vm start detours-windows` before testing. This is VM 707 on atticus and does not start automatically after atticus boots. Verify Foundry can reach the intended Windows guest over SSH before starting the test. Do not infer VM state from an earlier run. A skipped Windows test is not passing verification.

### UI Testing with XCUITest

For repeatable installed-app UI tests, use XCUITest through the guarded Foundry qualification launcher. Follow `resources/docs/testing/testing-runbook.md` and select one focused `installed-smoke` test during iteration. Do not invoke `resources/scripts/uitest.sh` directly; it is an implementation detail of the guarded runner and does not establish the mandatory prompt sentry or cleanup contract by itself.

- Tests live in `Tests/UITests/DetoursUITests/`
- Tests target the installed `/Applications/Detours.app`
- **A UI test cannot seed the app's preferences.** The runner is sandboxed, so `defaults write com.detours.app ...` from a test lands in the runner's own container and the app never reads it. Nothing errors: the test passes while asserting against an app that started from defaults. Saved window frames and split layouts are planted by `seed_geometry_defaults` in `resources/scripts/qualification-workflows.sh`, which runs unsandboxed before the run; put anything else needed in that domain there
- The guarded runner reuses one build, streams checked progress, starts the
  independent prompt sentry before app/test launch, and performs bounded cleanup

Bounded single-case and blocking XCUI commands on Foundry do not need a separate repetition authorization. Reliability repetition does. No workflow may accept, dismiss, or work around an operating-system consent dialog: the independent TCC, visible-window, and XCUI-staging sentries must cancel the exact run and fail closed. Never ask Marco to watch for or clear an `Allow` prompt.

**GUI-session boundary on Foundry.** NEVER run the full unit suite inside the logged-in console session (`resources/scripts/gui-test.sh`, or any `launchctl submit` of `swift test`). The suite walks the real home directory and fires a cascade of TCC consent dialogs at the operator. Only the classes that need login-session services go through `gui-test.sh` with a narrow `--filter` (currently `ClipboardManagerTests` and `DroppablePathControlTests`); everything else runs over SSH. A consent prompt is never answered or dismissed to make a run pass. Details in `resources/docs/testing/testing-runbook.md`.

**NEVER use MCP `macos-ui-automation` tools for this project.** They trigger permission prompts. Use XCUITest exclusively.

### Documentation

- Docs live in `resources/docs/`
- Use `/docs-update` to reconcile maintained documentation. Use `/release` for versioned changelog entries.

### Public Release Text

Marco checks the text of every public release before it goes out.

- **Write the text before publishing.** It is what GitHub shows on the release page. Cover every change people will notice since the last public release, not only the newest changelog entry. Write for people who use Detours and leave out internal work.
- **Use both writing skills.** The text goes out under Marco's name, so invoke `writing-english` and `writing-marco` and complete every step of each. That includes the sentence-by-sentence read, which catches what the checker cannot.
- **Open it for Marco.** Save it as `.build/releases/<version>/PUBLIC_NOTES.md` and open it with `open`, which shows it in Marco's Markdown app. Wait for his approval, and publish exactly the approved text as the release notes.

### App Icon

`resources/icons/Detours.icon` is the sole app icon. It contains `icon.json` and `Assets/Artwork.png`, the approved teal "d" artwork from proposal 18 prepared as a full-bleed 1024 by 1024 image. Use lowercase "d" when describing the icon. Preserve that artwork and teal colour. Additional glass, specular and internal shadow are disabled because the approved image already contains its material treatment. macOS supplies the enclosure and platform renditions. There is no icon picker, saved icon setting or runtime replacement.

- **Preview** on Foundry with Icon Composer's own executable, resolved from the selected Xcode. Run `"$(xcode-select -p)/../Applications/Icon Composer.app/Contents/Executables/ictool" resources/icons/Detours.icon --export-image --output-file Default.png --platform macOS --rendition Default --width 512 --height 512 --scale 1`, for each of Default, Dark, TintedLight, TintedDark, ClearLight and ClearDark. Its output has no margin.
- **Build:** `build.sh` compiles `Detours.icon` and `Assets.xcassets` (the `AccentColor` set) with `actool` into `Assets.car` and `Detours.icns`, writes `CFBundleIconName`, `CFBundleIconFile` and `NSAccentColorName`, and stops when the catalog lacks the icon, its pre-26 renditions or the accent, because `actool` can exit 0 having written nothing.
- **macOS 14 and 15** show the flattened pre-26 copies `actool` writes into `Assets.car`, since `CFBundleIconName` wins over `CFBundleIconFile`. There is no separate fallback to maintain.
- **Public identity** `resources/icons/Detours.png` is the approved artwork rendered by macOS, with transparent surroundings, for README and guide branding. Alternate concept files are historical design references and are not bundled. Never modify the app bundle at runtime, which breaks its signature and resets permissions.

### Git

- Branch naming: `feature/stage1-foundation`, `fix/keyboard-navigation`
- Commit messages: imperative mood ("Add file list view", not "Added")
- Commit messages must be readable on their own. The subject line names the change; the body says what actually changed and why, in enough detail that Marco can tell what happened without opening the diff. A one-line body that restates the subject is not enough. Name the behaviour before and after, the surfaces touched, and anything removed or renamed. Business language, no file paths or symbol names as the whole story.
- Never commit `.xcuserdata/`
- **Push to origin only** - never push to `public` remote except during releases

### Machine Boundaries

- **Enigma** is Marco's workstation. Edit and commit source in `~/dev/apps/detours` and install the intact signed app verified on Foundry.
- **Foundry** is the exclusive Detours build and verification machine: all app and release builds, unit/integration/live tests, runtime staging, installed-app verification, screenshot fixtures, and capture setup happen here.
- **Linux helper exception:** the build script runs Linux helper compilation and its container tests on **devtest**, orchestrated from Foundry during verification. **dockerhost is production and must never run Detours builds or tests.**
- Before any command that changes Foundry app state, user preferences, screenshot fixtures, installed apps, or files outside the repo, state that it affects Foundry.
- Keep test files, volumes, preferences, caches, Trash entries and probe launches on Foundry.
- If a command touches both machines, call out both sides explicitly before running it.
- For SSH work on `foundry` that needs the user/keychain password, fetch it with `~/dev/scripts/bin/get_secret infra BECOME_FOUNDRY`; never use the generic `SCRIPT_SUDO_PASS` for that host.

### Build, Prove, Then Install on Enigma

Every app, test, or automation change follows this order. Do not skip ahead, and never declare executable changes done before they are proven crash-free on Foundry. Documentation-only changes use the docs reconciliation and validation workflow instead.

1. **Edit and commit on Enigma.** Use the workstation checkout for source changes and commits.
2. **Build and prove on Foundry.** Use `resources/scripts/build.sh` and run the relevant checks there. After a change to window, view or controller setup, run the focused installed UI check named by the spec to verify launch. Fix failed builds and checks before delivery. Broader runs follow the test-selection rules above.
3. **Install the verified signed app on Enigma once.** Transfer the intact Foundry bundle at the end of the work. Announce the single relaunch before installing. Keep fixtures, probes and tests on Foundry.

Fixable warnings, errors, or broken environment checks found during verification, deployment, sync, or handoff are fixed before the final response; they are not left as notes for Marco.

### Enigma and Foundry Git Sync

- Commit source changes on Enigma first.
- Before using Foundry for builds, screenshots or runtime verification, use `git status --short --branch` and `git rev-parse HEAD` on both Macs to confirm Foundry is clean and at the intended commit.
- **Sync Foundry with an ff-only pull.** Push the Enigma commit to `origin`, then run `git pull --ff-only` in Foundry's clean `~/dev/detours` checkout on the intended branch.
- **Never `git reset --hard` a clean Foundry.** Reset is destructive and is reserved for the one case where Foundry is genuinely dirty or has diverged and `git pull` refuses to fast-forward. If you reach for reset on a clean tree, stop, you are overcomplicating it.
- If files were temporarily copied to Foundry for staging, reconcile them by committing on Enigma, pushing, then running `git pull --ff-only` on Foundry.
- Do not leave Foundry with uncommitted repo changes after a task. If Foundry is dirty, stop and cleanly reconcile it before continuing.

---

## Code Style

### Swift

- Swift 6.2 package/toolchain
- Swift 5.9+ language features such as macros and `@Observable`
- `async/await` over completion handlers
- `@MainActor` for all UI code
- No force unwrapping except IBOutlets
- `guard let` over nested `if let`
- 4-space indentation

### Naming

- Types: `PascalCase`
- Functions/variables/constants: `camelCase`
- Files match primary type: `FileListViewController.swift`

---

## Project Structure

```text
src/
├── Detours/                  # macOS app, with App, Windows, Panes and feature folders
├── Server/                   # Remote helper
├── Shared/                   # Shared process, PTY and archive support
├── RemoteOperationSupport/   # Operation records and filesystem contracts
├── FilesystemPrimitives/     # Native filesystem identity and commit primitives
├── ArchiveStreamBridge/      # C++ archive bridge
├── SevenZip/                 # Vendored archive codecs
├── QualificationSupport/     # Qualification root and evidence contracts
├── QualificationGuard/       # Qualification path guard
├── QualificationSMBMounter/  # Qualification SMB mount helper
└── LinuxStaticFoundationGuard/ # Static Linux helper shim
Tests/                       # XCTest, Swift Testing, automation and UI tests
resources/
├── docs/                     # Maintained references and documentation index
│   ├── architecture/         # Behavior and domain references
│   ├── testing/              # Runbook, matrix and qualification evidence
│   ├── release/              # Release and screenshot instructions
│   ├── design/               # Current positioning
│   ├── assets/               # Current public screenshots
│   └── archive/              # Dated audits, studies and investigations
├── specs/                    # Active specs and completed work under done
├── scripts/                  # Build, test, release and qualification tools
├── fixtures/                 # Qualification input files
├── icons/                    # Icon source and historical concepts
├── PreviewAssets/            # Bundled preview renderers
├── Servers/                  # Ignored generated helper binaries
└── Detours.entitlements      # App signing entitlements
.build/app/                  # Signed app bundle before delivery
.build/releases/             # Generated downloads and release notes
```

---

## Don't

- Add features not in the current spec
- Refactor working code unless asked
- Add comments to obvious code
- Create abstractions for single-use code
- Hardcode paths - use `~` or `FileManager.default.homeDirectoryForCurrentUser`

---

## CRITICAL: No Permanent Deletion

**NEVER use `deleteImmediately` or `FileManager.removeItem` for user files.**

All file deletion MUST:

1. Go to Trash via `FileManager.trashItem` or `NSWorkspace.recycle`
2. Support undo via `UndoManager`

The ONLY exception is the explicit "Delete Immediately" menu action which:

- Requires user confirmation dialog
- Is triggered ONLY by user explicitly choosing that action
- Must NEVER be called from undo handlers, cleanup code, or any automated flow

### `removeItem` rules for internal cleanup

`FileManager.removeItem` is allowed ONLY for files/directories the app itself created:

- **Partial archive files** (e.g. incomplete `.zip` being written) — safe to delete on cancel/error
- **`.detours-extract-*` temp directories** — use `removeAppCreatedDirectory()` which validates the prefix before deleting and refuses anything else
- **App-created wrapper directories** — tracked via `appCreatedExtractionDir` flag in extraction code; only directories created in the current operation are eligible
- **Guarded replacement fallback files** — when a volume cannot use Trash,
  Detours moves the displaced destination to a generated
  `.detours-replacement-*` sibling, restores it on rollback/undo, and removes
  only that generated fallback after the replacement commits

**NEVER pass a user-provided path to `removeItem`.** Extraction destinations, parent directories, download folders — these are user directories and must never be deleted by cleanup code.

If you find yourself wanting to permanently delete something, STOP and reconsider. Use trash instead.

---

## Competition

macOS dual-pane and power-user file managers. Use this for feature comparison when planning new features.

| App | Panes | AirDrop/Share | Archives | Themes | Folder Expansion | Undo | Filter | Git Status | Price |
| --- | ----- | ------------- | -------- | ------ | ---------------- | ---- | ------ | ---------- | ----- |
| **Detours** | 2 | Yes (Share menu, context menu) | Create + extract (ZIP, 7Z, TAR.*) | Quiet Pro: System, Light, Dark | Yes | Yes (per-tab) | Yes (in-place) | Yes | Free/OSS |
| **Marta** | 2 | No | Open/extract many formats | 5 built-in + custom | Yes | No | Yes | No | Free |
| **Commander One** | 2 | No | ZIP, RAR, 7Z, TAR, etc. | Light/Dark | Yes | No | Yes | No | Free / $30 Pro |
| **ForkLift** | 2 | Yes (Share menu) | ZIP, TAR, etc. | Light/Dark | Yes | Yes | Yes | Yes | $30 |
| **Path Finder** | 2 | Yes (Share menu + sidebar AirDrop panel) | ZIP, TAR, etc. | Customizable | Yes | Yes | Yes | No | $36/yr |
| **QSpace** | 2-12 | Yes (toolbar button, Stash Shelf, context menu) | Browse + extract via MacZip | Customizable | Yes | No | Yes | No | ~$25 |
| **Bloom** | Multi (12 layouts) | No | No | Native (light/dark) | No | Yes (Footprints) | Yes | No | $16 |

**Notes:**

- Marta is the closest competitor in the dual-pane keyboard-driven space but lacks AirDrop, undo, and git status
- ForkLift is the most feature-complete paid alternative with remote server support
- QSpace excels at multi-pane layouts (up to 12) and cloud/server integrations
- Bloom focuses on visual browsing and media operations; no traditional dual-pane
- Path Finder is subscription-based; most full-featured Finder replacement

---

## When Stuck

After 2-3 failed approaches, stop and research:

1. Search online for the specific issue
2. Check Apple developer docs
3. Look for Stack Overflow, Reddit discussions
4. Present findings and options

Don't keep trying random fixes. When Marco corrects the diagnosis, acknowledge it, investigate the evidence and continue the agreed work. Stop only if he asks to pause or a decision under the global rules blocks progress.

## Agent notes

- Claude local skills live in `~/.claude/skills/`. Other agents (Codex, Gemini) can reference these skill files directly.
