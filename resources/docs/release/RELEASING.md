# Releasing Detours

This document covers preparing signed release downloads and syncing to the public repo. The `$release` skill separately bumps the version, updates release notes and creates a local annotated tag. A local tag does not publish a download. Public pushes and uploads require an explicit publishing request.

## Repository Setup

- **Private repo (development)**: origin
- **Public repo (releases)**: `detours-app/detours` (public remote)

## One-time Setup

### Add public remote

```bash
git remote add public https://github.com/detours-app/detours.git
```

### Signing and notarization credentials

Foundry's login keychain contains the Developer ID Application identity and the `detours-notarize` profile. The Ansible `macos_build_host` role, applied by `playbooks/macos/build-host-bootstrap.yml` in the Ansible repo, provisions them from Doppler `infra/prd`. The keys are `FOUNDRY_DEVELOPER_ID_P12`, `FOUNDRY_DEVELOPER_ID_P12_PASSWORD`, `APPLE_DEVELOPER_APPLE_ID`, `APPLE_DEVELOPER_APP_SPECIFIC_PASSWORD` and `APPLE_DEVELOPER_TEAM_ID`. Do not paste credentials into shell commands or project files.

## Syncing to Public Repo

Publish from a clean `main` checkout only when requested. Development pushes go to `origin`. The `public` remote is the GitHub release repository.

## Creating a Release

Reconcile and commit the release documentation on Enigma. Push `main` to `origin`, then update the clean Foundry checkout. Foundry runs the release and stores its preflight confirmation under `.build`.

### Using the release script

Run the docs reconciliation before every release:

Invoke `$docs-update` on Enigma. From the checkout, push and sync.

```bash
cd ~/dev/apps/detours
git push origin main
ssh foundry 'cd ~/dev/detours && git pull --ff-only'
```

Then, in a Foundry terminal:

```bash
cd ~/dev/detours
resources/scripts/confirm-update-docs.sh
./resources/scripts/release.sh
```

The confirmation helper records the current clean commit after the docs pass. `release.sh` refuses to continue if the confirmation is missing, stale, or the worktree has uncommitted changes.

Run Detours builds on Foundry. The build script logs the executable it bundles. Compare the built and installed Mach-O UUIDs when checking delivery. Install the intact verified signed app on Enigma once at the end of the work and announce the relaunch first.

Background launchers preserve the normal shell's `PATH`, `LANG` and `LC_ALL`. The helper cache hash sorts paths using the inherited locale, so changing that locale can trigger a helper rebuild without a source change. Build, test and delivery jobs must never restart automatically on either machine. Do not use `launchctl submit` for one-time work. If a GUI-session job requires launchd, use `RunAtLoad=true` and `KeepAlive=false` and remove the registration after completion.

The script reads the version from the root `VERSION` file and:

1. Verifies the docs reconciliation confirmation for the current clean commit
2. Builds a universal release binary for Apple Silicon and Intel
3. Creates a DMG with the app and Applications symlink
4. Signs the DMG with the Developer ID Application identity
5. Notarizes the DMG with Apple (automated, ~5-15 min)
6. Staples the notarization ticket to the DMG
7. Writes `RELEASE_NOTES.md` from the latest changelog section
8. Tags the release as `v<version>`

The script prompts once to push `main` and the tag to `public`, then upload the DMG. Choose `y` only when publication was requested. Choosing `n` keeps the prepared download local. An existing version tag must point at the release commit. The docs preflight must also match that clean commit.

Signed app bundles stay under `.build/app`. Downloads, release notes and staging directories stay under `.build/releases/<version>`. The release flow leaves no generated files in the repository root.

## Release screenshots

Review the public images against the current interface before cutting the release. Use the existing guarded captures in [the screenshot process](screenshot-process.md) on a native 2x Foundry display. Capture the workspace and document previews with the release-scene case. Use the live Linux Quick Open case for recent places and remote search. Capture host suggestions without connecting. Export the completed result attachments and inspect every image at native pixel size and README size before replacing the public assets. Keep the original captures and apply only the approved corner-alpha mask.

The README and standalone guide use `resources/icons/Detours.png`, the approved lowercase "d" artwork. Regenerate the guide after updating its source images. Compare release notes with the latest published GitHub download as well as local tags so unpublished development versions are included.

## Version Numbering

- Format: `1.x.y`
- Increment `x` for new features
- Increment `y` for bug fixes
- Update version in the root `VERSION` file

## Pre-release Checklist

- [ ] Required focused checks pass on Foundry. The full suite follows the approval required by the testing runbook
- [ ] `$docs-update` run and `resources/scripts/confirm-update-docs.sh` completed for the release commit
- [ ] `resources/docs/CHANGELOG.md` has a section for this version and date. Add a versioned section for the release because the changelog has no "Unreleased" heading
- [ ] `VERSION` file bumped (single source of truth - build.sh reads this)
- [ ] Build succeeds in universal release mode and `lipo -archs` reports arm64 and x86_64
- [ ] DMG is Developer ID signed
- [ ] Notarization succeeds and staple validates
- [ ] Gatekeeper accepts the DMG and mounted app
- [ ] App launches and basic functionality works
- [ ] No debug logging left enabled

## Notarization Notes

Notarization is Apple's automated malware scan. Without it, users get "unidentified developer" and must right-click → Open. With it, the app opens normally.

Requires Apple Developer account ($99/year). No human review - fully automated.
