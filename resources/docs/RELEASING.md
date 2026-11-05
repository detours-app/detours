# Releasing Detours

This document covers preparing signed release downloads and syncing to the public repo. The `$release` skill separately bumps the version, updates release notes and creates a local annotated tag. A local tag does not publish a download; public pushes and uploads require an explicit publishing request.

## Repository Setup

- **Private repo (development)**: origin
- **Public repo (releases)**: `detours-app/detours` (public remote)

## One-time Setup

### Add public remote

```bash
git remote add public https://github.com/detours-app/detours.git
```

### Signing and notarization credentials

Foundry's build account owns the Developer ID Application identity and the `detours-notarize` keychain profile. The Ansible `macos_build_host` role, applied by `playbooks/macos/build-host-bootstrap.yml` in the Ansible repo, provisions them from Doppler `infra/prd`: `FOUNDRY_DEVELOPER_ID_P12`, `FOUNDRY_DEVELOPER_ID_P12_PASSWORD`, `APPLE_DEVELOPER_APPLE_ID`, `APPLE_DEVELOPER_APP_SPECIFIC_PASSWORD` and `APPLE_DEVELOPER_TEAM_ID`. Do not paste credentials into shell commands or project files.

## Syncing to Public Repo

Publish from a clean `main` checkout only when requested. Development pushes go to `origin`; `public` is the GitHub release repository.

## Creating a Release

Reconcile and commit the release documentation on Spectre, push `main` to `origin`, then update a clean Foundry checkout with `git pull --ff-only`. Run the preflight confirmation and the release itself on Foundry, which owns the build-sign-notarize toolchain and its local `.build` preflight marker.

### Using the release script

Run the docs reconciliation before every release:

On Spectre:

```bash
$update-docs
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

Every build runs on Foundry, including the delivery build. The build script asks Swift for the executable output directory using the same configuration and architecture arguments as the build, then logs the executable it bundles. It does not assume a fixed architecture-specific cache path. A matching app version alone does not prove that the installed executable is current: compare the built and installed Mach-O UUIDs when checking delivery. Install the intact verified signed app on Spectre once at the end of the work, without rebuilding or signing it again, and announce the single relaunch first.

Background launchers preserve the normal shell's `PATH`, `LANG` and `LC_ALL`. The helper cache hash sorts paths using the inherited locale, so changing that locale can trigger a helper rebuild without a source change. Build, test and delivery jobs must never restart automatically on either machine. Do not use `launchctl submit` for one-time work. If a GUI-session job requires launchd, use `RunAtLoad=true` and `KeepAlive=false` and remove the registration after completion.

The script reads the version from the root `VERSION` file and:

1. Verifies the `$update-docs` preflight for the current clean commit
2. Builds the release binary
3. Creates a DMG with the app and Applications symlink
4. Signs the DMG with the Developer ID Application identity
5. Notarizes the DMG with Apple (automated, ~5-15 min)
6. Staples the notarization ticket to the DMG
7. Writes `RELEASE_NOTES.md` from the latest changelog section
8. Tags the release as `v<version>`

The script prompts once to push `main` and the tag to `public`, then upload the DMG. Choose `y` only when publication was requested; `n` leaves the prepared download local. An existing version tag must point at the release commit or the script refuses it; the docs preflight must also match that clean commit.

## Version Numbering

- Format: `1.x.y`
- Increment `x` for new features
- Increment `y` for bug fixes
- Update version in the root `VERSION` file

## Pre-release Checklist

- [ ] Required focused checks pass on Foundry; a full suite runs only with the approval required by the testing runbook
- [ ] `$update-docs` run and `resources/scripts/confirm-update-docs.sh` completed for the release commit
- [ ] `resources/docs/CHANGELOG.md` has a section for this version and date; the changelog is versioned-only, so the release adds the section and there is no "Unreleased" heading to retitle
- [ ] `VERSION` file bumped (single source of truth - build.sh reads this)
- [ ] Build succeeds in release mode
- [ ] DMG is Developer ID signed
- [ ] Notarization succeeds and staple validates
- [ ] Gatekeeper accepts the DMG and mounted app
- [ ] App launches and basic functionality works
- [ ] No debug logging left enabled

## Notarization Notes

Notarization is Apple's automated malware scan. Without it, users get "unidentified developer" and must right-click → Open. With it, the app opens normally.

Requires Apple Developer account ($99/year). No human review - fully automated.
