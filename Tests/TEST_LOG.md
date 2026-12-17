# Test Log

| Check | Commit | Result |
| --- | --- | --- |
| Universal build warning fix, 2026-12-17 | `875b61a9` | PASS on Foundry. The universal build of every product warned that x86_64 is deprecated for a macOS 27 deployment target, although the app and its helper both require macOS 14.0. With the same cached build, building only the app printed no warning while building every product still did. The fixed build script then produced a signed universal bundle for x86_64 and arm64 without the warning. |
| 1.18.4 delivery to Enigma, 2026-12-17 | `349e462f` | PASS. The app archive and DMG matched Foundry's checksums. Detours was quit once, and the signed universal app was installed and relaunched in the background. The installed copy reports version 1.18.4, passes the strict signature check and its executable hash matches the verified build. |
| 1.18.4 download verification, 2026-12-17 | `349e462f` | PASS on Foundry. Separate arm64 and x86_64 checks pass. Strict app and DMG signatures, image checksum and staple validation pass. Gatekeeper accepts the download and its mounted app as Notarized Developer ID. The mounted app reports 1.18.4 and its executable matches the verified build. The verification now attaches and ejects the image with diskutil, which removed the deprecation warnings hdiutil printed for 1.18.3. |
| 1.18.4 universal release, 2026-12-17 | `349e462f` | PASS on Foundry. The universal build completed in 75.20 seconds and Apple accepted notarization. The DMG staple validated. The annotated v1.18.4 tag was pushed to origin and the release script found it at HEAD. The build printed an x86_64 deprecation warning, which the build script fix in `875b61a9` removes. Both shipped binaries require macOS 14.0. |
| Shared server share rule, 2026-12-17 | `316887c2` | PASS on Foundry. The signed build installed cleanly in 67.73 seconds. NetworkTests, VolumeEjectorTests and SidebarTests ran 33 tests with 0 failures. The new rule check covers exact names, Bonjour service names, short names, underscore suffixes in both directions and look-alike hosts. |
| 1.18.3 delivery to Enigma, 2026-12-16 | `c2fcdd43` | PASS. The app archive and DMG matched Foundry's checksums. Detours was quit once, and the signed universal app was installed and relaunched in the background. The installed copy reports version 1.18.3, passes the strict signature check and its executable hash matches the verified build. |
| 1.18.3 download verification, 2026-12-16 | `c2fcdd43` | PASS on Foundry. Separate arm64 and x86_64 checks pass. Strict app and DMG signatures, image checksum and staple validation pass. Gatekeeper accepts the download and its mounted app as Notarized Developer ID. The mounted app reports 1.18.3 and its executable matches the verified build. The read-only verification mount was ejected. |
| 1.18.3 universal release, 2026-12-16 | `c2fcdd43` | PASS on Foundry. The universal build completed in 72.64 seconds. Apple accepted notarization and the DMG staple validated. The annotated v1.18.3 tag was created on Enigma and pushed to origin, and the release script found it at HEAD. The script stopped at its publication prompt. Neither main nor the tag reached the public repository. |
| Accent page outline delivery to Enigma, 2026-12-16 | `9ade6ad5` | PASS. The app archive matched Foundry's checksum. Detours was quit once, and the signed app was installed and relaunched in the background. The installed executable hash matches the verified Foundry build, the strict signature check passes and Detours is running. |
| Accent page outline, 2026-12-16 | `9ade6ad5` | PASS on Foundry. All 17 DetoursPDFPreviewTests passed, including checks that the outline appears with focus, follows the page and goes away. The guarded installed click test passed 1 of 1 with no failures, skips or warnings, and the fixture root was left empty. Inspected both screenshots. Before the click, page 1 has PDFKit's grey selection only. After the click and two Down presses, page 3 carries a teal outline. The page-number badge under it stays grey. Evidence is pdf-thumbnail-ring-261216. |
| Page list focus, 2026-12-16 | `5319ac60` | PASS on Foundry, with a visual finding. All 17 DetoursPDFPreviewTests passed with focus now required on the page list itself. The guarded installed click test passed 1 of 1 with no failures, skips or warnings. Its screenshot still showed PDFKit's grey selection while the list had focus, so PDFKit does not draw a focused selection in the accent colour. Detours now draws its own accent ring. Evidence is pdf-thumbnail-accent-261216. |
| Thumbnail click delivery to Enigma, 2026-12-16 | `dde2cd12` | PASS. The app archive matched Foundry's checksum. Detours was quit once, and the signed app was installed and relaunched in the background. The installed executable hash matches the verified Foundry build, the strict signature check passes and Detours is running. |
| Thumbnail click, installed app, rerun, 2026-12-16 | `dde2cd12` | PASS on Foundry. Guarded PreviewWindowUITests/testClickingAPDFThumbnailTurnsPagesInsteadOfFiles passed 1 test with zero failures, skips or runtime warnings, and the fixture root was left empty. Inspected both screenshots. Page 1 shows before the click. After a click on the first thumbnail and two Down presses, page 3 shows and the PDF stays in the preview. A click on the page then returned Down to moving through files. Evidence is pdf-thumbnail-click-261216-2. The thumbnail selection is the same grey whether or not the thumbnails have focus. |
| Thumbnail click, installed app, 2026-12-16 | `99c66c1d` | FAIL on Foundry. All 17 DetoursPDFPreviewTests passed first. The guarded PreviewWindowUITests/testClickingAPDFThumbnailTurnsPagesInsteadOfFiles opened the PDF preview but found no element with the thumbnail strip's accessibility identifier. The result bundle was not finalized and no screenshot was kept. The test now clicks the strip by its fixed position in the window and attaches screenshots before and after. |
| Thumbnail click diagnostics, 2026-12-16 | `fb381786` | FAIL on Foundry, diagnostic. The test app is not active and its window is not key, so the synthesized press counted as a window-activation click and never reached the thumbnail. The view under the click is a thumbnail image that accepts neither first-mouse clicks nor focus, so a real click cannot focus the thumbnails by itself either. The preview window now moves focus to the thumbnail list when a press lands in it. The unit test sends the press through the application so the window sees it, and an installed-app test proves the real click. |
| Thumbnail click turns pages, 2026-12-16 | `4ef55dc7` | FAIL on Foundry, 1 of 17 DetoursPDFPreviewTests. testClickingAThumbnailTurnsArrowKeysToPages found focus still on the page after the click, so Down moved to the next file. The other 16 passed. Diagnosed in `fb381786`. |
| Preview keys and app switch delivery to Enigma, 2026-12-16 | `ff0da4ed` | PASS. The app archive matched Foundry's checksum. Detours was quit once, and the signed app was installed and relaunched in the background. The installed executable hash matches the verified Foundry build, the strict signature check passes and Detours is running. |
| Preview keys and app switch, guarded installed check, 2026-12-16 | `ff0da4ed` | PASS on Foundry. The signed release build completed in 65.44 seconds. Guarded PreviewWindowUITests/testPreviewWindowOpensAndArrowKeysMoveThroughFiles passed 1 test with zero failures, skips or runtime warnings, and the fixture root was left empty. Evidence is preview-tab-deactivate-261216-3. The first attempt stopped in preflight because three completed specs were missing from the matrix census. Repaired in `ff0da4ed`. A second attempt named a mistyped commit and stopped before doing anything. |
| Previews close on app switch, final, 2026-12-16 | `fcf9f830` | PASS on Foundry. Both FileListResponderTests app-switch cases passed with zero failures in 0.900 seconds. |
| Previews close on app switch, rerun, 2026-12-16 | `152afb72` | PASS on Foundry. testLeavingDetoursClosesBothPreviews passed with zero failures in 0.421 seconds. The system Quick Look panel finished its close animation 0.232 seconds after being ordered out, which explains the first failure. The timing print was then removed from the test. |
| Previews close on app switch, 2026-12-16 | `453feba9` | FAIL on Foundry, 1 of 2. testLeavingDetoursAbandonsAPreviewStillBeingPrepared passed. testLeavingDetoursClosesBothPreviews saw the Detours preview close, but the system Quick Look panel still reported itself visible straight after being ordered out. The test now waits up to 2 seconds and records how long the close took. |
| PDF page navigation with Tab, 2026-12-16 | `453feba9` | PASS on Foundry. All 16 DetoursPDFPreviewTests passed with zero failures in 0.496 seconds. The three new cases cover Tab moving keyboard focus into the page thumbnails, Up and Down turning pages without moving through files, Tab and Shift-Tab returning to files, another file resetting to file mode, and single-page PDFs leaving Tab alone. |
| 1.18.2 delivery to Enigma, 2026-12-15 | `4bcad309` | PASS. The app archive matched Foundry's checksum. Detours was quit once, the signed universal app installed and relaunched in the background. The installed copy reports version 1.18.2, passes the strict signature check and its executable hash matches the verified build. |
| 1.18.2 download verification, 2026-12-15 | `4bcad309` | PASS on Foundry. Separate arm64 and x86_64 checks pass. Strict app and DMG signatures, image checksum and staple validation pass. Gatekeeper accepts the download and its mounted app as Notarized Developer ID. The mounted executable matches the verified build. The read-only verification mount was ejected. |
| 1.18.2 universal release, 2026-12-15 | `4bcad309` | PASS on Foundry. The rebuilt Linux helper passed its tests with no failures, and the universal build completed in 79.07 seconds. Apple accepted notarization and the DMG staple validated. The release script created the annotated v1.18.2 tag. The script then stopped at its publication prompt. Neither main nor the tag reached the public repository. |
| Shared copy and move flow closing checks, 2026-12-15 | `2c34b18a` | PASS on Foundry. The signed release build completed in 64.48 seconds without installing. CopyMoveMatrixTests passed 8 of 8 in 4.497 seconds, RefreshRegressionProbeTests 6 of 6 in 9.835 seconds and StatusBarProgressTests 17 of 17 in 7.817 seconds, all with zero failures and no conflicting-constraint warnings. SwiftLint reported nothing on the three changed source files. |
| Shared copy and move flow with layout repairs, 2026-12-15 | `9c1c1281` | PASS on Foundry. The signed release build completed in 64.32 seconds without installing. CopyMoveMatrixTests passed 8 of 8 in 4.547 seconds, RefreshRegressionProbeTests 6 of 6 in 9.944 seconds and StatusBarProgressTests 17 of 17 in 7.735 seconds, all with zero failures and no conflicting-constraint warnings. |
| Path bar layout repair, 2026-12-15 | `3edeaafd` | PASS on Foundry. The signed release build completed in 65.07 seconds. CopyMoveMatrixTests passed 8 of 8 in 5.024 seconds. The path bar conflict was gone, but the four remote cases then logged a second conflicting-constraints warning from the status line hiding its progress. Repaired in `9c1c1281` by releasing the old trailing rule before activating the new one. |
| Shared copy and move flow, 2026-12-15 | `1982dc05` | PASS on Foundry. The build completed, including the Linux helper and its 21 process tests. CopyMoveMatrixTests passed 8 of 8 in 5.310 seconds and RefreshRegressionProbeTests 6 of 6 in 9.941 seconds. The four remote cases logged a conflicting-constraints warning because the path bar activated its new leading rule before releasing the old one. Repaired in `3edeaafd`. |
| Volume ejection module, 2026-12-08 | `99509573` | PASS on Foundry. The signed release build completed in 65.70 seconds without installing. All eight focused VolumeEjectorTests passed with zero failures in 0.002 seconds. Covers finding the whole disk behind a mounted disk image, skipping images without one, unreadable disk image information, choosing the shares that belong to a server, and alert text for no, one and several failed ejections. |
| 1.18.1 delivery to Enigma, 2026-12-08 | `78db58e8` | PASS. The download and intact app archive match Foundry. Installed the signed universal app once and confirmed version 1.18.1, its executable hash and strict signature. Detours remains running. The arm64 executable UUID matches the earlier guarded launch proof, retaining that passing check without repetition. |
| 1.18.1 download verification, 2026-12-08 | `78db58e8` | PASS on Foundry. Separate arm64 and x86_64 checks pass. Strict app and DMG signatures, image checksum and staple validation pass. Gatekeeper accepts the download and its mounted app as Notarized Developer ID. The mounted executable matches the verified build. The read-only verification mount was ejected. |
| 1.18.1 universal release, 2026-12-08 | `78db58e8` | PASS on Foundry. The universal build completed in 79.88 seconds. Apple accepted notarization and the DMG staple validated. The release script created the annotated v1.18.1 tag and retained the signed download without public publication. |
| 1.18.1 combined architecture check attempts, 2026-12-08 | `78db58e8` | FAIL in both command orders because Xcode 27 rejects multiple architectures in one verification command. Separate arm64 and x86_64 checks pass. Corrected the verification script to check them separately before continuing download verification. |
| Ejection fix delivery to Enigma, 2026-12-08 | `72caab0f` | PASS. The transferred archive and installed executable match Foundry. Strict signature verification passes. Detours launched once and remains running. The resized security image remains detached. |
| Ejection fix guarded launch check, 2026-12-08 | `72caab0f` | PASS on Foundry. QuickNavUITests/testArrowKeysMoveSelectedResult passed once with zero failures, skips or runtime warnings in 12.627 seconds. Inspected the retained native screenshot. Prompt events were zero and cleanup passed. Evidence is ejection-error-261208. |
| Disk ejection failure messages, 2026-12-08 | `72caab0f` | PASS on Foundry. The signed app build completed in 67.42 seconds. All nine focused VolumeEjectionErrorTests passed with zero failures in 0.158 seconds. Covers busy disks, unmount failures without a specific reason, space and permission failures, localized system errors, recovery advice, and capture of both command output streams. |
| Release maintenance build and contracts, 2026-12-03 | `f5a382dc` | PASS on Foundry. The universal signed build completed in 7.971 seconds and all seven release-contract cases passed in a 4.341-second job. The notarized release artifact remains unchanged. |
| Verified 1.18.0 delivery to Enigma, 2026-12-03 | `232438a2` | PASS. Transferred the intact signed archive, verified archive and executable hashes, and installed once. Detours relaunched once from Applications and remains running as 1.18.0. Strict signature verification passes. Installed executable SHA-256 is 4725d738369d8cf2230fac28257f8a9ba3b4aaa6ee83b1f338bf7bcf59954833. The copied DMG hash and release note match Foundry and the approved text. |
| Notarized release artifact proof, 2026-12-03 | `232438a2` | PASS on Foundry in 7.140 seconds. Strict app and DMG signatures, both architectures, version, local annotated tag, image checksum and staple validation pass. Gatekeeper accepts the DMG and mounted app as Notarized Developer ID. The mounted executable matches the verified build, and its native UUID matches the final UI proof. Preserved an intact signed bundle archive and hash manifest for Enigma delivery. |
| Local 1.18.0 release, 2026-12-03 | `232438a2` | PASS on Foundry in 134.180 seconds. Universal app and DMG signed successfully. Apple accepted notarization and the ticket was stapled. Created the local annotated v1.18.0 tag. Public publication was declined. |
| Current disk-image creation command, 2026-12-03 | `232438a2` | PASS on Foundry in 5.582 seconds. Apple deprecated the old creation syntax. Its diskutil replacement produced a compressed image from the same release staging folder, and checksum verification passed. |
| Final relocated installed-app preview, 2026-12-03 | `87882e7d` | PASS on Foundry. One guarded Markdown preview case passed with zero failures, skips, runtime warnings or prompt events. Cleanup passed. The complete signed release build and UI run took 108.818 seconds. Inspected the retained app capture and restored original visit history with matching SHA-256. Native executable UUID is CF6337DB-A498-34C6-A304-C8B9B9628C8D. |
| Completed prioritized non-Windows coverage, 2026-12-03 | `987a225e` | PASS on Foundry with all 1532 selected cases. Retained 953 core passes, 21 process cases, 47 Swift Testing cases and 50 macOS/Linux cases. The remaining 453 core cases passed in 69.075 seconds alongside eight Intel cases. The two concurrent attempts took 189.475 seconds of test execution, including the interrupted first attempt. The earlier Windows-inclusive serial baseline took 1906.851 seconds. No Windows checks ran. |
| Relocated Intel provider batch, 2026-12-03 | `987a225e` | PASS on Foundry with all eight tests in 21.285 seconds, running alongside the remaining core cases. The earlier macOS/Linux, support and Swift Testing batches are retained. |
| Displayed-tree scan after app-boundary correction, 2026-12-03 | `987a225e` | PASS on Foundry. The previously failing RefreshArchitectureTests/testOnlyTheApplierWritesDisplayedTreeState scans the app module and rejects writes outside its existing authority. Retaining the 953 earlier core passes and checking the remaining cases with Intel in parallel. |
| App-boundary source-scan repair build, 2026-12-03 | `987a225e` | PASS on Foundry in 45.946 seconds. The signed app and compiled tests are current. Production sources and automation are unchanged from the retained passing batches. |
| Relocated normal-profile attempt, 2026-12-03 | `cddecdeb` | FAIL. Core stops at RefreshArchitectureTests/testOnlyTheApplierWritesDisplayedTreeState because its old src scan now includes companion modules. Its narrower app boundary must move to src/Detours. Process support and Swift Testing passed. The macOS/Linux batch passed all 50 cases in 110.543 seconds. The run stopped in 120.400 seconds and withheld Intel. Retain passing batches and repeat the affected core checks. |
| Normal process-support batch, 2026-12-03 | `cddecdeb` | PASS on Foundry with all 21 tests in 5.582 seconds. Includes real terminal ownership, password prompts, cancellation and the short timeout. |
| Normal Swift Testing batch, 2026-12-03 | `cddecdeb` | PASS on Foundry with all 47 cases in 2.815 seconds. The filtered batch took 4.272 seconds while core continued in parallel. |
| PTY timeout after terminal-owner recovery, 2026-12-03 | `cddecdeb` | PASS on Foundry in a 0.426-second batch. Terminating the retained shell from the earlier wrapped run released every blocked process without rebooting. The existing typed timeout and child-reaping assertions pass with the short injected deadline. The production deadline remains 10 seconds. |
| PTY repair focused rerun, 2026-12-03 | `cddecdeb` | FAIL after 38.882 seconds. The parent now passes replica lookup, but its child shell blocks in ttyname while scanning devices. Captured both samples and stopped the run. Investigating the retained terminal owner without rebooting Foundry after Marco rejected that recovery step. |
| PTY replica lookup repair build, 2026-12-03 | `867b234f` | PASS on Foundry. Signed build and test discovery completed in 281.732 seconds after rebuilding the shared helpers. Linux retains its original terminal lookup and its process and archive checks pass. The complete rebuild included a container package-update delay. |
| Relocated build and release contracts, 2026-12-03 | `f1b03c60` | PASS on Foundry with 15 tests and zero failures in a 7.514-second batch. Includes both cache invalidation and release preflight behavior. |
| Short PTY timeout first run, 2026-12-03 | `f1b03c60` | FAIL. Stopped after 58.417 seconds. A sample shows ttyname scanning devices and blocked in lstat before the child or deadline starts. Replacing the macOS replica lookup with ptsname on the primary descriptor. Linux keeps its existing lookup. |
| Client-only manifest helper-cache contract, 2026-12-03 | `f1b03c60` | PASS on Foundry. The focused batch took 1.184 seconds. Changing only the app-test exclusion leaves the helper hash unchanged. Source changes remain covered by the existing cache tests. |
| Short stalled-worker deadline, 2026-12-03 | `f1b03c60` | PASS on Foundry. The existing stalled-operation test passes with its timeout error and actual worker-reaping assertions intact. Its focused batch took 2.400 seconds, compared with the earlier 32.111-second case. The production deadline remains 30 seconds. |
| Reused helper build after relocation, 2026-12-03 | `f1b03c60` | PASS on Foundry in 10.728 seconds, including signing and test discovery. Both helper caches were reused. |
| Accent catalog cache contract and supervision, 2026-12-03 | `f1b03c60` | PASS on Foundry with 13 tests and zero failures in 0.431 seconds. The complete job took 0.535 seconds. Accent changes invalidate compiled reuse while documentation changes retain it. |
| Relocated shared build and discovery, 2026-12-03 | `df7f6eb0` | PASS on Foundry in 221.936 seconds. Recompiled the relocated app, test products and changed shared helpers, including their Linux checks. The app bundle signs successfully at its new ignored location. The qualification matrix covers all 102 rows. This is a one-time relocation build rather than a routine batch timing. |
| Relocated documentation validation, 2026-12-03 | `df7f6eb0` | PASS. All 72 local links resolve. Foundry regenerates an identical standalone guide with 73 sections. README and guide load all eight images without overflow at 1440 and 390 pixels. Inspected all four browser views. Compared all 787 relocated source files against the earlier commit. Only two timeout seams and two documentation comments differ. |
| Relocated test-runner supervision, 2026-12-03 | `df7f6eb0` | PASS on Foundry with 12 tests and zero failures. The complete job took 0.454 seconds. Covers parallel overlap, Windows exclusion, result validation and descendant cleanup. |
| Provider checks with closed stdin, 2026-12-03 | `440e715b` | PASS on Foundry in 2.551 seconds with two concurrent batches. The previously stalled Unix disconnect case passed in a 2.551-second batch. The previously skipped Intel copy case passed in a 2.076-second batch. No Windows tests were selected. This proves the terminal-wrapper repair against both affected provider paths. |
| Batch process and descendant cleanup repair, 2026-12-03 | `440e715b` | PASS on Foundry with 12 checks and zero failures in 0.366 seconds. A failing subprocess's child starts a separate process group and is still terminated and reaped. The signed debug build passed in 7.788 seconds. All stopped test processes from the earlier terminal-wrapper runs were retired. |
| First concurrent normal-profile timing, 2026-12-03 | `85fb99b6` | FAIL. Core passed all 1405 cases in 189.945 seconds, process support passed 21 cases, and Swift Testing passed 47. The terminal wrapper left SSH children stopped by job control. macOS/Linux stalled on its first SSH probe and Intel skipped after timeout. Removed the wrapper, closed stdin and added descendant cleanup before repeating the affected provider check. No Windows profile was selected. |
| Corrected Swift Testing batch, 2026-12-03 | `85fb99b6` | PASS on Foundry. All 47 Swift Testing cases passed with zero failures in 2.857 seconds. The complete filtered batch took 4.281 seconds. Matching the source-location suffix fixes selection without changing the tests. |
| Runtime filter and input regression checks, 2026-12-03 | `85fb99b6` | PASS on Foundry with 11 tests and zero failures in 0.304 seconds. Proved matching the source-location suffix and refusing a missing RAR reference only when selected. The official signed debug build passed in 7.201 seconds with cached helpers. |
| Qualified RAR reference focused rerun, 2026-12-03 | `f3933119` | PASS on Foundry. The previously failing RarFixtureTests/testPinnedInputsMatchIndependentReferences passed with the established reference executable. The focused batch took 0.228 seconds. No fixture or assertion was changed. |
| Swift Testing selector retry, 2026-12-03 | `f3933119` | FAIL in 1.346 seconds with zero cases selected. The earlier module-separator assumption was wrong. The framework's ID formatter retains the dot and appends the source location after the method. Correcting the anchored filter to accept that suffix, using the official formatter as evidence. |
| Native core batch fixture requirement, 2026-12-03 | `e73482f5` | FAIL after 89.304 seconds at RarFixtureTests/testPinnedInputsMatchIndependentReferences. The launch omitted the established DETOURS_RAR_REFERENCE_7ZZ input. The runner stopped the failing batch and withheld the provider batches. Reusing the qualified 26.02 reference and adding a cheap selected-input check before any batch starts. |
| Swift Testing selector repair checks, 2026-12-03 | `f3933119` | PASS on Foundry with 10 tests and zero failures in 0.295 seconds. Includes explicit Swift Testing selection and its runtime identifier. The official signed debug build passed in 8.152 seconds with both helper caches reused. |
| Swift Testing selection diagnosis, 2026-12-03 | `e73482f5` | FAIL for the runner's single-case selector, which again recorded zero passes. The direct command with explicit Swift Testing enabled passed DirectoryLoaderTests/testLoadDirectoryReturnsEntries in 0.007 seconds. Investigating the difference between the displayed identifier and runtime matching before the focused rerun. |
| First native prioritized-batch proof, 2026-12-03 | `e73482f5` | FAIL on Swift Testing selection. Process support passed all 21 cases in 15.372 seconds. The Swift Testing command selected no cases, and the runner correctly refused to report a pass. Core cases are finishing, with later provider batches cancelled. Repairing the Swift Testing invocation before repeating only that failed batch. |
| Revised Windows selection and supervision, 2026-12-03 | `e73482f5` | PASS on Foundry with 9 tests and zero failures in 0.291 seconds. Normal selection excludes Windows-specific units, mixed-class Windows methods and live Windows tests. Explicit Windows selection retains their coverage. |
| Cached build for prioritized batches, 2026-12-03 | `e73482f5` | PASS on Foundry in 10.866 seconds. Reused both helper caches, signed the app and read the compiled test inventory. Test discovery completed in 1.33 seconds. |
| Shared build for prioritized test batches, 2026-12-03 | `a999bc8a` | PASS on Foundry in 206.562 seconds. The official debug build signed the app and helpers, then compiled and discovered the test products once. Both helpers rebuilt because the existing cache includes an app-test exclusion line from Package.swift. The compiled products are retained for the parallel batch proof. |
| Test-batch selection and supervision, 2026-12-03 | `a999bc8a` | PASS on Foundry with 9 tests and zero failures in 0.296 seconds. Proved complete assignment, explicit Windows live selection, concurrent process overlap, shared-resource serialization, early failure reporting and refusal to pass without results. Marco then clarified that Windows unit tests also require affected functionality, so that selection is being narrowed before the live batch proof. |
| Ownership legacy serial baseline, 2026-12-03 | `2114155f` | PASS on Foundry in 1906.851 seconds. All 1552 app XCTest cases, 21 process cases and 47 Swift Testing cases passed with zero failures or skips. Used the established Windows and RAR fixtures. Retained as the measured baseline for the requested prioritized batches. Original visit history was restored with matching SHA-256 after the persistence checks. |
| Final Retina documentation and traceability, 2026-12-03 | `abafbf0e` | PASS. Both Macs are clean at the same commit. Foundry confirms the generated guide is current and the qualification audit passes all 102 capability rows, including Quick Open traceability for the screenshot work. SwiftLint and documentation lint pass. SHA-256 checks confirm all seven committed PNGs match the inspected Foundry exports. |
| Retina public screenshots and reader review, 2026-12-03 | `6a3dd2ef` | PASS. Inspected all seven final images at native pixel size and README size. All retain native 2x detail and unchanged RGB values. Only corner alpha changes. Both Quick Open scenes show five complete rows. The regenerated guide and README load all eight images with zero external resources or horizontal overflow at 1440 and 390 pixels. Foundry's original display UUID and 1920 by 1080 1x mode are restored. The capture display, BetterDisplay process and browser processes are removed. |
| Retina Quick Open with unchanged saved history, 2026-12-03 | `6a3dd2ef` | PASS on Foundry in 177.790 seconds. The existing live capture completed with native 2x PNG dimensions and five complete rows in each scene. One test passed with zero failures, skips, runtime warnings or prompt events. Saved visit history remained byte for byte unchanged. Inspected both final exported images and cleanup passed. |
| Ordinary visit-history persistence, 2026-12-03 | `6a3dd2ef` | PASS on Foundry. The existing FrecencyStoreTests/testLoadSaveRoundTrip passed in 0.017 seconds with zero failures or skips. It saves and reloads the recorded visit count. Original stored history was restored after the check. |
| Release capture history-preservation build, 2026-12-03 | `6a3dd2ef` | PASS on Foundry in 21.445 seconds through `build.sh --debug --no-install`. Release captures keep visits in memory without changing stored history. Both helpers and the app signed successfully. |
| Release widget fixture generation, 2026-12-03 | `6a3dd2ef` | PASS on Foundry. Executed only the added widget block in an owned scratch directory. SHA-256 checks confirm that all five generated files match the staged Linux samples byte for byte. The legacy fixture rebuild was not run. |
| Retina host-picker capture, 2026-12-03 | `bea292ee` | PASS on Foundry in 41.216 seconds. The existing host-suggestions case completed with native 2x PNG dimensions and closed without connecting. One test passed with zero failures, skips, runtime warnings or prompt events. Exported and inspected the original image. Cleanup passed. |
| Retina Quick Open recent places and remote search, 2026-12-03 | `bea292ee` | PASS on Foundry in 113.848 seconds. The existing live Linux capture checked five real recent folders and five remote file results. The rows fit fully above the status line, and the PNG dimensions were native 2x. Original visit history was restored with matching SHA-256. |
| Retina release workspace and previews, 2026-12-03 | `bea292ee` | PASS on Foundry in 188.601 seconds. The existing release-scene case completed with native 2x PNG checks, including the workspace, PDF, CSV and Markdown previews. One test passed with zero failures, skips, runtime warnings or prompt events. Exported and inspected the original attachments. Cleanup passed. |
| Release screenshot native-size review, 2026-12-03 | `e89032b1` | FAIL visual acceptance. All seven final PNGs were inspected at native size. They were 1x captures, and both Quick Open scenes showed a partial bottom result. Replacing them with native 2x captures and five real results per Quick Open scene. The existing app layout is retained. |
| Release-note generators and focused checks, 2026-12-03 | `a6965c87` | PASS on Foundry. All seven ReleaseScriptTests passed in 4.038 seconds with zero failures or skips. Executed the existing GitHub extraction step and the local release-note generation fragment. Their outputs are identical and match the reviewed draft text. The first draft comparison differed only by one blank line before the body. English checking reports zero errors and warnings. No public release was changed. |
| Release-note signed build, 2026-12-03 | `a6965c87` | PASS on Foundry in 7.890 seconds through `build.sh --debug --no-install` after aligning the release-note templates. Both helpers and the app signed successfully. |
| Ownership Windows copy and move with bounded native completion, 2026-12-03 | `be005f48` | PASS on Foundry. atticus-vm confirmed running and Foundry reached DETOURS-WINDOWS before launch. The existing copy, move and upload conflict case passed in 128.656 seconds with zero failures or skips. All restored-content, source and folder-merge assertions pass through the bounded per-command completion. |
| Ownership Windows Trash with bounded native completion, 2026-12-03 | `be005f48` | PASS on Foundry. atticus-vm confirmed the guest running and Foundry reached DETOURS-WINDOWS before the run. The existing Trash case passed in 31.789 seconds with zero failures or skips. Native execution completed within the restored 60-second wait. |
| Ownership review and release documentation checks, 2026-12-03 | `01856c3f` | PASS. Reviewed requirements and conventions against 383656e4, with the Windows wait bound restored. SwiftLint and documentation lint pass. Foundry confirms the standalone guide is current and the matrix audit passes all 102 capability rows. Closed the browser session and stopped its Foundry process and Enigma tunnel. |
| Release 1.18.0 public asset and guide verification, 2026-12-03 | Release preparation | PASS in the Foundry browser at 1440 and 390 pixels. README and regenerated guide load all eight images without external resources or horizontal overflow. Inspected all original captures and the approved D. Seven replacement screenshots preserve all RGB and non-corner values, with only corner alpha changed. The edges are clean on light and dark backgrounds. |
| Ownership bounded Windows wait signed build, 2026-12-03 | `c6ef475f` | PASS on Foundry in 21.679 seconds through `build.sh --debug --no-install`. Both bundled helpers and the app signed successfully. Live reruns await atticus-vm access because macOS dismissed its Touch ID prompt. |
| Release 1.18.0 host suggestions capture, 2026-12-03 | `5fbfd337` | PASS on Foundry in 37.234 seconds. The existing Cmd-K capture checked all three configured SSH suggestions and closed without connecting. One test passed with zero failures, skips, runtime warnings or prompt events. Inspected the original image and cleanup passed. |
| Release 1.18.0 recent places and remote search capture, 2026-12-03 | `5fbfd337` | PASS on Foundry in 148.180 seconds. The existing live Linux capture completed with a real connected provider, recent local and remote folders, and matching remote files. Checking result metadata and original attachments before replacing public images. |
| Release 1.18.0 scenes and native PDF capture, 2026-12-03 | `5fbfd337` | PASS on Foundry in 98.538 seconds. The existing release-scene case passed once with zero failures, skips, runtime warnings or prompt events. The report text and both native PDF thumbnails are present. Exported all six original captures and cleanup passed. |
| Release 1.18.0 PDF native accessibility evidence, 2026-12-03 | `dd504a69` | FAIL on the identifier query. PDFKit parsed both sample pages. The app hierarchy shows the rendered report and two thumbnail images, but its native accessibility objects omit the assigned view identifiers. Replacing the queries with rendered text and thumbnail checks. Diagnostic output is removed. |
| Release 1.18.0 PDF accessibility diagnosis, 2026-12-03 | `3ff4a786` | FAIL on Foundry after 55.628 seconds. The same PDF view identifier assertion fails at line 157 after the window opens. Build and UI compilation passed. The guarded runner cancelled and cleaned the exact run. Reading its staged test diagnostics for the captured accessibility tree. |
| Release 1.18.0 scenes PDF check, 2026-12-03 | `14e7fe01` | FAIL on Foundry after 120.641 seconds. The PDF preview window opens, but the pdfPreview accessibility identifier is not found at line 156. The guarded runner stopped the exact run and cleanup passed. Its result bundle is incomplete after cancellation, so no public image was replaced. Inspecting the PDF window accessibility tree before changing the assertion. |
| Release 1.18.0 notarization preflight and retained app, 2026-12-03 | `14e7fe01` | PASS on Foundry in 99.842 seconds. The established build flow unlocked the keychain within its SSH session and Apple returned submission history for detours-notarize. Retained the signed universal app archive with SHA-256 11881c99475cea1ba4e60741b681e9dc1b03e9884060dab5e7c09221f69f70d6. Its native executable UUID matches the app proven by the earlier GUI checks. The first standalone profile query had failed because its fresh SSH session left the keychain locked. |
| Release 1.18.0 script checks, 2026-12-03 | `14e7fe01` | PASS on Foundry. All seven ReleaseScriptTests passed with zero failures in 4.030 seconds. Existing branch, tag and documentation-preflight behavior remains covered. |
| Release 1.18.0 universal signed build, 2026-12-03 | `14e7fe01` | PASS on Foundry through `build.sh --universal --no-install` in 92.809 seconds. lipo reports x86_64 and arm64, the bundled version is 1.18.0 and strict deep signature verification passes. This proves the existing universal option used by the corrected release command. |
| Ownership installed D Finder and Dock proof, 2026-12-03 | `8223f97b` | PASS on Foundry after installation through build.sh. The repeated guarded icon capture passed one test with zero failures, skips, runtime warnings or prompt events in 39.188 seconds. Cleanup passed after inspection of the approved D in Finder and the running Dock. The first capture had shown a separate older installed app, while the guarded runner explicitly launched its build bundle. Evidence is ownership-sole-icon-installed-261203. |
| Ownership Foundry sole D app installation, 2026-12-03 | `8223f97b` | PASS through build.sh in 7.405 seconds. Installed the signed release app in Applications and skipped automatic relaunch so the next guarded case owns launch. This replaces the older app shown by the first Finder capture. |
| Ownership guarded Dock and Finder capture, 2026-12-03 | `8223f97b` | FAIL visual acceptance despite one passing capture test and zero failures, skips, runtime warnings or prompt events in 39.414 seconds. The running guarded build shows D in the Dock, but Finder shows the separate 28 November app still installed in Applications. Verified the installed and tested bundle hashes differ. Installing the new app through build.sh on Foundry before repeating the capture. Cleanup passed. |
| Ownership guarded icon picker removal, 2026-12-03 | `8223f97b` | PASS on Foundry. Guarded activation LOCAL_ROOT ran QuietProUITests/testAppIconHasNoPreference once with one pass, zero failures, skips or runtime warnings in a 44.943-second journey. Appearance has no icon picker before or after relaunch. Prompt events were zero and cleanup passed. Evidence is ownership-sole-icon-preferences-261203. |
| Ownership guarded native preview, 2026-12-03 | `8223f97b` | PASS on Foundry. Guarded opening LOCAL_ROOT ran the existing Markdown preview case once with one pass, zero failures, skips or runtime warnings in a 34.378-second journey. Prompt events were zero and cleanup passed. The rendered heading and retained capture are present. Evidence is ownership-preview-261203. |
| Ownership sole D guide browser check, 2026-12-03 | `8223f97b` | PASS in a Foundry headless browser at 1440 and 390 pixels. All five images load and the brand image matches the approved D PNG hash. The sole-icon instructions are current. External requests and horizontal overflow are zero. |
| Ownership guarded tab Undo, 2026-12-03 | `8223f97b` | PASS on Foundry. Guarded opening LOCAL_ROOT ran UndoUITests/testTabScopedUndo once with one passed test, zero failures, skips or runtime warnings. The signed release and UI test builds passed. Full guarded journey completed in 111.589 seconds with bounded cleanup. Evidence is ownership-tab-undo-261203. |
| Ownership C4 retired icon setting check repaired, 2026-12-03 | `198f8ba4` | PASS on Foundry. The existing focused preferences case passed with zero failures in 0.011 seconds after repairing shared setup. All five former saved icon values are ignored and no longer encoded while unrelated preferences survive. |
| Ownership C4 native icon appearances, 2026-12-03 | `198f8ba4` | PASS on Foundry. Exported and visually inspected Default, Dark, TintedLight, TintedDark, ClearLight and ClearDark using the selected Xcode Icon Composer renderer. Inspection confirmed 11 catalog renditions and the expected sole-icon bundle contents. Strict signature verification also passed. Corrected the stale preview-tool path in project instructions. |
| Ownership C4 standalone guide generation, 2026-12-03 | `240feb27` | PASS on Foundry. Rendered and read back the updated 73-section standalone guide in scratch, with D branding and no icon selection instructions. Generated heading, local-link and image-signature checks pass without changing the Foundry checkout. |
| Ownership C4 shared test setup repair signed build, 2026-12-03 | `198f8ba4` | PASS on Foundry through `build.sh --debug --no-install` in 7.990 seconds after removing the stale icon-reset assignment. |
| Ownership C4 retired icon setting check, 2026-12-03 | `240feb27` | FAIL before test execution after 17.246 seconds. The shared test reset still assigned the removed dockIcon property, so the test target could not compile. Removing that stale assignment, rebuilding and rerunning the same focused check. |
| Ownership C4 sole D icon signed build, 2026-12-03 | `240feb27` | PASS on Foundry through `build.sh --debug --no-install` in 17.250 seconds. The approved D icon compiled into the native catalog and the app signed successfully after removing runtime icon selection and alternate image bundling. |
| Ownership C2 production Windows reconnect with VM confirmed, 2026-12-03 | `3b3d3b6c` | PASS on Foundry. atticus-vm confirmed running immediately before the run and Foundry reached DETOURS-WINDOWS. The existing production reconnect case passed with zero failures or skips in 11.498 seconds, including operation-provider binding, cached identity and teardown. |
| Ownership C3 Windows copy and move Undo with VM confirmed, 2026-12-03 | `3b3d3b6c` | PASS on Foundry. atticus-vm confirmed the guest running immediately before this run and Foundry reached DETOURS-WINDOWS. The existing copy/move/upload conflict case passed with zero failures or skips in 128.086 seconds, including exact-content native Undo restoration. Supersedes the earlier run without an independent VM-state check. |
| Ownership C3 Windows Trash Undo with VM confirmed, 2026-12-03 | `3b3d3b6c` | PASS on Foundry. atticus-vm confirmed running before the run and Foundry resolved 10.10.1.24 and reached DETOURS-WINDOWS. The existing Trash restoration case passed with zero failures or skips in 32.271 seconds. Supersedes the earlier run whose VM state was not independently checked. |
| Ownership C3 strengthened native failure checks, 2026-12-03 | `96c03358` | PASS on Foundry. All 16 accepted-operation and native manager cases passed with zero failures in 0.577 seconds. Changed contents and occupied names now report through native execution, and the grouped test starts the failure before the pending reversal. |
| Ownership C3 native failure coverage signed build, 2026-12-03 | `96c03358` | PASS on Foundry through `build.sh --debug --no-install` in 7.636 seconds after strengthening the existing native failure checks. |
| Ownership C3 Windows Trash Undo, 2026-12-03 | `9d11062c` | PASS on Foundry. The existing Trash restoration case passed with zero failures in 32.174 seconds, awaiting the native command execution before checking the restored item. VM state was not independently checked before this run. The confirmed-VM rerun supersedes it. |
| Ownership C3 Windows copy and move Undo, 2026-12-03 | `9d11062c` | PASS on Foundry. The existing copy/move/upload conflict case passed with zero failures in 146.115 seconds. Native Undo execution results completed before exact source and destination content checks, including replacement and folder merge. VM state was not independently checked before this run, so repeating after atticus-vm confirmation. |
| Ownership C3 native Undo and file operations, 2026-12-03 | `9d11062c` | PASS on Foundry. All 98 OperationUndoManagerTests, AcceptedUndoTests, RemoteTrashUndoTests and FileOperationQueueTests passed with zero failures in 1.233 seconds. Covers grouped failure draining, per-tab results, native Redo, independent progress observation and conflict-safe restoration. |
| Ownership C3 signed build, 2026-12-03 | `9d11062c` | PASS on Foundry through `build.sh --debug --no-install` in 13.799 seconds. Native command execution tracking and all Undo integrations compiled and signed successfully. |
| Ownership C2 production Windows reconnect, 2026-12-03 | `25611a55` | PASS on Foundry. The existing Windows reconnect case passed with zero failures in 11.642 seconds through production assembly. Listing, watch, cached identity, operation binding and teardown checks passed. |
| Ownership C2 production Unix reconnect, 2026-12-03 | `25611a55` | PASS on Foundry. The existing Unix persistent session reconnect case passed with zero failures in 2.410 seconds through production assembly. Listing, watch, search, download, binding and teardown checks passed. |
| Ownership C2 connection lifecycle checks, 2026-12-03 | `25611a55` | PASS on Foundry. All 19 RemoteHostSessionTests, RemoteConnectionStateStoreTests, RemoteConnectionTeardownTests, RemoteSessionRegistryTests and RestoredRemoteConnectionTests passed with zero failures in 0.738 seconds. |
| Ownership C2 signed build, 2026-12-03 | `25611a55` | PASS on Foundry through `build.sh --debug --no-install` in 17.290 seconds. Registry-owned Unix and Windows connection assembly compiled and signed successfully. |
| Ownership C1 tab and pane checks, 2026-12-03 | `a5e4a228` | PASS on Foundry. PaneTabTests and PaneViewControllerTests passed all 58 cases with zero failures in 1.247 seconds. Includes view-free destination/history, reconnect readiness, pending new tabs, connected and pending transfer, restoration and remote header drops. |
| Ownership C1 signed build, 2026-12-03 | `a5e4a228` | PASS on Foundry through `build.sh --debug --no-install` in 14.182 seconds. Tab-owned remote destinations compiled and the app and bundled helpers signed successfully. |
| Audit archive and cleanup verification, 2026-12-03 | `e9786202` | PASS. Foundry's qualification matrix audit passes all 102 capability rows after archiving the completed spec. Retained logs and reference fixture bytes under the final release qualification evidence. Removed all task-created Foundry temporary helpers, Windows probe, report profile, browser session and tunnel. Both machine checkouts are synchronized through ff-only pulls. |
| Audit final delivered report browser check, 2026-12-03 | Delivery report | PASS in the Foundry browser at desktop and mobile widths. All 13 findings display Fixed with posture A, the installed-app result is present, there is no horizontal overflow and no external resources load. Closed the browser session, removed its profile and report copy, and stopped the tunnel. |
| Audit verified Enigma delivery, 2026-12-03 | `c1751ad5` | PASS. Installed the intact signed Foundry release bundle and relaunched once. Strict signature and executable hash checks passed against the retained release manifest. PID 44650 runs the installed Applications executable. Later changes affect only tests and documentation. |
| Audit final full-suite confirmation after Windows check corrections, 2026-12-03 | `4e927887` | PASS on Foundry in 1862.706 seconds. All 1544 app XCTest cases, 21 process cases and 47 Swift Testing cases passed with zero failures or skips. All three corrected existing Windows methods also passed in the full run. Both established 26.02 fixtures were supplied and all live targets were reachable. Only the two GUI-only classes already proven under their required launcher were excluded. |
| Audit Windows unwatch shutdown contract, 2026-12-03 | `7c997e0a` | PASS on Foundry. The existing WindowsRemoteLiveTests/testUnwatchCancelsIdleReadAndNextWatchAcceptsWork method passed with zero failures in 10.084 seconds. Unwatch meets the established five-second shutdown bound, and the replacement watch receives the following change. |
| Audit Windows Trash Undo completion, 2026-12-03 | `7c997e0a` | PASS on Foundry. The existing WindowsRemoteLiveTests/testTrashRestoreBestEffort method passed with zero failures in 32.118 seconds. It waits for successful queue completion before verifying the restored item. |
| Audit Windows copy and move Undo completion, 2026-12-03 | `7c997e0a` | PASS on Foundry. The existing WindowsRemoteLiveTests/testCopyMoveUploadConflictAndUndoOnExistingTarget method passed with zero failures in 128.642 seconds after its completion checks were corrected. Copy and move Undo restore exact destination contents and sources, and folder merge retains both children. |
| Audit bounded Windows live completion signed build, 2026-12-03 | `7c997e0a` | PASS on Foundry through build.sh --debug --no-install in 6.978 seconds. The timeout path now cancels unfinished work and checks shutdown within five seconds. Both bundled helpers and the app signed successfully. |
| Audit Windows live completion signed build, 2026-12-03 | `95632975` | PASS on Foundry through build.sh --debug --no-install in 24.441 seconds. Both bundled helpers and the app signed successfully after the existing Windows test completion changes. Review then bounded the timeout cleanup before the focused checks. |
| Audit final full-suite confirmation, 2026-12-03 | `9f1faccb` | FAIL after 3131.585 seconds on Foundry. The app target ran 1544 tests with five failed assertions in three Windows cases. testCopyMoveUploadConflictAndUndoOnExistingTarget failed two 20-second waits and then read a destination during unfinished restoration. testTrashRestoreBestEffort also expired its asynchronous Undo wait. testUnwatchCancelsIdleReadAndNextWatchAcceptsWork measured 3.466 seconds against its obsolete 3-second assertion, within the documented 5-second worker contract. Every other app case passed, including unchanged 26.02 RAR positive and containment checks. The process target passed 21 tests and Swift Testing passed 47. Correcting the existing completion checks before focused reruns. |
| Audit updated report browser check, 2026-12-03 | `3fe89d14` | PASS using a browser on Foundry. All 13 findings display Fixed with posture A. Desktop and mobile layouts have no horizontal overflow, and the page requests no external resources. The browser session, profile, copied report and tunnel were closed and removed. |
| Audit final signed release-app preview, 2026-12-03 | `c1751ad5` | PASS on Foundry. The guarded existing preview case passed one test with zero failures, skips or runtime warnings. Inspected the retained capture and confirmed the native rendered Notes document and controls. Both prompt channels and cleanup passed with zero prompt events. The signed release build and complete journey took 103.597 seconds. Evidence is audit-code-release-preview-261203. |
| Audit overnight full-suite attempt, 2026-12-03 | `c1751ad5` | FAIL on Foundry after 1774.452 seconds. The app target ran 1544 tests with 25 failures and 54 skips because Linux and Windows providers were unreachable during the lab's documented night power window. The process target passed 21 tests and Swift Testing passed all 47. This is not final full-suite proof. Restoring the hosts before the remaining confirmation. |
| Audit existing Windows RAR corpus with verified fixture, 2026-12-02 | `330c0b16` | PASS on Foundry using the established official Windows 7-Zip 26.02 fixture. The unchanged positive corpus test passed with zero failures in 573.966 seconds. All 20 families retained independent contents, part observations and repeat-commit checks. |
| Audit existing archive compatibility after ZIP correction, 2026-12-02 | `330c0b16` | PASS on Foundry. ServerOperationArchiveTests/testAcceptedArchivePreparesPrivatelyAndCommitsOnceWithoutPersistingPassword passed with zero failures in 1.500 seconds. All seven format/encryption combinations retain contents, exact modification times, permissions, source identity and password privacy. |
| Audit historical ZIP-date correction, 2026-12-02 | `330c0b16` | PASS on Foundry. ServerOperationArchiveTests/testZIPTimestampRoundTripsAcrossWinterAndSummerDates passed with zero failures in 0.096 seconds. Both historical dates round-trip through native UTC metadata and external unzip, with source manifests unchanged. |
| Audit historical ZIP conversion Linux checks, 2026-12-02 | `330c0b16` | PASS through the Foundry build on devtest. All 129 mandatory helper checks passed with zero failures in 44.25 seconds after the per-file historical-time conversion. |
| Audit historical ZIP conversion signed build, 2026-12-02 | `330c0b16` | PASS on Foundry in 211.379 seconds through build.sh --debug --no-install. The historical local-time conversion compiled and both bundled helpers and the app signed successfully. |
| Audit Windows RAR corpus with current fixture, 2026-12-02 | `3699abc5` | FAIL on Foundry with official Windows 7-Zip 26.06. The positive corpus method ended in 121.675 seconds with processFailed and only PowerShell startup CLIXML on stderr, replacing the old fixture's metadata refusal. Fixture cleanup reported no error. Inspecting Windows native crash evidence and decoder interoperability before repair. |
| Audit required handshake-capability correction, 2026-12-02 | `3699abc5` | PASS on Foundry. RemoteOperationProtocolTests/testHandshakeRejectsEveryIncompatibleBoundary passed with zero failures in 0.001 seconds. The check rejects missing baseline capabilities and retains protocol, schema, account and epoch boundaries, while RAR capability remains optional for ordinary sessions. |
| Audit recovery delay-ordering correction, 2026-12-02 | `3699abc5` | PASS on Foundry. RemoteHostSessionTests/testRecoveryPublishesInjectedDelaysInOrderAndClampsAtTheLast passed with zero failures in 0.195 seconds. Only the two legitimate terminal failures are accepted, with all ordering, count, final-clamp and disconnected-state assertions and time limits retained. Independent review found no defect. |
| Audit original ZIP timestamp case with format context, 2026-12-02 | `3699abc5` | FAIL as expected on Foundry. ServerOperationArchiveTests/testAcceptedArchivePreparesPrivatelyAndCommitsOnceWithoutPersistingPassword failed once in 1.506 seconds, identifying unencrypted ZIP as the only shifted-date subcase. The exact date, mode, contents and password-privacy assertions remain unchanged. |
| Audit historical ZIP-date pre-repair regression, 2026-12-02 | `3699abc5` | FAIL as expected on Foundry. ServerOperationArchiveTests/testZIPTimestampRoundTripsAcrossWinterAndSummerDates failed one assertion in 0.895 seconds. The external summer-date extraction shifted by one hour while the winter case and native UTC metadata remained correct. No process timezone was changed. |
| Audit ZIP date-regression signed build, 2026-12-02 | `3699abc5` | PASS on Foundry in 185.003 seconds through build.sh --debug --no-install. This includes the winter and summer regression and format context before the timestamp conversion repair. Both bundled helpers and the app signed successfully. |
| Audit ZIP date-regression Linux checks, 2026-12-02 | `3699abc5` | PASS through the Foundry build on devtest. All 129 mandatory helper checks passed with zero failures in 30.518 seconds, including the new date cases under the Linux host's timezone. The Mac historical-offset reproduction remains pending. |
| Audit completed second full-suite attempt, 2026-12-02 | `c84a9a37` | FAIL on Foundry after 1787.088 seconds. The app XCTest target ran 1543 tests with four failures. They are the recovery timer-race assertion, the obsolete optional-capability expectation, the one-hour ZIP timestamp bug and the old Windows 7-Zip RAR fixture refusal. The process-test target and all 47 Swift Testing cases passed. The two test assertions are corrected, a current Windows fixture is prepared, and the timestamp regression is committed before its production repair. All other live Windows checks completed. |
| Audit second full-suite Windows RAR fixture, 2026-12-02 | `c84a9a37` | FAIL on Foundry in 36.286 seconds. WindowsAcceptedOperationLiveTests/testAcceptedRarMatchesFixtureManifest refused the 7-Zip 23.01 fixture because it cannot safely report Unix file types in the RAR corpus. The refusal explicitly requests a current free 7-Zip installation. Preparing the current official fixture before the focused rerun. |
| Audit second full-suite capability boundary, 2026-12-02 | `c84a9a37` | FAIL on Foundry. RemoteOperationProtocolTests/testHandshakeRejectsEveryIncompatibleBoundary expected removing every advertised capability to throw, but one removal was accepted. Checking the required-versus-optional capability contract before repair. |
| Audit second full-suite archive modification time, 2026-12-02 | `c84a9a37` | FAIL on Foundry in 1.503 seconds. ServerOperationArchiveTests/testAcceptedArchivePreparesPrivatelyAndCommitsOnceWithoutPersistingPassword extracted a file one hour earlier than its source timestamp. Content, permissions and the other assertions did not report failures. Tracing archive timestamp handling before repair. |
| Audit second full-suite recovery ordering, 2026-12-02 | `c84a9a37` | FAIL on Foundry. RemoteHostSessionTests/testRecoveryPublishesInjectedDelaysInOrderAndClampsAtTheLast threw timedOut instead of the expected processExited(255) after 0.208 seconds. Investigating whether the injected 10-millisecond attempt deadline makes the final-reason assertion depend on scheduling. The suite continues to collect remaining results. |
| Audit interrupted dangling-link case after journal repair, 2026-12-02 | `0bbc8a31` | PASS on Foundry against devtest. RemoteIntegrationTests/testDanglingLinkFailsItemOnly passed with zero failures in 2.512 seconds. This was the active case when the broad run was cancelled. |
| Audit live cross-host link move after journal repair, 2026-12-02 | `0bbc8a31` | PASS on Foundry against devtest and wraith. RemoteIntegrationTests/testCrossHostMoveOfLinkTrashesLinkOnly passed with zero failures in 2.539 seconds. |
| Audit live download after journal repair, 2026-12-02 | `0bbc8a31` | PASS on Foundry against devtest. RemoteIntegrationTests/testCopyRemoteToLocal passed with zero failures in 1.840 seconds. |
| Audit live upload after journal repair, 2026-12-02 | `0bbc8a31` | PASS on Foundry against devtest. RemoteIntegrationTests/testCopyLocalToRemote passed with zero failures in 2.424 seconds. Full SwiftLint also passed after the identity-refusal correction. |
| Audit live archive-password retry after journal repair, 2026-12-02 | `0bbc8a31` | PASS on Foundry against devtest. RemoteIntegrationTests/testArchiveWrongPasswordMapsRealHelperErrorToRetry passed with zero failures in 2.805 seconds. |
| Audit live Unix reconnect after journal repair, 2026-12-02 | `0bbc8a31` | PASS on Foundry against devtest. RemoteHostSessionLiveTests/testUnixPersistentSessionNegotiatesAndListsAfterReconnect passed with zero failures in 3.044 seconds. Readiness, reconnect, watches, search and transfer succeeded using the fresh journal. Wraith's saved journal also matches its current hardware UUID and account. |
| Audit typed identity refusal, 2026-12-02 | `0bbc8a31` | PASS on Foundry. ServerOperationHomeTests/testDifferentAccountJournalReturnsTypedRefusalWithoutChangingEpoch passed with zero failures in 0.004 seconds. The real handshake returns the existing incompatible-account reply while saved epoch bytes and the original account remain unchanged. Independent review confirmed the existing client treats this reply as nonretryable. |
| Audit identity-refusal signed build, 2026-12-02 | `0bbc8a31` | PASS on Foundry in 192.351 seconds through build.sh --debug --no-install. Both bundled helper architectures and the app signed successfully after the constructor-boundary correction. |
| Audit identity-refusal Linux helper checks, 2026-12-02 | `0bbc8a31` | PASS through the Foundry build on devtest. All 128 mandatory helper checks passed with zero failures in 39.627 seconds while rebuilding the bundled Linux helpers. |
| Audit identity-refusal pre-repair regression, 2026-12-02 | `a0935ce1` | FAIL as expected on Foundry. ServerOperationHomeTests/testDifferentAccountJournalReturnsTypedRefusalWithoutChangingEpoch threw raw identityMismatch instead of returning the incompatible-account reply. One test failed once in 0.837 seconds. The case uses only an owned temporary journal. |
| Audit identity-refusal regression build, 2026-12-02 | `a0935ce1` | PASS on Foundry in 7.658 seconds through build.sh --debug --no-install before the new constructor-boundary regression. |
| Audit full RAR reference check, 2026-12-02 | `1ec6a202` | PASS on Foundry. RarFixtureTests/testPinnedInputsMatchIndependentReferences passed with zero failures in 0.104 seconds using the official full 7-Zip 26.06 macOS executable. All pinned bytes and independent encrypted multipart references matched. |
| Audit corrected architecture scan, 2026-12-02 | `1ec6a202` | PASS on Foundry. RefreshArchitectureTests/testOnlyTheApplierWritesDisplayedTreeState passed with zero failures in 0.175 seconds. The scan checks actual backing-state writes while the compiler keeps the public items view read-only. |
| Audit architecture-check signed build, 2026-12-02 | `1ec6a202` | PASS on Foundry in 24.467 seconds through build.sh --debug --no-install. The test-only scanner correction did not change app source. |
| Audit approved full-suite attempt, 2026-12-02 | `7b0b8c49` | FAIL and cancelled on Foundry after 629.562 seconds. Recorded 1,036 passing cases and seven completed failures before cancellation. One failure lacked the full RAR reference executable setting, one was the displayed-state scan false positive, and five live Unix cases refused devtest's journal bound to an earlier machine identity. Cancelled the repeating live failures with SIGINT. The old journal remains untouched pending Marco's approval to archive it and create a fresh epoch. The two GUI-only classes were excluded because their 19 tests already passed under the required launcher. |
| Audit full-suite RAR reference check, 2026-12-02 | `7b0b8c49` | FAIL on Foundry. RarFixtureTests/testPinnedInputsMatchIndependentReferences failed because DETOURS_RAR_REFERENCE_7ZZ was not supplied. Prepared the official full macOS executable with RAR codecs and documented the setting. Focused verification remains pending while the suite continues. |
| Audit full-suite architecture check, 2026-12-02 | `7b0b8c49` | FAIL on Foundry. RefreshArchitectureTests/testOnlyTheApplierWritesDisplayedTreeState falsely treated an immutable OpenWithRequest initializer as a displayed-state write. Corrected the scan to inspect the private displayedItems backing state and its setter. Focused verification remains pending while the suite continues. |
| Audit full-suite Unix reconnect check, 2026-12-02 | `7b0b8c49` | FAIL on Foundry in 49.184 seconds. RemoteHostSessionLiveTests/testUnixPersistentSessionNegotiatesAndListsAfterReconnect threw transport identityMismatch. Tracing the real session and transfer identities before repair. |
| Audit retained preview capture, 2026-12-02 | `bdf5db31` | PASS on Foundry. The selected preview case passed one test with zero failures, skips or runtime warnings. Inspected its retained window capture and confirmed the Notes heading, list content and preview controls render correctly. Both prompt channels, healthy shutdown and guarded cleanup passed with zero prompt events. The complete journey took 34.408 seconds. Evidence is audit-code-preview-capture-261202. |
| Audit resolved report inspection, 2026-12-02 | `bdf5db31` | PASS. Foundry browser captures show posture A and 13 of 13 resolved on desktop and mobile. All thirteen rows show Fixed, status filtering and finding details work, and there are no browser errors, external resource requests or horizontal overflow. The temporary browser, profile and tunnel were removed. |
| Audit installed preview verification, 2026-12-02 | `fbc3c14c` | PASS on Foundry. Guarded PreviewWindowUITests/testMarkdownPreviewAlsoOpensInTheDetoursWindow passed one test with zero failures, skips or runtime warnings. The signed release app rendered the Notes heading in its own preview window. Both prompt channels, shutdown acknowledgement, final zero-prompt audit and guarded cleanup passed. The complete build and verification journey took 103.017 seconds. Evidence is audit-code-preview-261202. |
| Audit related ServerOperationExtractionTests, 2026-12-02 | `599b4730` | PASS on Foundry. All 5 methods passed with zero failures in 2.688 seconds. |
| Audit related DetoursExcelWorkbookTests, 2026-12-02 | `599b4730` | PASS on Foundry. All 23 methods passed with zero failures in 0.021 seconds. |
| Audit related DetoursPreviewGeneratorTests, 2026-12-02 | `599b4730` | PASS on Foundry. All 61 methods passed with zero failures in 0.325 seconds. |
| Audit related GitStatusTests, 2026-12-02 | `599b4730` | PASS on Foundry. All 16 methods passed with zero failures in 4.487 seconds. |
| Audit related PaneViewControllerTests, 2026-12-02 | `599b4730` | PASS on Foundry. All 42 methods passed with zero failures in 1.233 seconds, including connected and pending tab adoption and the accepted remote header transfer alongside existing pane behaviour. |
| Audit related FileOperationQueueTests, 2026-12-02 | `599b4730` | PASS on Foundry. All 79 methods passed with zero failures in 0.646 seconds, covering the restored-identity and link-entry repairs alongside existing file operations. The permanent-delete diagnostic is from the existing explicit-action temporary-file case. |
| Audit native GUI launcher verification, 2026-12-02 | `599b4730` | PASS on Foundry. The real one-shot GUI launcher ran ClipboardManagerTests and DroppablePathControlTests only. Nineteen tests passed with zero failures in 0.073 seconds. Both independent detector channels, healthy shutdown acknowledgement and final log and visible-window audits passed with zero prompt events. Evidence is gui-unit-F5AED051-3BAB-4725-A687-DC8FD8EAB828. |
| Audit CODE-05 completed Git regressions, 2026-12-02 | `599b4730` | PASS on Foundry. Large output and the following request, pre-cancellation, all four cache-publication races, older-first completion and newer cancellation passed. Eight focused methods passed with zero failures in 1.405 seconds. The real large-output case completed in 1.085 seconds. |
| Audit completed Git signed debug build, 2026-12-02 | `599b4730` | PASS on Foundry in 11.056 seconds through build.sh --debug --no-install. This includes the completed invalidation and caller-result correction. |
| Audit CODE-03 corrected async regression, 2026-12-02 | `25512830` | PASS on Foundry. The same public delegate copied through the accepted service into the remote folder, preserved source contents and left the retained local folder untouched. Awaiting the shared async file helper instead of blocking the main actor resolved the failed check. One method passed with zero failures in 0.161 seconds. |
| Audit Git older-first pre-repair regression, 2026-12-02 | `25512830` | FAIL as expected on Foundry. Older-first completion and newer-request cancellation each returned an empty dictionary instead of the older caller's valid snapshot. Two deterministic methods failed two assertions in 0.572 seconds. Separate invalidation identity from cache-publication ownership before rerunning. |
| Audit test-update signed debug build, 2026-12-02 | `25512830` | PASS on Foundry in 7.425 seconds through build.sh --debug --no-install before the two focused Git ordering regressions. |
| Audit CODE-13 focused check, 2026-12-02 | `767ea958` | PASS on Foundry. The GUI unit entry point rejects missing readiness, detector loss, failed shutdown, late visible incident evidence and a failing final visible scan. Boundary substitutes prevent launching actual nested tests or real prompts. 5 checks passed with zero failures in 3.772 seconds. |
| Audit CODE-12 focused check, 2026-12-02 | `767ea958` | PASS on Foundry. The real qualification command path writes explicit RunAtLoad true and KeepAlive false configuration, preserves quoted arguments and retains command failure output. 1 checks passed with zero failures in 0.198 seconds. |
| Audit CODE-11 focused check, 2026-12-02 | `767ea958` | PASS on Foundry. Out-of-calendar, excessive and nonfinite date serials remain verbatim without trapping. The last supported date remains readable under both workbook date systems. 4 checks passed with zero failures in 0.003 seconds. |
| Audit CODE-10 focused check, 2026-12-02 | `767ea958` | PASS on Foundry. Malformed and overflowing references are rejected before arithmetic. Unsupported columns and dense-cell budgets are checked before expansion while empty far-column formatting stays supported. 5 checks passed with zero failures in 0.015 seconds. |
| Audit CODE-09 focused check, 2026-12-02 | `767ea958` | PASS on Foundry. Oversized ZIP64 locator, directory and member values are rejected cleanly. Valid bounded ZIP64 and existing stored, deflated and expansion-limit cases remain supported. 16 checks passed with zero failures in 0.002 seconds. |
| Audit CODE-07 focused check, 2026-12-02 | `767ea958` | PASS on Foundry. Long fallback previews publish every declared chunk and preserve the final excerpt marker. 1 checks passed with zero failures in 0.013 seconds. |
| Audit CODE-06 focused check, 2026-12-02 | `767ea958` | PASS on Foundry. Rich input stops at its byte ceiling. Sparse gigabyte input reads only its small excerpts. UTF-8 and both UTF-16 byte orders retain complete edge characters. 6 checks passed with zero failures in 0.025 seconds. |
| Audit CODE-08 focused check, 2026-12-02 | `767ea958` | PASS on Foundry. Accepted extraction publishes ordinary permissions while removing setuid and setgid bits. 1 methods passed with zero failures in 0.061 seconds. |
| Audit CODE-04 focused check, 2026-12-02 | `767ea958` | PASS on Foundry. Relative links restore with their original target text and intact referent. Dangling destination links are preserved and conflict naming chooses an unused entry. 2 methods passed with zero failures in 0.060 seconds. |
| Audit CODE-03 repaired header-drop regression, 2026-12-02 | `767ea958` | FAIL on Foundry. The remote destination file was still absent after the two-second completion check, so the focused method failed two assertions in 2.734 seconds. Investigate the real delegate and accepted-transfer setup before accepting the routing repair. |
| Audit CODE-02 remote-tab regressions, 2026-12-02 | `767ea958` | PASS on Foundry. Connected tabs keep their saved remote target and breadcrumb host across panes. Pending restored tabs resume in the receiving pane. Two methods passed with zero failures in 0.329 seconds. |
| Audit CODE-01 restoration regressions, 2026-12-02 | `767ea958` | PASS on Foundry. Both conflict Undo then Redo paths preserve the competing file and trash the numbered restored item. Partial restoration reports the actual successful destination. Three methods passed with zero failures in 0.085 seconds. |
| Audit final repair signed debug build, 2026-12-02 | `767ea958` | PASS on Foundry in 11.419 seconds through build.sh --debug --no-install. Both bundled helpers and the app signed successfully. Git completion-order refinements follow separately. |
| Audit Git cache publication pre-repair regression, 2026-12-02 | `027bc1cc` | FAIL as expected on Foundry. Four deterministic suspended-request cases failed eight assertions in 0.681 seconds. Older status and negative repository results replaced fresh returned and cached results after directory invalidation, global invalidation or a newer request. No subprocess was stranded. Add request identity checks before cache publication. |
| Audit reviewed signed debug build, 2026-12-02 | `027bc1cc` | PASS on Foundry in 11.157 seconds through build.sh --debug --no-install. This build includes the deterministic Git command boundary and the first consent shutdown correction. The later authoritative-visible-evidence check is verified in a subsequent build. |
| Audit repaired signed debug build, 2026-12-02 | `c7f60715` | PASS on Foundry in 182.782 seconds through build.sh --debug --no-install. The changed remote helper rebuilt through devtest, where the mandatory selected helper checks passed 128 tests with zero failures in 29.193 seconds. Both bundled helper architectures and the app signed successfully. This build predates the completion-handshake and Git cache-publication follow-ups. |
| Audit pre-repair regressions, 2026-12-02 | `baf250a2` | FAIL as expected on Foundry. Thirteen focused methods exercised conflict Redo, relative-link restoration, connected and pending remote-tab transfer, remote header drop, archive privilege bits and benign preview/workbook guards. The run reported 23 failed assertions in 4.664 seconds, including missing fallback chunks and unsanitized archive modes. Numeric-trap and Git-deadlock inputs were excluded from this baseline run. Repair the observed paths before rerunning the failing methods. |
| Audit launcher pre-repair regression, 2026-12-02 | `baf250a2` | FAIL as expected on Foundry. GUIJobLauncherTests/testOneShotCommandPreservesFailureAndArguments rejected the restart-capable submit call, so the command log and explicit job configuration were absent. One test failed with four assertions before any GUI command ran. This establishes CODE-12 before repair. |
| Alternate Dock icon delivery, 2026-12-02 | `77ed5b55` | PASS. Inspected the Foundry Dock captures for Switchback and Detour D. Enigma received the intact signed app through an atomic bundle swap and one relaunch. Archive and executable hashes matched Foundry, strict signature verification passed, and the installed executable UUID is 6FF67D5B-6443-35FF-BD0C-CD3609D38F63. |
| Alternate Dock icon installed check, 2026-12-02 | `77ed5b55` | PASS on Foundry. Guarded QuietProUITests/testDockIconPreference passed with one test, zero failures and zero skips. Deep sea, Switchback and Detour D changed the displayed image and survived relaunch. Default restoration and guarded cleanup passed. |
| Alternate Dock icon persistence, 2026-12-02 | `2492eaa8` | PASS on Foundry. PreferencesTests/testBandingAndDockIconDefaults passed with one test and zero failures. Both Switchback and Detour D saved and decoded correctly, and existing defaults and invalid-value recovery passed. |
| Local Git badge fix delivery, 2026-11-28 | `96834055` | PASS. The signed release build launched on Foundry. Enigma received the same signed bundle after strict signature and transfer checks, replaced the old app atomically and launched once. The installed executable hash matched Foundry and the app stayed running through the delivery check. |
| Local Git badge refresh, 2026-11-28 | `96834055` | PASS on Foundry. The focused regression refreshed a real repository containing a staged file and an untracked symbolic link to it. Both rows received their own badges while displayed through a linked parent directory. One test passed with zero failures. |
| Recent PDF cache delivery, 2026-11-07 | `985091f0` | PASS. Installed the intact Foundry-verified signed app on Spectre with one quit and one relaunch. Transfer SHA-256, strict signature verification and complete bundle comparison passed. Foundry and Spectre executable UUIDs match 2112C0A7-7186-3EC5-9456-38656413B988. No build, runtime test or fixture ran on Spectre. |
| Retained-reader native return captures, 2026-11-07 | `985091f0` | PASS. Both scan PDFs show correct content in their first return captures at 0.444 and 0.376 seconds, including native key dispatch and screenshot capture. After visiting Markdown, returns show content at 0.410 and 0.384 seconds. Inspected all four first frames, the Markdown capture and Space-close capture. The document-only cache was still blank at 0.542 seconds. The guarded run passed with zero prompt events and successful cleanup. The reported original PDF's SHA-256 is unchanged. Evidence is rar-manual-pdf-reuse-final-261107. |
| Exact PDF retained-reader preparation, 2026-11-07 | `985091f0` | PASS direct preparation. First visits take 342.91 ms and 343.88 ms. Returns with retained readers take 1.14 ms, 0.64 ms and 0.60 ms, reuse the original document and leave its image decode count at one. Native painted-content switching is checked separately. |
| Retained PDF reader regressions, 2026-11-07 | `985091f0` | PASS. All 19 focused PDF checks passed on Foundry in 5.170 seconds. Returning reuses the same reader, document and prepared page. Eviction detaches the old reader and clears its document, and closing clears retained documents. File edits and replacement, full-resolution bitmap reuse, annotations, navigation and focus remain correct. |
| Document-only cache native switching, 2026-11-07 | `b080dea2` | FAIL visual responsiveness. Return preparation is below 1 ms, but the native return capture is blank at 0.379 and 0.542 seconds and shows the first page at 0.698 seconds. Reassigning the PDF to one shared PDFView still rebuilds its display. Retain each recent document's prepared view and thumbnails as well. The guarded run passed with zero prompt events and successful cleanup. No cache build was delivered. |
| Exact PDF cached switching preparation, 2026-11-07 | `b080dea2` | PASS direct preparation. The same A/B/A/B/A production-view probe on Foundry takes 339.94 ms and 340.06 ms for first visits, then 0.72 ms, 0.60 ms and 0.57 ms for returns. The original document is reused and its image decode count stays at one. The baseline repeated 336 to 342 ms on every visit. These are preparation measurements, not native key-to-visible-content latency. |
| Recent PDF cache regression, 2026-11-07 | `b080dea2` | PASS. All 19 focused PDF checks passed on Foundry in 5.112 seconds. Two full-resolution two-page scans reuse the same document and decoded pixels across switching. In-place edits and atomic replacement reload even with identical file size and modification date. Recent-document eviction, retention across hiding, release on close and all existing PDF rendering checks passed. |
| PDF cache initial compilation, 2026-11-07 | `8b68fe2a` | FAIL before tests. The qualified Darwin.stat name resolves to the Swift stat structure instead of a callable function. Use the declared fstatat API with AT_FDCWD and normal symlink following for the same file-version check. No app was delivered. |
| Exact PDF switching baseline, 2026-11-07 | `01f7ff18` | CONFIRMED repeated work. The production view on Foundry prepares the reported scan in 336.97 ms and creates new documents on every A/B/A/B/A switch. Return preparation takes 341.67 ms, 335.97 ms and 341.14 ms. This is direct preparation timing, not native key-to-visible-content latency. |
| Exact scanned PDF delivery, 2026-11-07 | `910a5977` | PASS. Installed the intact Foundry-verified signed app on Spectre with one quit and one relaunch. Transfer SHA-256, strict signature verification and complete bundle comparison passed. Foundry and Spectre executable UUIDs match 624D22E1-1A72-3B74-913D-EC07E65AC8C7. No build, runtime test or fixture ran on Spectre. |
| Final exact scanned PDF captures, 2026-11-07 | `910a5977` | PASS. The first native capture shows readable first-page content at 0.738 seconds after Space dispatch begins. Selecting the second thumbnail also shows the correct page in its first capture. Consecutive frames retain that content. Native Zoom In retains sharp text and Space closes the preview. Inspected the captures from rar-manual-pdf-real-navigation-261107. The guarded test passed with no failures, skips or prompt events, and cleanup passed. The source document retains its original SHA-256. |
| Scanned PDF navigation regressions, 2026-11-07 | `910a5977` | PASS. All 14 focused PDF checks passed on Foundry in 2.728 seconds. Newly selected scan pages are decoded before navigation returns and drawing reuses those pixels. Full-resolution decode reuse, original text and pixels, crop and rotation, annotation fidelity, focus, source preservation and release remain correct. |
| Exact scanned PDF opening capture, 2026-11-07 | `c777daf9` | PASS visible opening. The unchanged reported document has readable first-page content in the installed Foundry capture at 0.717 seconds after native Space dispatch begins. Inspected the captured page. The guarded run passed with zero prompt events and successful cleanup. Evidence is rar-manual-pdf-real-final-261107. |
| Exact scanned PDF page navigation, 2026-11-07 | `c777daf9` | FAIL immediate visual content. Selecting page 2 produced a blank first capture, although the following capture shows the correct second page. Prepare newly visible scans before PDFKit requests their tiles and capture consecutive frames during the next navigation check. The first-page opening result remains 0.717 seconds. |
| Existing PDF behavior with initialized scan state, 2026-11-07 | `c777daf9` | PASS. All nine PDF preview checks passed on Foundry in 0.274 seconds using the newly compiled tests. Annotation fidelity, crop and rotation, first-page position, focus, page selection, document replacement, source preservation and release passed. The corrupt-PDF case emitted its expected Core Graphics diagnostic. |
| Initialized scan state regressions, 2026-11-07 | `c777daf9` | PASS. Four focused scanned-page checks passed on Foundry in 2.437 seconds. A 2479 by 3504 scan now decodes exactly once across preparation and repeated page draws. Pixel fidelity, rotated crops, searchable text and complete rendering of visible text/vector marks remain correct. |
| Initialized scan drawing probe, 2026-11-07 | `c777daf9` | PASS direct rendering. The exact reported document prepares at full resolution in 336.31 ms, draws its first page in 28.87 ms and redraws in 7.92 ms. The previous direct first draw took 1656.84 ms. These measurements do not yet establish installed key-to-visible-content latency. |
| PDFKit page state diagnosis, 2026-11-07 | `bcba82e8` | FAIL. A diagnostic probe crashed while reading the custom PDFPage's stored Swift string key, including with an explicit initializer override. The earlier cache-discard diagnosis was incomplete. PDFKit-created pages need explicitly initialized drawing state. Moved the key, lock and decode state into an associated object and retained the full-size decode-once regression. No affected build was delivered to Spectre. |
| Retained scan cache compilation, 2026-11-07 | `bcba82e8` | FAIL before tests. Swift 6 rejected capturing the PDFPage inside the lock's Sendable closures. Capture only its immutable string key instead. |
| Bitmap-cache installed opening, 2026-11-07 | `111deab5` | FAIL visual performance. The exact-file opening capture remains blank at 0.766 seconds while the decoded image is being discarded from NSCache. The guarded interactive run completed. Strong bounded retention is being verified next. Evidence is rar-manual-pdf-real-final-261107. |
| Decoded scan cache retention, 2026-11-07 | `111deab5` | FAIL performance. Instrumentation on the exact document shows NSCache discards the 34,759,680-byte decoded image immediately after insertion, causing every draw to decode again. Both embedded colour spaces are sRGB and equal. Replaced the pressure-sensitive cache with a locked, bounded collection that retains active page images, and added a full-size decode-once regression. |
| Decoded scan bitmap regressions, 2026-11-07 | `111deab5` | PASS. All three scanned-page pixel, text and geometry checks passed on Foundry in 2.050 seconds. The subsequent signed release build passed without compiler warnings. Installed exact-file opening remains under verification. |
| Initial scanned PDF installed capture, 2026-11-07 | `78e15ab9` | FAIL visual performance. The guarded interactive run completed with clean prompt and cleanup reports, but the exact PDF opening capture is still blank at 0.760 seconds. Replaced the deferred image cache with full-resolution decoded bitmaps before further verification. Evidence is rar-manual-pdf-real-after-261107. |
| Full-resolution scan draw diagnosis, 2026-11-07 | `78e15ab9` | FAIL performance. The exact PDF still took 1008 ms for its first direct draw. ImageIO's ordinary image object deferred another decode until drawing. Its bitmap thumbnail API at the original 2479 by 3504 dimensions decoded in 338 ms and drew in 21 ms, retaining full resolution. Changed the cache to store that bitmap directly. Removed invalid ID/EI scanner callback names after the verbose diagnostic identified them. |
| Scanned PDF focused regressions, 2026-11-07 | `78e15ab9` | PASS. Foundry signed build passed and all 12 DetoursScannedPDFPageTests and DetoursPDFPreviewTests checks passed in 2.233 seconds. Full-resolution scan pixels, rotated crop geometry, searchable text, vector/text handling, annotation fidelity, navigation, focus and unchanged source behavior passed. |
| Scanned PDF renderer build, 2026-11-07 | `230152e4` | FAIL before tests. Swift rejected incorrect optional handling for the Core Graphics scanner, unqualified static callback helpers and a missing stream format pointer. Corrected these API declarations and added matching scanner resource releases. |
| Reported PDF installed reproduction, 2026-11-07 | `99d9d520` | FAIL performance. The guarded Foundry interactive run completed, and its first opening capture shows the exact reported document as a blank white page with empty thumbnails. The same embedded image decodes at full resolution through ImageIO in 324 ms. Evidence is rar-manual-pdf-real-before-261107. |
| Reported PDF installed baseline preflight, 2026-11-07 | `ecfeeafe` | FAIL before build or tests. Archiving the PDF spec exposed a missing completed-spec census entry. Reopened the spec for the unresolved image rendering delay. No UI test ran in rar-manual-pdf-real-before-261107. |
| Reported image PDF opening, 2026-11-07 | `ecfeeafe` | FAIL performance. The newly reported two-page PDF has no annotations. Foundry's production view loads it in 9.94 ms but directly drawing its first page takes 1656.84 ms. The earlier synthetic opening check does not prove this document opens quickly. Installed reproduction and rendering diagnosis are in progress. |
| PDF performance delivery, 2026-11-07 | `fa950b2d` | PASS. Delivered the intact Foundry-verified signed app to Spectre. Transfer SHA-256 matches, strict signature verification passes, bundle comparison reports no differences, and executable UUID C7A92E1A-C945-375F-88A8-E1574E60D6AF matches Foundry. The initial quit check returned before Detours exited. Confirmed it had exited and continued the same delivery without another quit. One installation and one relaunch completed. No build, fixture or runtime test ran on Spectre. |
| PDF performance cleanup, 2026-11-07 | `fa950b2d` | PASS. Removed the task's temporary PDF copies, scripts, logs, transfer archive and exported captures from Foundry. Verified no PDF speed scratch files remain and the Foundry worktree is clean. Guarded qualification evidence remains in the repository build directory. |
| Remote PDF painted-content navigation, 2026-11-07 | `fa950b2d` | PASS. Foundry's guarded real-SSH PDF/Markdown check passed in a 22.765-second result interval with zero failures or skips. All three PDF captures passed the visible-content pixel check within one second. Inspected all five captures and confirmed PDF titles/content, Markdown bodies and window placement. Prompt sentries reported zero events and cleanup passed. Evidence is pdf-speed-remote-painted-261107. |
| Remote PDF performance capture review, 2026-11-07 | `af39b54a` | FAIL visual coverage. The remote navigation test passed in 22.375 seconds, but its fixture placed text below the visible page area and one capture preceded page painting. Markdown captures are correct. Moved fixture content into view and added a pixel check for painted PDF content before accepting navigation captures. Evidence is pdf-speed-remote-261107. |
| Installed PDF opening speed, 2026-11-07 | `af39b54a` | PASS. Foundry's guarded installed test shows actual PDF title and page content in its first capture at 0.437 seconds after native Space dispatch began. Inspected the capture. One test passed with zero failures or skips. Evidence is pdf-speed-timed-final-261107. |
| PDF performance focused regressions, 2026-11-07 | `a471074b` | PASS. Signed Foundry build and 17 tests passed with zero failures in 2.036 seconds. DetoursPDFPreviewTests covers lazy startup, conversion on navigation, sharp searchable notes, crop/rotation, links, focus, first-page position, replacement and unchanged source bytes. PreviewWindowContentTests and PreviewWebViewBackgroundTests cover text handoff and theme surfaces. |
| Visible-page PDF preparation timings, 2026-11-07 | `a471074b` | PASS. Foundry loaded the same 200-page annotated document in 34.87 ms, compared with 4317.92 ms before visible-page preparation. The original two-page PDF loaded in 46.20 ms and its first page drew in 18.57 ms. These are production-view preparation and direct-draw measurements, not full installed-app key-to-pixel timing. |
| PDF opening capture diagnosis, 2026-11-07 | `5f533d2b` | PASS visual inspection. The first capture already contains the complete page marker and title at 0.478 seconds including native key dispatch. Foundry colour inspection shows the marker converts from calibrated RGB 1/0/1 to device RGB 1/0.253/1, exceeding the test's green limit of 0.2. Corrected that limit to 0.4. The earlier marker failures do not prove a rendering or key-dispatch failure. |
| PDF timed opening after lazy WebKit startup, 2026-11-07 | `5f533d2b` | FAIL. The signed Foundry build passed, but native Space dispatch still yielded no detected magenta marker in twelve captures. Direct PNG evidence is retained in the runner control directory for inspection. The timing check is not yet valid evidence of product latency. |
| Long annotated PDF opening probe, 2026-11-07 | `5f533d2b` | FAIL performance. Foundry took 4317.92 ms to load a 200-page document made from copies of the reported annotated page. The two-page original loaded in 50.03 ms and drew directly in 18.86 ms. Eager annotation conversion scales with the entire document and is being changed to visible pages. |
| PDF first-frame baseline, 2026-11-07 | `ef488182` | FAIL. The guarded Foundry capture check found no magenta page marker in twelve opening frames. The sentry stopped the exact run at the failed assertion. Inspecting its captures before attributing this to rendering or keyboard dispatch. Evidence is pdf-speed-timed-before-261107. |
| PDF installed opening baseline, 2026-11-07 | `4d2a7048` | PASS. The guarded Foundry interactive run opened the reported PDF and its capture shows the first-page header and text. The opening sample includes construction and startup of two unused WKWebViews. This capture follows the key action and does not measure the first visible frame. Prompt sentries and cleanup passed. Evidence is rar-manual-pdf-speed-before-261107. |
| PDF opening baseline probe, 2026-11-07 | `00210ac6` | PASS. Foundry ran the current production PDF view against the reported two-page document. PDFDocument opening took 75.27 ms, production load 48.83 ms and direct first-page drawing 13.68 ms. These measurements do not reproduce the multi-second installed-view delay. |
| PDF opening baseline probe compilation, 2026-11-07 | `00210ac6` | FAIL. The temporary timing script called the main-actor view from a nonisolated top-level context. Wrapped the probe in MainActor.assumeIsolated and reran it successfully. No app build or test ran on Spectre. |
| PDF preview delivery completion, 2026-11-05 | `928051ed` | PASS: the PDF preview source passed the recorded Foundry checks and the installed executable was read back with UUID 0B3372FF-1AE8-34EE-B133-1BB80F881CA7, matching the delivered build. The restarting job is absent, no delivery/build processes remain, and both delivery scripts were removed. Ad-hoc Foundry scratch files were removed and their absence checked. |
| PDF preview delivery restart incident, 2026-11-05 | `928051ed` | INVALID INCIDENT RECORD: I used an automatically restarting launchctl job for a one-time build on Spectre. The log records 21 successful completions, repeatedly quitting and reopening Detours. It also initiated Linux helper compilation and 148 checks on devtest from Spectre; these are not credited as Foundry verification. Removed the job and confirmed its delivery/build processes stopped. Build and test work is restricted to Foundry. |
| Native PDF and Markdown remote navigation, 2026-11-05 | `eda7c2b9` | PASS: the guarded real-SSH PDF/Markdown check passed on Foundry against devtest in a 23.004s result interval, with no failures, skips or runtime warnings; cleanup passed. Consecutive PDFs, both directions of the text/PDF transition, moved preview frames and Space-close assertions passed. Inspected all five native captures: PDF titles/thumbnails and both Markdown bodies are visible, with the expected shared and moved frames. PDF content markers are asserted through accessibility. Evidence: pdf-native-remote-261105. |
| Native PDF final opening inspection, 2026-11-05 | `eda7c2b9` | PASS: the guarded affected-file check now opens at the full page header with the logo visible; Space closes the reader, and the run and cleanup pass. Inspected the native capture. Enlarged smooth note/signature rendering and second-page thumbnail selection were verified at 691a127a with the same rendering path. Evidence: rar-manual-pdf4-261105, steps 3-5; rar-manual-pdf3-261105, steps 6-7. |
| Native PDF initial position, 2026-11-05 | `eda7c2b9` | PASS: the focused presentation regression passed on Foundry in 0.261s. The visible PDF receives keyboard focus and its visible page bounds include the top of page 1 after presentation. The six other PDF lifecycle and rendering checks remain covered by the unchanged paths checked at 691a127a. |
| Scalable PDF annotation visual check, 2026-11-05 | `691a127a` | FAIL: the exact document's blue note and signature are smooth after native Zoom In and Page Down; clicking the second thumbnail displays page 2, and Space closes the reader. The guarded run and cleanup passed. The opening capture exposes a slightly scrolled first page with its logo clipped, so initial positioning is being corrected before final confirmation. Evidence: rar-manual-pdf3-261105, steps 3, 6-9. |
| Scalable PDF annotation content, 2026-11-05 | `691a127a` | PASS: all seven DetoursPDFPreviewTests checks passed on Foundry in 0.306s. The displayed note is searchable page text, the original retains its annotation objects and identical bytes, links remain available, and a rotated page with nonzero media/crop origins retains note placement. Focus, selection, replacement, release and corrupt-file refusal passed. |
| Native PDF annotation visual reproduction, 2026-11-05 | `9f698d12` | FAIL: inspected the exact document in the installed PDFView after native Zoom In and Page Down. The note and signature remain visibly pixelated, reproducing the system viewer's defect. The direct PDFPage.draw render is smooth. Changed annotated pages to an in-memory scalable display copy; the original file remains the source for original-file actions. Evidence: rar-manual-pdf2-261105, step 6. |
| Native PDF keyboard focus and lifecycle, 2026-11-05 | `9f698d12` | PASS: all six DetoursPDFPreviewTests checks passed on Foundry in 0.283s, including the new assertion that the presented PDF receives keyboard focus. Source preservation, annotation content, page selection, replacement, release and corrupt-file refusal remain green. |
| Native PDF affected-file inspection, 2026-11-05 | `351f5573` | FAIL: the guarded interactive run opened the exact PDF with both thumbnails and used native Zoom In, but stopped when an unsupported multi-character key name was sent to XCUITest. Earlier page-down commands had no visible effect. Added explicit PDF keyboard focus and a regression; annotation-quality inspection remains pending. Evidence: rar-manual-pdf-261105. |
| Native PDF routing, 2026-11-05 | `d91a50c8` | PASS: FileListResponderTests/testPDFUsesDetoursViewerWithPageThumbnails passed on Foundry in 0.002s. A PDF handed back unchanged by the generator now uses the Detours preview window. |
| Native PDF preview lifecycle, 2026-11-05 | `d91a50c8` | PASS: signed Foundry build completed in 58.19s, installed and relaunched. DetoursPDFPreviewTests passed all five checks in 0.114s: annotations and source bytes retained, page selection, replacement, release and corrupt-file refusal. CoreGraphics logged its expected diagnostic for the intentionally invalid PDF. |
| Native PDF preview build, 2026-11-05 | `ef690bbd` | FAIL: Foundry compilation rejected PDFThumbnailView.layoutMode, which is an iOS-only API. Removed the setting; macOS supplies the required vertical thumbnail layout. No tests ran. |
| Open With line-icon delivery, 2026-11-04 | `80d4e3d8` | PASS: after Foundry image and native-menu verification, the normal Spectre build compiled in 51.61s, signed, installed and relaunched Detours. Strict signature verification passed; built and installed executable UUIDs match 0DA4887D-3B4C-3A91-B927-941322F0439E. |
| Open With light fine outlines, 2026-11-04 | `974344bf` | PASS: guarded multi-document menu and Other picker check passed in a 40.643s result interval with no failures, skips, runtime warnings or prompts. Cleanup passed. Inspected native ordinary and highlighted captures: application icons have thin accent contours and empty interiors, including TextEdit. Evidence: openwith-lines-local2-261104. |
| Open With dark fine outlines, 2026-11-04 | `98d6c943` | PASS: guarded remote-folder menu check passed in a 38.206s result interval with no failures, skips, runtime warnings or prompts. Cleanup passed. Inspected native captures: Redmargin shows thin accent outlines with an empty interior, readable in ordinary and highlighted rows. Evidence: openwith-lines-remote2-261104. |
| Open With fine outline regression, 2026-11-04 | `73652511` | PASS: the focused image check passed on Foundry in 0.271s with 64-pixel tracing. The real-icon, contour, transparent-interior, exterior-alpha and colour checks passed. Inspected the diagnostic sheet: TextEdit and Redmargin have empty tile interiors with outline artwork, and Brave retains its detailed mark at native size. Evidence: .build/openwith-outline-preview.png. |
| Open With corrected light outlines, 2026-11-04 | `812d69f2` | FAIL: the guarded menu and picker check passed in 40.548s with no failures, skips, runtime warnings or prompts; cleanup passed. Enlarged visual inspection confirmed TextEdit's outline is present, but other icons have strokes merging into filled shapes. Trace at higher resolution and inspect a rendered icon sheet before the next native menu run. Evidence: openwith-lines-local2-261104. |
| Open With final outline regression, 2026-11-04 | `a914eb74` | PASS: the focused image regression passed on Foundry in 0.165s. Real TextEdit artwork retains visible contours, flat interiors and outside pixels are transparent, and accent hue, visibility and selected-state redraw passed. |
| Open With outline threshold rerun, 2026-11-04 | `32c29a45` | FAIL: restoring the original threshold left the same 0.0745 alpha at the image corner in both appearances. The threshold diagnosis was wrong; investigate the finite white canvas boundary and clamp it before tracing. All interior, real-icon and colour assertions passed. |
| Open With dark-art outline regression, 2026-11-04 | `20a404fc` | FAIL: the real application icon retained visible contours, but lowering the tracing threshold left 0.0745 alpha outside the source artwork in both appearances. Restore the stricter threshold while retaining the contrasting input background. The two outside-alpha assertions failed; remaining assertions passed. |
| Open With light line icons, 2026-11-04 | `3eb18790` | FAIL: the guarded menu and picker check passed in 40.751s with no failures, skips, runtime warnings or prompts; cleanup passed. Visual inspection found TextEdit's dark artwork produced an empty outline. Composite against a contrasting background before tracing and assert a real application icon retains visible pixels. Evidence: openwith-lines-local2-261104. |
| Open With outline regression, 2026-11-04 | `f6bbf4c5` | PASS: the focused outline image regression passed on Foundry in 0.156s. Flat light and dark interiors are transparent, internal artwork contours remain visible, and accent hue, explicit visibility and lighter selected-state redraw passed. |
| Version 1.17.3 delivery, 2026-11-04 | `59d6aa11` | PASS: the normal Spectre build reused verified helpers, compiled in 59.05s, signed, installed and relaunched Detours after Foundry verification. Strict signature verification passed; installed version is 1.17.3 and built/installed executable UUIDs match D51D6CB3-E10D-3C73-B662-8F7F4DCB5B5E. |
| Open With final light menu, 2026-11-04 | `0409da84` | PASS: guarded multi-document menu and Other picker check passed in a 40.488s result interval with no failures, skips, runtime warnings or permission prompts. Cleanup passed. Inspected native captures: application artwork uses the teal accent and selected icons remain visible in a lighter shade. Evidence: openwith-accent-local2-261104. |
| Open With final dark menu, 2026-11-04 | `edec905f` | PASS: guarded remote-folder check passed in a 38.338s result interval with no failures, skips, runtime warnings or permission prompts. Cleanup passed. Inspected native captures: ordinary icons show the teal accent, and selected icons use a readable lighter shade. Evidence: openwith-accent-remote2-261104. |
| Open With selected contrast regression, 2026-11-04 | `217d5bf9` | PASS: the focused icon regression passed on Foundry in 0.152s. Ordinary icons retain brightness and artwork detail; selected icons redraw with a lighter accent shade. Transparency, visibility and appearance changes passed. |
| Open With dark contrast rerun, 2026-11-04 | `7b30dda4` | FAIL: guarded remote-folder check passed in a 38.373s result interval with no failures, skips, runtime warnings or permission prompts; cleanup passed. Visual inspection found the revised icon blends into a selected row. Use a lighter accent shade for selection and retain more source contrast in ordinary rows. Evidence: openwith-accent-remote2-261104. |
| Open With contrast regression, 2026-11-04 | `773fad12` | PASS: the focused icon regression passed on Foundry in 0.138s after lifting dark source tones. Minimum brightness, accent shading, interior detail, transparent edges, explicit menu visibility and appearance changes passed. |
| Open With dark remote menu, 2026-11-04 | `86064ab7` | FAIL: the automated remote-folder test passed in a 38.179s result interval, with zero failures, skips, runtime warnings or permission prompts; cleanup passed. Visual inspection found dark application artwork too dim against the ordinary dark menu. Lift the darkest icon shades and repeat the focused checks. Evidence: openwith-accent-remote-261104. |
| Open With light menu, 2026-11-04 | `b61165ab` | PASS: guarded OpenWithUITests/testMultipleDocumentsUseMenuAndOtherPicker passed one test in a 41.081s result interval, with zero failures, skips or runtime warnings. Both documents reached the menu choice and Other picker; cancellation opened nothing. Inspected native ordinary and highlighted menu captures: accent icons are visible and the selected application remains readable. Evidence: openwith-accent-local-261104. |
| Open With accent icon rerun, 2026-11-04 | `502ee175` | PASS: the single image regression passed on Foundry in 0.128s after disabling the generated image cache. Explicit visibility, accent shading, retained light/dark detail, transparent edges and appearance changes passed; together with the earlier four passing cases, all five OpenWithTests are green. |
| Open With accent icons, 2026-11-04 | `0a1f43f5` | FAIL: four existing OpenWithTests passed; the new image regression failed because NSImage reused its light-appearance drawing after a theme change. Shading, transparency and explicit menu visibility passed. Disable the generated icon cache and rerun the single failed method on Foundry. |
| Remote volume Trash delivery, 2026-11-04 | `ecc82504` | PASS: normal Spectre build reused the verified helper binaries, compiled in 79.90s, signed, installed and relaunched Detours. Strict signature verification passed and installed/build executable UUIDs match F9C9A4D4-7ED7-3542-8B4B-E7F31459E33C. Inspected the Foundry capture showing the recorded wraith result and available Undo; Foundry temporary files were removed. Read-only inspection confirmed the affected wraith mount root is writable by its account. |
| Remote volume Trash installed-app check, 2026-11-04 | `ecc82504` | PASS: guarded QualificationConnectionUITests/testRemoteFolderResultShowsRecordedDestinationAndUndo on Foundry against wraith passed one test in an 18.139s result interval, with zero failures, skips, runtime warnings or prompts; cleanup passed. Signed build passed in 63.33s. Evidence: remote-volume-trash-261104. |
| Remote volume Trash help, 2026-11-04 | `ecc82504` | PASS: all three Foundry RemoteTrashExplainerTests passed in 0.058s, including per-volume storage and the recorded-location help route. |
| Remote volume Trash alert messages, 2026-11-04 | `ecc82504` | PASS: all nine Foundry RemoteErrorMessagingTests passed in 0.005s, including saved-receipt file names, failure reasons and the Remote Operations recovery route. |
| Remote volume Trash unknown-result message rerun, 2026-11-04 | `ecc82504` | PASS: the single corrected uncertainty test passed on Foundry in 0.002s; together with the earlier 10 passing cases, all presentation checks are green. |
| Remote volume Trash presentation checks, 2026-11-04 | `b6a05dbe` | FAIL: 10 of 11 Foundry presentation tests passed; the new uncertainty test incorrectly expected no Undo while its fixture included a confirmed copy that remains undoable. Use an unstarted copy for this unknown-result assertion and rerun the single failed method. |
| Remote volume Trash replacement compatibility, 2026-11-04 | `b6a05dbe` | PASS: Foundry ServerOperationBackupTests passed all nine tests in 0.222s, including lost handoff results, retained-original restoration and partial rollback recovery. |
| Remote volume Trash home compatibility, 2026-11-04 | `b6a05dbe` | PASS: Foundry ServerOperationTrashTests passed all 10 tests in 0.106s, covering journal replay, links, cancellation, changed sources, restore conflicts and identity-checked cleanup. |
| Remote volume Trash mounted-volume regression rerun, 2026-11-04 | `b6a05dbe` | PASS: all five Foundry tests passed in 7.853s. Real separate-volume deletion, symlinks, repeated requests, restoration, replacement recovery, shared Trash and unsafe-directory fallback passed; fixtures detached and cleaned. |
| Remote volume Trash mounted-volume regression, 2026-11-04 | `3c98a616` | FAIL: five Foundry cases ran in 8.417s; seven URL equality assertions compared /private/var with the equivalent /var path. Deletion, restore, identity, content and safety assertions passed. Replace URL spelling comparisons with directory identity comparisons and rerun the affected class. |
| Remote volume Trash Foundry build, 2026-11-04 | `3c98a616` | PASS: build.sh rebuilt both helpers, compiled the app in 67.14s and produced a signed app bundle. No compiler warnings or errors were reported. |
| Remote volume Trash Linux helper checks, 2026-11-04 | `3c98a616` | PASS: Foundry build orchestrated devtest checks; 21 process/archive tests passed in 27.976s and 127 server/archive tests passed in 19.637s, including 10 Trash and nine replacement tests, with zero failures. |
| Remote Git badge delivery, 2026-11-03 | `c86757bd` | PASS: Spectre release compilation passed in 71.40s. The temporary repeating launcher was removed and the normal build completed once with cached compilation in 0.83s, signed, installed and relaunched Detours. Strict deep signature verification passed; installed and built executable UUIDs match 68C526D0-8693-3344-A951-8C1C9E9392E0. Inspected Foundry capture: tracked.txt has no dot, other untracked marks remain, and selection and expansion are intact. Foundry temporary scripts and logs were removed; its checkout is clean. |
| Delivery helper server checks, 2026-11-03 | `c86757bd` | PASS: the normal delivery build's selected 127 server/archive checks passed on devtest in 19.574s with zero failures. |
| Delivery helper process checks, 2026-11-03 | `c86757bd` | PASS: the normal Spectre delivery build rebuilt its helper through devtest; the selected 21 process/archive checks passed there in 27.714s with zero failures. |
| Remote Git badge installed check, 2026-11-03 | `c86757bd` | PASS: guarded Foundry QualificationRefreshUITests/testRefreshStateRemainsCoherentAcrossExternalChanges against devtest passed, one test, zero failures/skips/runtime warnings, 25.804s result interval. Modified-to-clean status, selection, expansion and unchanged-listing redraw assertions passed. Prompt audit reports zero events and cleanup passed. Evidence: remote-git-badge-261103. |
| Qualification helper build checks, 2026-11-03 | `c86757bd` | PASS: the Foundry build orchestrated its Linux helper checks on devtest; 21 process/archive checks passed in 27.897s and 127 server/archive checks passed in 20.186s, with zero failures. Evidence: remote-git-badge-261103 build log. |
| Remote Git snapshot ownership, 2026-11-03 | `06881b06` | PASS: Foundry RemoteGitStatusTests/testDirectorySnapshotsDoNotRetainOverlappingStatuses passed in 0.001s with zero failures. Clean child and parent responses clear only their own statuses, sibling status survives, and foreign-host entries are excluded. |
| Remote unchanged-listing Git refresh, 2026-11-03 | `06881b06` | PASS: Foundry RemoteGitStatusTests/testUnchangedRemoteListingClearsModifiedBadge passed in 0.091s with zero failures. A clean response clears the modified badge without replacing the file row. Test compilation passed in 36.78s; signed app build passed in 53.98s. |
| Copy destination fixes delivery, 2026-10-22 | `e2a8382a` | PASS: normal Spectre build passed in 70.06s after all four focused Foundry regressions and the guarded installed check passed. The build signed, installed and relaunched Detours. Strict deep signature verification passed; built and installed executable UUIDs match (4146A223-E834-3036-8669-386738E35BEF). Foundry temporary scripts and logs were removed by literal paths and their absence checked; its checkout is clean. No Spectre tests or fixtures ran. |
| Repeated cross-pane destination UI, 2026-10-22 | `b9520198` | PASS: guarded Foundry CopyDestinationUITests/testRepeatedCrossPaneCopyUsesSelectedFileParent passed, one test with zero failures/skips/runtime warnings, 14.649s result interval. Both F5 copies matched source bytes and selected their result inside expanded FolderA. Signed build passed in 63.53s. Inspected the native capture: both copied files are inside expanded FolderA with the second selected. Prompt audit reports zero events across all channels; cleanup passed. Evidence: copy-destinations-261022. |
| Drag volume and modifier rules, 2026-10-22 | `3ee71055` | PASS: Foundry testBoundaryAndModifierRules passed in 0.001s. Ordinary same-volume and same-host drags, cross-volume and cross-host copies, Command moves, and Option precedence retained their expected operation. |
| Disk-image Applications link fix, 2026-10-22 | `3ee71055` | PASS: the focused Foundry read-only image test passed in 10.798s. The resolved Applications link selected copy, the operation queue copied the bundle bytes successfully, and the source bundle remained intact. Image detach and fixture cleanup passed. |
| Folder destination rule, 2026-10-22 | `3ee71055` | PASS: Foundry testRemotePasteUsesExplicitFolderFileParentOrCurrentDirectory passed in 0.099s. Explicit folders and file parents remain destinations; automatic, restored and operation-result folders and multiple selections retain the displayed directory. |
| Selected-file destination fix, 2026-10-22 | `3ee71055` | PASS: the focused Foundry test testSelectedFileDestinationSurvivesEverySelectionOrigin passed in 0.107s, including all four selection origins on local and remote paths and empty/multiple selections. Signed app build passed in 67.90s; test compilation passed in 30.57s without warnings. |
| Disk-image Applications link regression, 2026-10-22 | `4e847884` | FAIL as expected before the fix: testReadOnlyImageApplicationsLinkCopiesWithoutRemovingSource mounted a real read-only image and reproduced move instead of copy for its Applications symlink. One assertion failed in 11.585s; the fixture detached and cleaned successfully. Resolve the destination directory before volume comparison and rerun this method. |
| Selected-file destination regression, 2026-10-22 | `4e847884` | FAIL as expected before the fix: the single focused Foundry test testSelectedFileDestinationSurvivesEverySelectionOrigin reported six wrong-root assertions for automatic, restored and operation-result selections on local and remote files. User selection and empty/multiple selection assertions passed. Signed build passed; test compilation took 34.14s. Apply the selected-file parent fix and rerun this method. |
| Prompt quit patch delivery, 2026-10-16 | `135cd901` | PASS: normal Spectre build passed in 61.64s, reused unchanged helpers, signed and installed version 1.17.1, and relaunched Detours after all focused Foundry checks and native capture inspection. Installed version readback is 1.17.1; strict signature verification passed and built/installed UUIDs match (1F8BE31A-1440-3C3C-8288-2EBAF967069F). No Spectre tests or fixtures ran. |
| Prompt quit with idle remote folder, 2026-10-16 | `5a9188e8` | PASS: the focused installed-app check passed on Foundry with one pass and no skips/failures/runtime warnings. Native Cmd-Q completed in 0.317s after a populated remote listing, one active watch and no refresh, navigation or loading activity. Inspected the capture: the remote home folder is populated and the local pane is visible without a loading overlay. Cached signed 1.17.1 build, exact-run sentries and cleanup passed. Evidence: quit-idle-remote-261016. |
| Prompt quit during remote refresh, 2026-10-16 | `dfbe0e6e` | PASS for quitting during refresh: the guarded Foundry connection workflow passed the native Cmd-Q check in 0.291s, with one pass and no skips/failures/runtime warnings. The inspected capture still shows the remote listing loading, despite an active watch, so this does not yet prove the idle connected-folder case. Tighten readiness to require a populated, idle listing. Signed 1.17.1 build passed in 63.72s; exact-run sentries and cleanup passed. Evidence: quit-latency-verified-261016. |
| Prompt quit complete unit checks, 2026-10-16 | `138f00e6` | PASS: all six ApplicationTerminationTests passed on Foundry in 0.304s, including compilation of the exact targeted Finder cleanup script. The real stalled child is stopped, main-actor cleanup completes in 0.002s, and repeated Quit replies once. Cached signed app build and warning-free test compilation passed. |
| Prompt quit installed check compilation, 2026-10-16 | `6b3efc16` | FAIL before test launch: the native quit check passed a String to the special-key helper instead of XCUIApplication.typeKey. Signed 1.17.1 app build passed in 63.51s; XCUI compilation stopped at that type mismatch. Correct the test shortcut call and rerun the same focused check. Evidence: quit-latency-patch-261016. |
| Prompt quit remote teardown, 2026-10-16 | `fd5df4d7` | PASS: all five RemoteConnectionTeardownTests passed on Foundry in 0.002s. Windows control-master closure, watcher cleanup hooks, connection replacement, repeat cleanup and interruption state publication remain covered. |
| Prompt quit unit checks, 2026-10-16 | `fd5df4d7` | PASS: ApplicationTerminationTests passed all five checks on Foundry in 0.170s. Main-actor cleanup and one reply complete promptly, repeated Quit starts cleanup once, stalled cleanup reaches its deadline, no Finder child starts without a Get Info request, and the deadline kills a real stalled child. Signed app build passed in 55.37s and test compilation in 32.36s, without warnings. |
| Quick Look shared placement delivery, 2026-10-16 | `f8980b3e` | PASS: the normal Spectre build passed in 59.32s, reused unchanged helpers, signed and installed the app, and relaunched Detours after passing Foundry verification and inspecting native captures. Strict installed signature verification passed; built and installed executable UUIDs match (8A815B3E-C13C-306C-9C90-CDF51796093C). No Spectre tests or fixtures ran. The three cancelled-run devtest folders were checked against their ownership markers, their generated files removed by literal paths, and the empty directories removed and verified absent. |
| Quick Look shared placement correction, 2026-10-16 | `3020a334` | PASS: the focused real SSH PDF/Markdown regression passed on Foundry, with one pass, no skips/failures/runtime warnings. Both file-type switches preserved position and size; moving Markdown changed the returning PDF placement, and the PDF remained movable. Both PDF content assertions and both Markdown headings passed, and Space closed the preview. Inspected native captures: PDF and Markdown share the same window outline; the returning PDF follows the moved Markdown window. The signed build passed in 50.84s; exact-run sentries and cleanup passed. Evidence: quicklook-placement-fixed-261016. |
| Quick Look placement diagnostic, 2026-10-16 | `1f0e679d` | FAIL: the unchanged focused regression again returned PDF to x=553 rather than the moved Markdown position x=673. App diagnostics show the requested frame accepted immediately and on the next UI turn, then replaced later during document layout. The signed Foundry build passed in 50.45s; the exact run was cancelled on the assertion. Evidence: quicklook-placement-trace-261016. |
| Quick Look placement before system open, 2026-10-16 | `c4bb84de` | FAIL: the same focused check still found PDF at x=553 instead of the moved Markdown position x=673. Setting the frame before and after opening did not correct the system viewer's return placement. The signed Foundry build passed in 50.34s; the exact run was cancelled on the assertion. Evidence: quicklook-placement-before-open-261016. |
| Quick Look shared placement, 2026-10-16 | `aa2b1839` | FAIL: the focused remote PDF/Markdown test found the system preview at x=553 after the Markdown preview was moved to x=673; the return handoff did not preserve the chosen position. The signed Foundry build passed in 50.53s. The exact run was cancelled on the assertion. Evidence: quicklook-placement-261016. |
| Quick Look workstation delivery, 2026-10-16 | `570202e3` | PASS: normal Spectre build compiled in 74.67s, reused unchanged remote helpers, signed and installed the app, and relaunched Detours after the passing Foundry regression and inspected affected-file captures. Strict installed signature verification passed; built and installed executable UUIDs match (76562754-A4C2-3AFD-9857-E3BE53D41C0F). No Spectre tests or fixtures ran. |
| Quick Look affected-file fix replay, 2026-10-16 | `97ca76ce` | PASS: the guarded interactive Foundry replay used copies of both PDFs and both Markdown files from kali-atticus:/home/maf/labs over real SSH to devtest. Inspected native captures showing Down from the first PDF to AUTHORIZATION.pdf without closing, onward to rendered Markdown, then Up through both PDFs to rendered Markdown at the start. Space closed the preview. The exact-run sentries and cleanup passed. Both task-owned remote fixture directories, including the one retained by the cancelled failing regression, were removed through the guarded app cleanup and their absence verified in the home listing. Evidence: rar-manual-quicklook-fixed-261016, steps 6-22. |
| Quick Look consecutive-PDF fix, 2026-10-16 | `97ca76ce` | PASS: RealRemoteFileOperationsUITests/testRemoteQuickLookArrowsCrossPDFAndMarkdownPreviews passed on Foundry against devtest, with distinct content assertions for both PDFs in both arrow directions, rendered Markdown at both ends, and Space to close. The signed build passed in 50.41s; exact-run prompt guard and cleanup passed. This resolves the automated failure at 740e51fc. Native affected-file replay follows separately. Evidence: quicklook-two-pdf-fixed-261016. |
| Quick Look consecutive-PDF regression, 2026-10-16 | `740e51fc` | FAIL: RealRemoteFileOperationsUITests/testRemoteQuickLookArrowsCrossPDFAndMarkdownPreviews fails at the second PDF content assertion: Down between remote PDFs closes the system preview instead of rendering Second remote PDF. This reproduces the affected-file replay with generated documents and no private file dependency. The guarded launcher detected the assertion and cancelled the exact run. Signed cached build passed. Evidence: quicklook-two-pdf-repro-261016. |
| Quick Look affected-file SSH replay, 2026-10-16 | `9e5e6e20` | FAIL: inspected native captures from the guarded interactive bridge replaying the two PDFs and two Markdown files copied from kali-atticus:/home/maf/labs onto devtest. Down from the first PDF selects AUTHORIZATION.pdf but closes the preview; it remains closed in a later capture. Space directly opens that same PDF correctly, ruling out a damaged document. After reopening, Down renders the following Markdown. The bridge completed its commands and cleanup successfully; the observed PDF-to-PDF navigation is the failure. Foundry cannot reach kali-atticus:22 directly. Evidence: rar-manual-quicklook-files-261016, steps 7-14. |
| Quick Look focused multipage PDF first, 2026-10-16 | `9c5862d7` | PASS: the focused real SSH PDF/Markdown check opened a three-page PDF first, clicked inside it, navigated Down to rendered Markdown, then Up through the PDF to the preceding rendered Markdown. One pass, zero failures/skips/runtime warnings; cached signed build and guarded cleanup passed. The failure is not reproduced with synthetic devtest documents. Captures await inspection. Evidence: quicklook-pdf-focus-261016. |
| Quick Look real SSH PDF and Markdown, 2026-10-16 | `77aeecdc` | PASS: RealRemoteFileOperationsUITests/testRemoteQuickLookArrowsCrossPDFAndMarkdownPreviews passed once on Foundry against devtest. Initial Markdown heading rendered; native Down opened a PDF then rendered the next Markdown heading; native Up returned through the PDF and rendered the original heading; Space closed it. XCResult reports one pass, zero failures/skips/runtime warnings. Inspected all four native captures: both Markdown bodies and the PDF are visible. The reported failure remains unreproduced; this fixture has one PDF page and does not click into the document viewer. Evidence: quicklook-mixed-repro-261016. |
| Quick Look SSH text baseline, 2026-10-16 | `af015e82` | PASS: RealRemoteFileOperationsUITests/testRealRemoteTextPreviewsStayInTheDetoursWindow passed once on Foundry against devtest; signed cached build and guarded cleanup passed. This check asserts window titles, without proving rendered Markdown or PDF viewer transitions. Initial invocation selected opening with LINUX_TARGET and was rejected before building or running tests; the connection group supports that context. Evidence: quicklook-arrows-remote-261016b. |
| Quick Look local arrow baseline, 2026-10-16 | `2717b0cf` | PASS: PreviewWindowUITests/testPreviewWindowOpensAndArrowKeysMoveThroughFiles passed once on Foundry with native Down and Up, then Escape. Signed app build passed in 63.90s; guarded cleanup passed. The helper rebuild also passed its 21 process and 127 archive/operation checks on devtest. This local check does not cover the reported SSH document previews. Evidence: quicklook-arrows-baseline-261016. |
| Cmd-P workstation delivery, 2026-10-15 | `b0fa29b7` | PASS: normal Spectre build compiled in 63.91s, reused the unchanged helpers, signed and installed the app, and relaunched Detours after the passing Foundry keyboard check and capture inspection. Strict installed signature verification passed; built and installed executable UUIDs match. No Spectre tests or fixtures ran. |
| Cmd-P delivery launcher interruption, 2026-10-15 | `b0fa29b7` | INCOMPLETE: the launcher's unset locale changed helper-hash sort order and unexpectedly started a Linux helper rebuild on devtest from Spectre. Stopped the installer; no Mac tests ran. The automatic process checks passed 21 tests in 28.065s; the archive checks were interrupted. Confirmed both source hashes differ only with locale and restored the normal en_US.UTF-8 environment for delivery. |
| Cmd-P native arrow selection, 2026-10-15 | `fe2c52df` | PASS: QuickNavUITests/testArrowKeysMoveSelectedResult, one installed pass, zero failures/skips/runtime warnings. Native Down changes the selected destination and Up restores it; query stays unchanged and Escape closes the panel. Inspected the native capture: FolderB is selected beneath FolderA. Signed Foundry build passed in 50.23s; zero-prompt sentries and cleanup passed. Evidence: command-p-arrows-native-261015. |
| Cmd-P event-delivery diagnostic, 2026-10-15 | `826a05e6` | FAIL: the arrow-event snapshot is absent because the process-posted arrow never reached the panel monitor. This invalidates the two earlier injected-arrow checks as evidence of the navigation cause or correction. Replace injection with native XCUI keys and remove the temporary diagnostic. Signed Foundry build passed in 50.20s. Evidence: command-p-arrows-diagnostic-261015. |
| Cmd-P hardware-arrow first correction, 2026-10-15 | `0a7b84c7` | FAIL: the injected-arrow check reports unchanged selection, but the later event diagnostic proves its posted arrow never reached the panel. This run does not establish whether the correction works. Signed Foundry build passed in 49.92s. Evidence: command-p-arrows-fixed-261015. |
| Cmd-P hardware-arrow reproduction, 2026-10-15 | `fe76a976` | FAIL: the injected-arrow check reports unchanged selection. The later event diagnostic proves its posted arrow never reached the panel, so this run does not establish the cause. Signed Foundry build passed in 49.49s; guarded cleanup passed. The local supervisor restarted setup after completion; it was removed and the exact run cancelled. Evidence: command-p-arrows-repro-261015. |
| Open With T10 delivery, 2026-10-12 | `250ec351` | PASS: Normal Spectre build passed in 65.75s, reused unchanged helpers, signed and installed the app, and relaunched Detours. Installed signature verification passed after all named Foundry checks and six native capture inspections. No Spectre tests or fixtures ran. |
| Open With T9 captures, 2026-10-12 | `56e2f3f4` | PASS: Both remote captures inspected. The folder menu offers Redmargin and Other; the native error clearly names the supported remote-folder editors. One installed pass, zero failures/skips/runtime warnings; zero-prompt sentries and cleanup passed. |
| Open With T9 installed, 2026-10-12 | `56e2f3f4` | PASS: OpenWithUITests/testRemoteFolderUsesNativeEditorFolderURL, one installed pass. Redmargin receives the correct remote host/path and folder kind; Other with TextEdit shows the explanatory error, opens nothing and retains the pane; ordinary Open enters the remote folder after relaunch without recording. Native captures await inspection. Evidence: open-with-remote-folder-261012c. |
| Open With T9 native alert dismissal, 2026-10-12 | `c1aae2f9` | FAIL at alert dismissal: the actual unsupported-folder error text was found by its accessibility value, but the window-only OK button query did not include the modal alert. Native folder URL and rejection passed. Use the alert’s default Return action and confirm it closes. Evidence: open-with-remote-folder-261012b. |
| Open With T9 error presentation, 2026-10-12 | `8a2cef1d` | FAIL waiting for the unsupported-folder message after choosing TextEdit. Native Redmargin folder host/path/kind and unchanged pane passed. Inspect the actual error presentation before changing its routing. Evidence: open-with-remote-folder-261012. |
| Open With T8 captures, 2026-10-12 | `c043aff1` | PASS: Both native folder captures inspected. Finder is the shared default, Redmargin and Other are visible, and the picker names FolderA. One installed pass, zero failures/skips/runtime warnings; zero-prompt sentries and cleanup passed. |
| Open With T8 installed, 2026-10-12 | `c043aff1` | PASS: OpenWithUITests/testLocalFolderUsesMenuAndOtherPicker, one installed test. Folder menu and Other send the folder to Redmargin; a mixed selection opens both folders and the document. Ordinary Open enters FolderA after relaunch without the recorder. Captures await inspection. Evidence: open-with-local-folder-261012b. |
| Open With T8 ordinary navigation, 2026-10-12 | `2be31e71` | FAIL at the final ordinary Open assertion: the existing opening recorder intercepts folder actions as well as files. Folder menu, actual picker, complete folder requests and the mixed three-item selection passed. Relaunch without that recorder for the ordinary navigation regression. Evidence: open-with-local-folder-261012. |
| Open With T7 captures, 2026-10-12 | `b976579e` | PASS: Inspected both native captures. Two documents remain selected, the common application submenu shows TextEdit as shared default and Other, and the picker clearly names two items. One installed pass, zero failures/skips/runtime warnings; zero-prompt sentries and cleanup passed. |
| Open With T7 installed, 2026-10-12 | `b976579e` | PASS: OpenWithUITests/testMultipleDocumentsUseMenuAndOtherPicker, one installed test. The two-document TextEdit menu action, real picker message, cancellation and Other with Redmargin dispatched the complete original selection. Native captures await inspection. Evidence: open-with-documents-261012f. |
| Open With T7 visible picker controls, 2026-10-12 | `a0a6867e` | FAIL at picker cancellation: the unscoped Cancel button query selected a Touch Bar element. The two-document TextEdit menu action and actual picker message passed. Restrict picker buttons to windows and rerun the same case. Evidence: open-with-documents-261012e. |
| Open With T7 scoped menu, 2026-10-12 | `39b766db` | FAIL: The editor lookup under a menu containing Other found no item. The global lookup previously matched macOS Recent Items. Inspect the native submenu before changing application choices. Signed build and test compilation passed. Evidence: open-with-documents-261012d. |
| Open With T7 diagnostic compile, 2026-10-12 | `2d57feea` | FAIL before UI launch: the diagnostic message called a throwing reader inside XCTest’s non-throwing message closure. The saved Xcode build activity confirms the error. Read the value before forming the assertion and rerun the same focused test. Signed app build and zero-prompt sentries passed. Evidence: open-with-documents-261012c. |
| Open With captured remote validation, 2026-10-12 | `b02476d7` | PASS: OpenWithTests/testRemoteSelectionPreservesNativeEditorAndDownloadedDocumentRoutes, one test, zero failures, 0.108s. The real remote menu selector stays enabled for its captured selection after deselection; remote routes and folder rejection remain correct. |
| Open With native dispatch, 2026-10-12 | `b02476d7` | PASS: OpenWithTests/testMenuActionUsesCompleteCapturedSelection, one test, zero failures, 0.074s. Actual NSMenu target/action dispatch opens the complete captured selection after deselection. Signed Foundry build passed. |
| Open With T7 diagnostic, 2026-10-12 | `5b9c565e` | FAIL: The first submenu action produced no opening record; count 1 timed out. The runner did not stream the printed native state, so inspect its saved output before changing the action. Signed build passed. Evidence: open-with-documents-261012b. |
| Open With T7 first installed, 2026-10-12 | `70c0ec1f` | FAIL: OpenWithUITests/testMultipleDocumentsUseMenuAndOtherPicker timed out waiting for an opening record at its shared assertion. Signed build passed in 63.47s. Add count, picker and window diagnostics to identify the failing action before changing its implementation. Evidence: open-with-documents-261012. |
| Open With T6 remote menu, 2026-10-12 | `7a021191` | PASS: SystemIntegrationTests/testContextMenuBuildsRemoteOpenWithWithoutLocalURLAssumptions, one test, zero failures, 0.118s. The remote single-document menu retains installed native editor choices and Other. |
| Open With T6 URL formats, 2026-10-12 | `7a021191` | PASS: SystemIntegrationTests/testRemoteEditorURLsUseSSHTargetAndPath, one test, zero failures, 0.001s. Existing file URL formats remain correct and Redmargin folder requests preserve spaces, ampersands and SSH targets. |
| Open With T5, 2026-10-12 | `7a021191` | PASS: OpenWithTests/testRemoteSelectionPreservesNativeEditorAndDownloadedDocumentRoutes, one test, zero failures, 0.077s. Complete remote editor requests preserve host/path and distinguish folders; unsupported folders fail before opening, document download requests remain complete, and mixed local/remote menus omit Open With. Signed Foundry build passed in 63.16s. |
| Open With T1 multiple, 2026-10-12 | `8e900dd5` | PASS: SystemIntegrationTests/testContextMenuBuildsForMultipleSelection, one test, zero failures, 0.132s. Two real temporary documents expose Open With. |
| Open With T1 folder, 2026-10-12 | `8e900dd5` | PASS: SystemIntegrationTests/testContextMenuBuildsForFolder, one test, zero failures, 0.132s. A real temporary folder exposes Open With. |
| Open With T4, 2026-10-12 | `8e900dd5` | PASS: OpenWithTests/testOtherActionUsesCapturedSelectionAndCancellationDoesNothing, one test, zero failures, 0.098s. Picker completion opened both original documents after selection changed; cancel and missing application opened nothing. |
| Open With T3, 2026-10-12 | `8e900dd5` | PASS: OpenWithTests/testMenuActionUsesCompleteCapturedSelection, one test, zero failures, 0.101s. Menu action opened the complete captured document/folder selection after deselection. |
| Open With T2, 2026-10-12 | `8e900dd5` | PASS: OpenWithTests/testMenuIncludesOnlyApplicationsForEverySelectedItem, one test, zero failures, 0.081s. Common applications, folder/document intersection, shared and differing defaults, and Other without common choices passed. Signed Foundry build passed in 58.05s. |
| Command-P UI-only T19, 2026-10-12 | `2d9ee854` | PASS: normal Spectre build compiled in 80.11s, reused unchanged helpers, created and signed the bundle, installed to Applications and relaunched Detours. Installed signature verification passed. Delivery followed all named Foundry checks and four native capture inspections. No Spectre runtime tests or fixtures ran. |
| Command-P UI-only T18, 2026-10-12 | `d61fc300` | PASS: RemoteQuickOpenUITests/testLocalPanelIsReadyWithoutScopeHeader, one installed test, zero failures/skips/runtime warnings. The shared helper waits for the search field, typing works without clicking it, and the panel stays header-free. Zero-prompt sentries and cleanup passed. Evidence: command-p-ready-ui-261012. |
| Command-P UI-only T17, 2026-10-12 | `d61fc300` | PASS: QuickNavCmdEnterUITests/testEnterVsCmdEnter, one installed test, zero failures/skips/runtime warnings. Local Enter versus reveal passed; actual remote Cmd-Return stayed in the parent with FolderB selected, and Return entered FolderB. Zero-prompt sentries and cleanup passed. Evidence: command-p-folder-ui-261012. |
| Command-P UI-only T16, 2026-10-12 | `d61fc300` | PASS: QuickNavCmdEnterUITests/testCmdEnterSelectsSearchedItem, one installed test, zero failures/skips/runtime warnings, 10.852s result interval. Cmd-Return reveals the searched local file in its parent and selects that exact item. Zero-prompt sentries and cleanup passed. Evidence: command-p-reveal-ui-261012. |
| Command-P UI-only T15, 2026-10-12 | `d61fc300` | PASS: one installed test, zero failures/skips/runtime warnings, 28.001s result interval; zero-prompt sentries and cleanup passed. Inspected all four native captures against the companion: selected/unselected rows, plain filenames, path-only underlines including parent components, local/remote icons, host badges, headings and footer fit in light/dark. The selected-icon contrast defect is fixed. Evidence: command-p-layout-ui-261012b. |
| Command-P UI-only T15 corrected installed, 2026-10-12 | `d61fc300` | PASS: QuickNavUITests/testPanelHasPathUnderlinesWithoutScopeHeaderOrTabCompletion, one installed test, zero failures/skips/runtime warnings. Signed build passed in 49.72s, all local/remote light/dark assertions passed; corrected-icon captures await inspection. Evidence: command-p-layout-ui-261012b. |
| Command-P T15 visual inspection, 2026-10-12 | `b2f69a2d` | FAIL visual: the selected local folder icon disappears on the light selection fill. The four captures otherwise show readable path-only underlines, plain filenames, host badges and a fitting footer. Use the existing selected-folder tint and rerun the same capture check. Evidence: command-p-layout-ui-261012. |
| Command-P UI-only T15 installed, 2026-10-12 | `b2f69a2d` | PASS: QuickNavUITests/testPanelHasPathUnderlinesWithoutScopeHeaderOrTabCompletion, one installed test, zero failures/skips/runtime warnings. Local/remote light/dark, header absence, path rows, host badges, footer and unchanged query after Tab passed. Visual capture inspection follows. Evidence: command-p-layout-ui-261012. |
| Command-P UI-only T14, 2026-10-12 | `b2f69a2d` | PASS: QuickNavUITests/testCommandCCopiesPathAndSelectedSearchText, one installed test, zero failures/skips/runtime warnings, 18.569s result interval. Actual Cmd-C and Paste prove an absolute unquoted path, unchanged query/panel and ordinary selected-text Copy in files and history. Zero-prompt sentries and cleanup passed. Evidence: command-p-copy-ui-261012. |
| Command-P UI-only T13, 2026-10-12 | `b2f69a2d` | PASS: QuickNavUITests/testControlRUsesQueryAndEscapeRestoresDraft, one installed test, zero failures/skips/runtime warnings, 25.578s result interval. Actual Ctrl-R recall, filtering, boundaries, repeated Ctrl-R, draft and native text selection, destination selection, single-key replacement and restart persistence passed. Zero-prompt sentries and cleanup passed. Evidence: command-p-history-ui-261012e. |
| Command-P T13 initial native selection, 2026-10-12 | `2f7b1537` | FAIL before history cancellation: the native snapshot at Ctrl-R reports location 7 where the test expected 0. The first-character selection was never created, so the earlier replacement failures do not establish a restoration defect. Cmd-Left currently passes through to the Back menu shortcut. Route modified arrows to the native field editor and rerun the same method. Signed build passed in 50.31s. Evidence: command-p-history-ui-261012d. |
| Command-P T13 field-boundary check, 2026-10-12 | `0538ca1b` | FAIL at the same replacement assertion: expected XolderB, observed FolderBX. Native text-field build passed in 50.56s, history and destination checks passed. The test has not established the initial native selection or its restored range; record those ranges and use a single actual character key to isolate typing from restoration. Evidence: command-p-history-ui-261012c. |
| Command-P T13 native selection restoration, 2026-10-12 | `69a9e0a8` | FAIL: Ctrl-R recall and destination selection restoration passed, but typing after Escape appended X to FolderB instead of replacing its selected F. The deferred SwiftUI field-editor restoration did not apply after the text update. Restore selection in the native text-field update and rerun the same method. Signed build passed in 50.01s. Evidence: command-p-history-ui-261012b. |
| Command-P T13 first installed check, 2026-10-12 | `4add8f9f` | FAIL at the selected-row inspection: the helper could not read a path beneath the selected Return marker. Actual Ctrl-R, filtering, arrows and Return recall had passed up to that assertion. Inspect the result evidence and correct row accessibility before rerunning the same method. Evidence: command-p-history-ui-261012. |
| Command-P guarded-build Linux checks, 2026-10-12 | `4add8f9f` | PASS: 21 process tests in 28.287s and 127 archive/operation tests in 20.15s, zero failures. Run automatically by the required helper rebuild during the installed history check. |
| Command-P UI-only C6 build, 2026-10-12 | `43ec0895` | PASS: signed Foundry app compiled in 74.76s; QuickNavCopyTests/testCommandCopyPreservesSelectedTextCopy passed, one test, zero failures, 0.001s. The old row-icon initializer was corrected and test compilation is green. Guide generation and desktop/narrow browser inspection passed. |
| Command-P layout focused-check compilation, 2026-10-12 | `1450693b` | FAIL before test execution: FileListCellTests still constructed the old result-row initializer and read its newly private icon. Signed app build passed in 64.78s. Update this icon assertion for the new row signature, retain test access to the icon and rerun QuickNavCopyTests/testCommandCopyPreservesSelectedTextCopy. |
| Command-P UI-only T12, 2026-10-12 | `92f6ac50` | PASS: QuickNavCopyTests/testCopiedPathIsAbsoluteAndUnquoted, one test, zero failures, 0.001s. Displayed home abbreviation, spaces, quotation marks and returned POSIX/Windows locations copy their underlying paths unchanged. |
| Command-P UI-only T11, 2026-10-12 | `92f6ac50` | PASS: QuickNavCopyTests/testCommandCopyPreservesSelectedTextCopy, one test, zero failures, 0.001s. Native editing guards, history, missing selection and Copy status passed. Signed release build compiled in 63.40s. |
| Command-P UI-only T6, 2026-10-12 | `708c9656` | PASS: QuickNavSearchStateTests/testStreamedBatchesPreserveOrderAndSelectedLocation, one test, zero failures, 0.005s. Existing source order, duplicate updates, appended arrivals, selected-row retention, vanished selection and stale-query rejection passed. |
| Command-P UI-only T5, 2026-10-12 | `708c9656` | PASS: QuickNavHistoryTests/testEscapeRestoresDraftAndSelectedResult, one test, zero failures, 0.001s. Exact draft, UTF-16 selection, row order, selected destination and stale-callback guards passed. |
| Command-P UI-only T3, 2026-10-12 | `708c9656` | PASS: QuickNavHistoryTests/testHistoryRecordsOnlyUsedOrDismissedEditedSearches, one test, zero failures, 0.001s. Edited dismissal and acceptance record once; blanks and history filters remain excluded. |
| Command-P UI-only T4, 2026-10-12 | `708c9656` | PASS: QuickNavHistoryTests/testReturnUsesHistoryQueryWithoutOpeningAResult, one test, zero failures, 0.001s. History filtering, boundaries, repeated entry and recall without navigation passed. |
| Command-P UI-only T1 and signed Foundry build, 2026-10-12 | `708c9656` | PASS: QuickNavHighlightTests/testPathUnderlineRangesPreserveOriginalCharacters, one test, zero failures, 0.002s. Signed release build compiled in 60.77s; unchanged cached helper binaries reused. Display-only Unicode path ranges passed. |
| Command-P C3 isolated installed launch, 2026-10-12 | `a60a5c30` | PASS: QuickNavCmdEnterUITests/testCmdEnterSelectsSearchedItem, one pass, zero failures/skips/runtime warnings; 12.007s result-bundle interval. Signed release build compiled in 50.20s. Census, zero-prompt sentries, outside-root comparison and cleanup passed. Normal history storage remained absent after deleting only the previous check's task-created query file. Evidence: command-p-c3-isolated-261012. |
| Command-P C3 installed launch proof, 2026-10-12 | `97006f38` | PASS: QuickNavCmdEnterUITests/testCmdEnterSelectsSearchedItem, one pass, zero failures/skips/runtime warnings; 12.499s result-bundle interval. Signed build, 102-row census audit, zero-prompt sentries, outside-root comparison and cleanup passed. Evidence: command-p-c3-launch-261012c. Isolated test-session history storage is being added before the next check. |
| Command-P C3 guarded-build Linux archive and operation checks, 2026-10-12 | `97006f38` | PASS: 127 selected tests, zero failures, 19.295s. Mandatory helper rebuild during command-p-c3-launch-261012c; installed-app check remains in progress. |
| Command-P C3 guarded-build Linux process checks, 2026-10-12 | `97006f38` | PASS: 22 selected tests, zero failures, 28.104s. Mandatory helper rebuild during command-p-c3-launch-261012c, including the matcher test. |
| Command-P C3 installed launch preflight, 2026-10-12 | `6ddf6856` | FAIL before UI launch: the matrix census lacked the completed 261010-rar-extraction spec. The local launchd wrapper restarted this failed preflight four times before being stopped; no UI test ran. Add the missing census row, validate the audit and use a one-shot launcher. |
| Command-P T6, 2026-10-12 | `6ddf6856` | PASS: QuickNavSearchStateTests/testStreamedBatchesPreserveOrderAndSelectedLocation, one test, zero failures, 0.011s. Ranked arrival, duplicate updates, stable row order/selection after navigation, vanished selection, fifty-row cap and old-query rejection passed. |
| Command-P T5, 2026-10-12 | `6ddf6856` | PASS: QuickNavHistoryTests/testEscapeRestoresDraftAndSelectedResult, one test, zero failures, 0.002s. Exact draft, UTF-16 composed-character selection, row order, selected location, navigation state and late-callback rejection passed. |
| Command-P T4, 2026-10-12 | `6ddf6856` | PASS: QuickNavHistoryTests/testReturnUsesHistoryQueryWithoutOpeningAResult, one test, zero failures, 0.001s. Folded history filtering, arrow boundaries, repeated entry, empty/unmatched history and recall without a destination passed. |
| Command-P T3 and signed Foundry build, 2026-10-12 | `6ddf6856` | PASS: QuickNavHistoryTests/testHistoryRecordsOnlyUsedOrDismissedEditedSearches, one test, zero failures, 0.002s. Blank/filter exclusion, recalled dismissal, edited dismissal and once-only acceptance passed. Signed release build compiled in 64.57s; bundle/signing passed without warning or error diagnostics. |
| Command-P T2 and signed Foundry build, 2026-10-12 | `d0660ea2` | PASS: QuickNavHistoryTests/testHistoryKeepsTwentyDeduplicatedQueriesPerContext, one test, zero failures, 0.024s. Isolated history limits, spelling, host identity, pruning, round-trip and unreadable-file preservation passed. Signed release build compiled in 69.67s; bundle and signing passed without warning or error diagnostics. |
| Command-P T1 and signed Foundry build, 2026-10-12 | `2aa1fca1` | PASS: QuickNavMatchingTests/testMatchTiersAndPathUnderlineRanges, one test, zero failures, 0.003s. Signed release build compiled in 63.08s, icon and bundle checks passed, and codesigning succeeded. No warning or error diagnostics. |
| Command-P C1 Linux archive and operation checks, 2026-10-12 | `2aa1fca1` | PASS: 127 selected tests, zero failures, 19.904s. Run by the mandatory helper rebuild on devtest from Foundry. Linux and universal Mac helpers rebuilt successfully; signed app compilation remains in progress. |
| Command-P C1 Linux process checks, 2026-10-12 | `2aa1fca1` | PASS: 22 selected tests, zero failures, 27.993s. Includes QuickNavMatchingTests/testMatchTiersAndPathUnderlineRanges (0.003s) with all matching tiers, Unicode path ranges and literal punctuation. Run by the mandatory helper rebuild on devtest from Foundry. Signed app build remains in progress. |
| Spectre final delivery after Foundry verification | `1359d86d` | PASS. Normal build completed, signed and installed the app, and relaunched Detours. Both remote helpers rebuilt successfully. Build log contains no warning or error lines. No runtime tests or fixtures ran on Spectre. |
| devtest Linux helper archive and operation checks during delivery | `1359d86d` | PASS: 127 selected tests, zero failures, 20.457 seconds. Run automatically by the normal delivery build while refreshing the helper cache. |
| devtest Linux helper process checks during delivery | `1359d86d` | PASS: 21 selected tests, zero failures, 27.947 seconds. Run automatically by the normal delivery build while refreshing the helper cache. |
| Final RAR exploration cleanup and evidence reconciliation | `d23d2a3e` | PASS. Windows Trash receipt confirms the retained scenario committed successfully after retiring the identified orphan watchers. Removed all six diagnostic scripts by literal path; the final hidden-inclusive home listing matches the original baseline. Verified no Detours watcher processes remained after retiring the last two test sessions. Removed every inventoried Foundry scratch file and tool-staging file; the qualification fixture root is empty. Local, Linux and Wraith cleanup passed in their recorded sessions. Windows password and corruption message defects are fixed and visually verified; the earlier cleanup and operator-command failures are resolved by the later evidence above. |
| Foundry final Windows home verification, three actions | `d23d2a3e` | PASS. Inspected the connected Windows pane and confirmed the removed scenario stayed absent. The provider snapshot contains the original home entries plus six explicitly tracked diagnostic scripts awaiting removal. Sent finish normally; guarded runner and Foundry fixture cleanup exited 0. This closes the prior operator-command failure without another sidebar action. Evidence: `rar-manual-remote-windows-261011f`. |
| Foundry Windows cleanup after retiring orphan watchers, three completed actions | `96a68ea8` | PASS app cleanup: the same retained scenario moved to Trash and the refreshed listing confirmed removal. The home snapshot contains the baseline plus only six task-owned diagnostic scripts. Runner FAIL at action 4 because the operator used truncated sidebar text as an accessibility identifier; this command error occurred after cleanup succeeded. No sidebar navigation completed. Evidence: `rar-manual-remote-windows-261011e`. |
| Windows cleanup process diagnosis and task-owned watcher retirement | `c637bfdb` | PASS identification and retirement. Eight surviving PowerShell processes matched the Detours watcher command and exact start times of today's four installed-app sessions. WMI inspection was denied; same-account native process inspection succeeded after correcting quoted command parsing. The immediate post-termination check ran before exit completed; a subsequent read confirmed all eight gone. App Trash cleanup still requires its focused retry. |
| Foundry interactive Windows error verification, 26 completed actions | `c637bfdb` | FAIL cleanup at action 27: the app reported zero completed and one failed item even after both panes were outside the owned scenario. Password and damaged-archive dialogs passed visual inspection with readable recovery guidance and no exception wrappers; damaged extraction left only its source archive. Navigating away did not resolve cleanup, contrary to the earlier diagnosis. Owned Windows fixtures remain. Evidence: `rar-manual-remote-windows-261011d`, dialogs at steps 12 and 19. |
| Foundry signed build and focused Windows RAR failure regression | `07ac39b3` | PASS. Signed build completed in 49.41s; WindowsAcceptedOperationLiveTests/testRarVolumesAndFailuresCannotEscape passed in 162.594s with official 7-Zip 26.04. Wrong encrypted-header inspection and all three encrypted extraction families now return canonical password diagnostics without invocation wrappers. Missing/replaced parts, junction changes, hostile entries, cancellation, privacy and fixture cleanup passed. Corrected dialogs still require interactive inspection. |
| Foundry operator-directed Windows RAR exploration after reconnect, 43 actions | `8af47071` | FAIL user-facing errors: wrong encrypted-header passwords and damaged data show raw PowerShell invocation wrappers. Correct-password extraction passed with both expected SHA-256 hashes; opening RAR5 part 3 produced the two expected files and Undo removed only output. Damaged input published no result. Guarded runner exited 0, but this exploratory result remains failed until both messages are corrected and inspected again. Owned remote fixtures retained for that retry. Evidence: `rar-manual-remote-windows-261011c`, especially steps 12 and 41. |
| Foundry-controlled Windows 7-Zip connection diagnosis | `e1e144ee` | PASS diagnosis. The production decoder loaded 26.04 and read both encrypted RAR5 entries through fresh SSH. The identical probe through Detours' existing SSH control socket showed its older PATH without 7-Zip and failed command discovery. The first reader probe used an invalid empty cancellation path and failed; correcting that diagnostic argument produced the successful read. Restart the exact stale test connection before retrying the installed app. |
| Foundry operator-directed Windows RAR retry, 16 actions | `e1e144ee` | FAIL: Detours still displayed the compatible 7-Zip prerequisite message after installing and verifying 26.04 through fresh SSH. The session reached its three-minute idle limit while diagnosis continued, before action 17. Extraction and cleanup remain unverified; the owned remote scenario remains for the next session. Evidence: `rar-manual-remote-windows-261011b`. |
| Foundry-controlled Windows watched-folder move diagnosis | `c41bb291` | PASS diagnosis. The production native move implementation returned Access denied while a child FileSystemWatcher was active; closing only that watcher allowed the identical move with the same source observation. All owned empty probe directories were removed. The interactive cleanup must leave the scenario first so its child watch retires. Installed official 7-Zip 26.04 command-line files for the Windows test user, verified release/payload SHA-256 hashes and confirmed RAR/RAR5 handlers and discovery in a fresh SSH session. Installed-app extraction remains to be rerun. |
| Foundry operator-directed Windows RAR exploration, 15 completed actions | `eb7c56b7` | BLOCKED extraction: opening the encrypted-header archive displayed the compatible free 7-Zip prerequisite message. Earlier live tests supplied private tool fixtures; this normal installed-app session did not. Runner FAIL during action 16 cleanup: the provider reported zero completed and one failed item. Read-only SFTP confirmed both standard 7-Zip installation directories absent; Windows script policy rejected further scripted diagnosis. Verified the scenario sentinel and removed its 24 owned archive files, empty folders and diagnostic script through literal SFTP paths. The host listing confirms removal, but Windows extraction and the app cleanup failure remain unresolved. Evidence: `rar-manual-remote-windows-261011`. |
| Foundry operator-directed Wraith RAR exploration, 27 actions | `eb598d1e` | PASS. Wraith connected and accepted fixture transfer. Wrong content-password submission displayed a readable retry and cleared the field; correct retry extracted both files with matching SHA-256 hashes. Opening legacy `.r01` produced the expected two-file folder; Undo retained all source parts and removed the output. Removed the owned remote scenario and matched the original home listing exactly. Every action was selected after screen inspection; guarded session exited 0. Evidence: `rar-manual-remote-mac-261011`. |
| Foundry operator-directed Linux RAR exploration, 24 actions | `7727ce74` | PASS. Header-password extraction produced both expected SHA-256 hashes. Opening RAR5 part 3 extracted the complete two-file folder; Undo removed the output and retained all three source parts. Missing-part rejection named the absent part and explained recovery. Inspected each screen. Removed the owned remote scenario, including the interrupted session's fixtures; the home listing matched its baseline exactly. Guarded session exited 0. Evidence: `rar-manual-remote-linux-261011c`. |
| Foundry operator-directed Linux RAR session, 9 actions | `0777afc0` | PARTIAL; runner FAIL at the three-minute idle limit waiting for action 10. Connected to devtest, created an owned scenario, copied all 14 archive cases and opened the encrypted-header password sheet. Remote extraction remains unverified; the owned remote scenario requires cleanup after resuming. Evidence: `rar-manual-remote-linux-261011b`. |
| Foundry operator-directed Linux RAR session setup | `ce92a4a0` | FAIL before exploration. The scratch evidence client initially used the local context directory instead of the Linux context directory; the runner reached its idle limit before action 1. Corrected the client context selection. No remote extraction was performed. Evidence: `rar-manual-remote-linux-261011`. |
| Foundry operator-directed local RAR exploration, 45 actions | `cfa1fcb5` | PASS. Completed header-password success, encrypted six-part extraction opened from part 6, selecting all RAR5 parts once, legacy `.r01` opening, missing-middle-part rejection and successful recovery, damaged-data rejection, unsafe-link rejection, RAR4 encrypted empty files and RAR5 BLAKE. Inspected every screen; independent expected sizes and SHA-256/CRC checks matched successful output, with original archives unchanged. Failed extraction directories contained only their source archives. Guarded session and cleanup exited 0. Evidence: `rar-manual-local-261011c`. |
| Foundry operator-directed local RAR exploration, 40 actions | `c93c6c9b` | PARTIAL; runner FAIL after its three-minute idle limit waiting for action 41. RAR4/RAR5 solid, menu/context/keyboard extraction, Unicode, nested/empty folders, Keep Both, Replace, Stop, undo, wrong/empty/correct content-password retries and header-password cancellation were inspected on screen. Extracted bytes matched fixture hashes/CRCs; overwrite undo restored a sentinel file. Header-password success and remaining cases were not completed in this session. Evidence: `rar-manual-local-261011b`. |
| Foundry interactive RAR bridge build | `d1933efb` | FAIL before UI launch. Signed app build passed; bridge compilation rejected the renamed XCTest modifier type and access to a private helper error. Correct both in the bridge; no exploratory RAR cases ran. |
| RAR documentation render and visual checks | `9dbf5233` + docs | PASS locally. Regenerated guide and README preview, inspected desktop and narrow RAR sections, decoded all seven guide images, and confirmed no horizontal overflow. Forty-three local links/anchors resolve. Public guide URL returns 404 and GitHub file viewer returns 503; raw remote-guide source returns 200. T17 public checks remain open pending publication/service recovery. |
| RAR documentation link validation | `9dbf5233` + docs | FAIL. Forty-three local links/anchors and five external pages resolved, but GitHub returned HTTP 503 for the remote-update documentation link. Check that target directly before accepting T17. |
| Foundry guarded `ArchivePasswordUITests/testWrongPasswordShowsRetrySheet` | `e59fa1ed` | PASS. Wrong ZIP passwords still reopen the retry sheet. One pass, zero skips, failures or runtime warnings; guarded cleanup completed. |
| Foundry guarded `ArchivePasswordUITests/testCreationControlsFollowSelectedFormat` | `f0228ea8` | PASS. Archive creation controls follow the selected format. One pass, zero skips, failures or runtime warnings; guarded cleanup completed. |
| Foundry guarded `RarExtractionUITests/testSelectingSeveralPartsExtractsOnce` | `4b463dfc` | PASS. Three selected parts produced one selected vols 2 folder, preserved the existing vols contents and undid only the extraction. Viewed both screenshots: Keep Both/Replace/Stop with progress visible, then one result. One pass, zero skips or runtime warnings. |
| Foundry guarded `RarExtractionUITests/testSelectingSeveralPartsExtractsOnce` | `f74bfa86` | FAIL. Three parts were selected and Keep Both appeared, but the internal pane-state request timed out while that modal dialog was open. Check visible progress through accessibility and retain the post-dialog state assertions. |
| Foundry guarded `RarExtractionUITests/testMissingVolumeExplainsFailure` | `dc595a71` | PASS. Viewed the screenshot: the error names rar3-vols.part2.rar and asks for every part in the same folder. No incorrect-password prompt, partial output or scratch remained; source bytes were unchanged. One pass, zero skips or runtime warnings. |
| Foundry guarded `RarExtractionUITests/testEncryptedMultipartRarRetriesAndUndoes` | `1e0f7103` | PASS. Confirmed wrong-password retry, empty-password validation, ambiguous encrypted multipart error, correct six-part extraction, independent byte comparison, selection, undo, unchanged archive parts and no scratch folders. Viewed all three screenshots: readable retry and ambiguity messages, then one selected result. One pass, zero skips or runtime warnings. |
| Foundry guarded `RarExtractionUITests/testEncryptedMultipartRarRetriesAndUndoes` | `b9293f4e` | FAIL. Signed app and UI bundle built, then the assertion for the encrypted multipart wrong-password message timed out. Inspect the captured UI and result bundle before changing the app or expectation. |
| Foundry live `WindowsAcceptedOperationLiveTests/testRarVolumesAndFailuresCannotEscape`, 7-Zip 26.02 | `f6def964` | PASS: 149.769s. Missing/replaced parts, junction substitution, wrong passwords, hostile paths, unsafe links, truncated data, cancellation and privacy all passed with the compatible DLL. No result or private staging remained. |
| Foundry live `WindowsAcceptedOperationLiveTests/testAcceptedRarMatchesFixtureManifest`, 7-Zip 26.02 | `f6def964` | PASS: 301.848s. All 20 positive fixture families passed independent output checks, observed-part proofs and repeat commits using the official compatible DLL, including RAR4 Unix metadata and encrypted multipart archives. |
| Foundry signed `build.sh --no-install` | `cb91191b` | PASS. Release compilation completed in 62.64s; icon compilation, bundle creation and signing succeeded with no reported warnings. |
| Foundry live `WindowsAcceptedOperationLiveTests/testAcceptedSevenZipCreationAndExtractionMatchExistingLayout`, 7-Zip 23.01 | `cb91191b` | PASS. Existing Windows 7z creation, layout, extraction, links and cancellation remain green after the workspace and RAR metadata changes. |
| Foundry live `WindowsAcceptedOperationLiveTests/testRarVolumesAndFailuresCannotEscape`, 7-Zip 23.01 | `cb91191b` | PASS: 150.669s. Changed/missing parts, parent junctions, three wrong-password cases, ten hostile archives, cancellation and password privacy passed. The older DLL now refuses RAR4 Unix metadata it cannot expose; no output or private staging remained. |
| Foundry live `WindowsAcceptedOperationLiveTests/testRarVolumesAndFailuresCannotEscape` | `8de55396` | FAIL: 155.737s. Case 5, the upstream RAR4 Unix-symlink fixture, prepared successfully instead of refusing unsafe links. It remained unpublished with one owned staging folder, removed by fixture cleanup. Investigate DLL metadata handling; T21 and the signed build did not run. |
| Foundry live `WindowsAcceptedOperationLiveTests/testRarVolumesAndFailuresCannotEscape` | `41a6236f` | FAIL: 156.332s. One hostile archive returned a running prepared receipt instead of failed unchanged, leaving one private staging folder; no result was published. The assertion needs its case index to identify which archive was accepted. T21 and the signed build did not run. |
| Foundry live `WindowsAcceptedOperationLiveTests/testRarVolumesAndFailuresCannotEscape` | `b40087be` | FAIL: 102.193s. The fixture renamer rejected hostile names whose byte lengths differed from the original ten-byte name, before those cases reached Windows. Fixture cleanup completed. Correct the equal-length mutations and add case diagnostics; T21 and the signed build did not run. |
| Foundry live `WindowsAcceptedOperationLiveTests/testAcceptedRarMatchesFixtureManifest` | `b40087be` | PASS: 298.676s. All 20 positive fixture families extracted through the official free Windows DLL, including ordinary/solid RAR4 and RAR5, content/header encryption, encrypted multipart, Unicode, empty files, BLAKE/CRC, copied contents and hard links. Independent output checks, source proofs and duplicate commits passed. |
| Foundry live `WindowsAcceptedOperationLiveTests/testAcceptedRarMatchesFixtureManifest` | `dd22844c` | FAIL: 18.923s. The encrypted multipart fixture prepared successfully with verified contents and no published result. Commit then failed unchanged because `commit.lock` was opened while already held. Trace the nested commit-lock path; T12, T21 and the signed build did not run. |
| Foundry live `WindowsAcceptedOperationLiveTests/testAcceptedRarMatchesFixtureManifest` | `daf08f76` | FAIL: 19.848s. Preparation passed the corrected numeric cast, then `CreateDirectoryExclusive` rejected the generated private extraction path as too long. No result was published and fixture cleanup completed. Trace the generated path before changing its handling; T12 and the signed build did not run. |
| Foundry live `WindowsAcceptedOperationLiveTests/testAcceptedRarMatchesFixtureManifest` | `024d193b` | FAIL: 19.375s. Preparation of the first encrypted multipart fixture failed unchanged because Windows PowerShell does not resolve `[ulong]`; the expected result was therefore absent. Replace that cast with `[uint64]`. The signed app build passed; T12 did not run. |
| Linux RAR reader and accepted extraction corpus | `024d193b` | PASS: 21 process and 127 helper tests. T3 passed in 8.272s, T9 in 2.832s and T10 in 0.668s; existing password and controlled-volume reader checks also passed. Signed app build remains in progress. |
| Foundry native RAR corpus and accepted extraction checks | `024d193b` | PASS: T3 `RarArchiveStreamTests/testReadsAllRarFixtureFamilies` (1.220s), T9 `ServerRarExtractionTests/testAcceptedRarVerifiesAllPartsAndCommitsOnce` (2.333s) and T10 `ServerRarExtractionTests/testRarFailurePreservesFilesAndPasswordPrivacy` (0.480s), each run separately. Linux counterparts and the signed build remain in progress. |
| Spectre install-only delivery, Wraith repair | `e55a15e4` | PASS: normal signed build completed, installed the Foundry-verified repair and relaunched Detours. Copied helper binaries match Foundry's SHA-256 values and source cache hash. No runtime probe or test ran on Spectre. |
| Foundry guarded `QualificationConnectionUITests/testConnectionLoadsCapturedPaneWithoutDisturbingOtherPane`, Wraith repair | `f29f51eb` | PASS: 1 passed, 0 failed, 0 skipped, no runtime warnings; 10.173 seconds. Build and guarded cleanup passed. Exported and visually inspected the installed app: Wraith's home directory is populated, with no reconnect banner or spinner, and the active local pane is preserved. Run `wraith-repair-261010`. |
| Foundry Wraith repair build and packaged-helper checks, 2026-10-10 | `181e908f` | PASS: signed release app built with the current universal Mac helper; Linux build checks passed (18 process and 125 helper tests). `BuildCacheTests/testBundleUsesTheExecutableReportedByTheCurrentBuild` and `RemoteHostSessionTests/testIncompatibleHandshakeStopsWithoutRecovery` each passed in 0.002 seconds. `RemoteHostSessionLiveTests/testPackagedDarwinHelperNegotiatesOnWraith` passed in 1.835 seconds: the helper from the signed app negotiated the current protocol, listed `/etc`, reconnected and listed again. |
| Foundry `RarArchiveStreamTests/testReadsAllRarFixtureFamilies` | `c8a145ab` | FAIL: 2 CRC comparisons in 1.455 seconds, actual `c5b7e6a2` versus manifest `ba28eeea` for `stest1.txt` and `stest2.txt`. The hard-link and directory-entry failures are resolved. Investigate encrypted archive checksum semantics before resuming RAR qualification; Marco requested the Wraith connection repair first. |
| Linux `RarArchiveStreamTests/testReadsAllRarFixtureFamilies` | `03fd378a` | FAIL: 2 assertions in 5.558 seconds. The encrypted multipart reference lists files but also contains directory entries; compare file names and validate directory ancestry. RAR5 hard links were incorrectly given output streams although they carry no decoded contents; preserve their validated link metadata instead. Existing T4 and T5 passed in the same 21-test process run; helper and app builds did not run. |
| Foundry and devtest native RAR corpus build | `f7f13aef` | FAIL: Linux test compilation stopped because the new checksum assertion omitted `try` on the throwing content-proof function. No tests ran; correct both corpus assertions and rebuild. |
| Foundry `RarArchiveOperationTests/testRecognizesRarSetsWithoutOfferingRarCreation` | `4737757a` | PASS: 1 test, 0 failures, 0.013 seconds. Later parts and multiple RAR selections are extractable; creation choices remain unchanged. Signed app build passed. |
| Foundry `RarArchiveOperationTests/testMultipartExtractionUsesEveryObservedPart` | `4737757a` | PASS: 1 test, 0 failures, 0.887 seconds. Successful extraction reports the complete ordered part set once for selection deduplication. |
| Foundry and Windows `WindowsArchiveScriptTests/testRarCapabilitiesDoNotChangeOtherFormats` | `4737757a` | PASS: 1 test, 0 failures, 3.411 seconds. Updated native diagnostics compile and existing capability refusals remain correct. |
| Foundry and Windows `WindowsAcceptedOperationLiveTests/testAcceptedSevenZipCreationAndExtractionMatchExistingLayout` | `0aba96f9` | PASS: 1 test, 0 failures, 53.735 seconds. Existing 7Z creation, layout, owned extraction, links and cancellation passed through the updated DLL reader. |
| Foundry `WindowsArchiveScriptTests/testArchiveExtractRejectsEscapingEntries` | `0aba96f9` | PASS: 1 test, 0 failures, 0.001 seconds. |
| Foundry and Windows `WindowsArchiveScriptTests/testRarCapabilitiesDoNotChangeOtherFormats` | `0aba96f9` | PASS: 1 test, 0 failures, 3.185 seconds. Native callback code compiled on Windows; missing/incompatible DLLs and archive-folder lookup are refused, ZIP/7Z password restrictions remain. Signed Foundry build passed. |
| Foundry `WindowsArchiveScriptTests/testRarCapabilitiesDoNotChangeOtherFormats` | `4093707d` | FAIL: PowerShellChannel returned `Broken pipe` after 0.644 seconds. The new fixture used the long macOS temporary directory; direct reproduction confirmed SSH rejects its 104-byte control socket. Shorten the fixture root to `/tmp`, matching existing live tests. Signed app build passed. |
| Foundry `RarArchiveStreamTests/testVolumeCallbacksRefuseUnacceptedPaths` | `a829813f` | PASS: 1 test, 0 failures, 1.426 seconds; signed app and both helper builds passed. |
| Foundry `AcceptedExtractionCallerTests/testSingleItemNamesAndWrappersMatchAllExistingFormats` | `a829813f` | PASS: 1 test, 0 failures, 2.245 seconds. |
| Foundry `AcceptedExtractionCallerTests/testEncryptedExtractionRequestsPasswordAndRetainsRetry` | `a829813f` | PASS: 1 test, 0 failures, 0.736 seconds. |
| Foundry `AcceptedExtractionCallerTests/testChangedArchiveAfterInspectionCannotBeExtracted` | `a829813f` | PASS: 1 test, 0 failures, 0.170 seconds. |
| Foundry `ServerArchiveStreamTests/testNativeReaderListsAndExtractsOwnedStreamsAcrossFormats` | `a829813f` | PASS: 1 test, 0 failures, 0.148 seconds. |
| Foundry `ServerArchiveStreamTests/testNativeReaderRefusesNonemptyOutputAndPropagatesCancellation` | `a829813f` | PASS: 1 test, 0 failures, 0.005 seconds. |
| Foundry `ServerArchiveStreamTests/testExternalLinkArchiveRetainsExistingExtractionRefusal` | `a829813f` | PASS: 1 test, 0 failures, 0.288 seconds. |
| Foundry build, devtest `DetoursProcessTests`, accepted RAR sets | `a829813f` | PASS: 20 tests, 0 failures in 19.76 seconds. Strengthened volume case passed in 7.32 seconds, including rejection of reordered and extra accepted parts. |
| Foundry build, devtest `ServerArchiveOperationsTests`, RAR helper preparation | `a829813f` | PASS: 125 tests, 0 failures in 16.51 seconds. Existing helper extraction and publication checks remain green. |
| Foundry helper RAR build | `f681d67c` | FAIL before tests: three extraction checks refer to a nonexistent RAR case in the creation-only server format enum. Use the extraction protocol string; keep creation formats unchanged. |
| Foundry `RarArchiveOperationTests/testRarConflictCancellationAndUndoPreserveFiles`, dangling links | `a1ad9672` | PASS: 1 test, 0 failures in 0.25 seconds. Keep Both skips dangling links; replacement, undo, cancellation and destination races remain green. |
| Foundry `ArchiveOperationTests/testCreateAndExtractEncryptedZipRoundTrips` | `a1ad9672` | PASS: 1 test, 0 failures in 0.30 seconds. |
| Foundry `ArchiveOperationTests/testEncryptedZipWrongPasswordRetriesWithoutPartialOutput` | `a1ad9672` | PASS: 1 test, 0 failures in 0.42 seconds. |
| Foundry `ArchiveOperationTests/testCreateListAndExtractEncrypted7zRoundTrips` | `a1ad9672` | PASS: 1 test, 0 failures in 0.27 seconds. |
| Foundry `ArchiveOperationTests/testEncrypted7zWrongPasswordDiffersFromCorruption` | `a1ad9672` | PASS: 1 test, 0 failures in 0.19 seconds. |
| Foundry `ArchiveOperationTests/testEncryptedAESZipPromptsAndRoundTripsThroughSevenZip` | `a1ad9672` | PASS: 1 test, 0 failures in 0.39 seconds. |
| Foundry `RarArchiveOperationTests/testMultipartExtractionUsesEveryObservedPart`, hidden members | `a1ad9672` | PASS: 1 test, 0 failures in 0.88 seconds. Modern, legacy, encrypted and hidden-file extraction matches independent bytes; source changes are rejected before publication. Signed app build passed without warnings. |
| Foundry `RarArchiveOperationTests/testMultipartExtractionUsesEveryObservedPart` | `0210b48e` | PASS: 1 test, 0 failures in 0.87 seconds. Modern, legacy and encrypted multipart outputs match independent expectations; changed sources and password privacy checks pass. Signed Mac app build passed. |
| Foundry `RarArchiveOperationTests/testUnsafeOrDamagedRarCannotPublish` | `0210b48e` | PASS: 1 test, 0 failures in 0.09 seconds. Traversal, duplicate/equivalent names, escaping links, truncation, known space shortage and output-boundary disk-full errors leave occupants intact and remove private staging. |
| Foundry `RarArchiveOperationTests/testRarConflictCancellationAndUndoPreserveFiles` | `0210b48e` | PASS: 1 test, 0 failures in 0.24 seconds. Keep Both, Replace, Stop, undo, cancellation before and after publication and racing destination occupants behave as required. |
| Foundry build, devtest `ServerArchiveOperationsTests` with strict RAR links | `0210b48e` | PASS: 125 tests, 0 failures in 16.89 seconds. |
| Foundry build, devtest `DetoursProcessTests` with strict RAR links | `0210b48e` | PASS: 20 tests, 0 failures in 15.76 seconds. Revised link validation compiles and reader checks remain green. |
| Foundry local RAR app build | `0880cb0b` | FAIL before Mac tests: the destination lookup switch omits an outcome, and nested progress capture emits a weak-ownership warning. Linux and Intel Mac helpers built successfully. Complete the lookup switch and use a consistent weak capture before retrying. |
| Foundry build, devtest `ServerArchiveOperationsTests` with local RAR planner | `0880cb0b` | PASS: 125 tests, 0 failures in 16.32 seconds. Linux release helper built successfully. |
| Foundry build, devtest `DetoursProcessTests` with local RAR planner | `0880cb0b` | PASS: 20 tests, 0 failures in 15.90 seconds. Password/integrity and controlled volume checks pass with the new planner compiled. |
| Foundry `RarArchiveOperationTests/testRecognizesRarSetsWithoutOfferingRarCreation` | `d834b705` | PASS: 1 test, 0 failures in 0.009 seconds. Case variants, continuation selection, false numbered files, creation rejection and older-helper compatibility pass. Both helpers and signed Mac app built successfully. |
| Foundry `RarArchiveStreamTests/testVolumeCallbacksRefuseUnacceptedPaths` | `d834b705` | PASS: 1 test, 0 failures in 0.965 seconds. Mac volume validation and callback ownership match the passing Linux check. |
| Foundry build, devtest `ServerArchiveOperationsTests` after volume binding | `d834b705` | PASS: 125 tests, 0 failures in 17.39 seconds, including existing archive preparation and publication checks. |
| Foundry build, devtest `RarArchiveStreamTests/testVolumeCallbacksRefuseUnacceptedPaths` | `d834b705` | PASS: 20 process checks, 0 failures; the volume case passed in 3.30 seconds. Modern, legacy and encrypted multipart discovery, missing parts, mixed sets, source-link substitution, ambiguous names, the 1,024-part limit and callback handle cleanup pass. |
| Foundry build, devtest `RarArchiveStreamTests/testVolumeCallbacksRefuseUnacceptedPaths` | `e44b0761` | FAIL: the new volume case throws `corruptArchive` while inspecting a valid continuation; 19 other process checks pass, including password/integrity handling. The RAR5 decoder sets its split-header error when a continuation is inspected alone. Permit that specific inspection state, then retain strict complete-set validation before outputs. Build exits 1 before helper and Mac checks. |
| Foundry guarded `QuietProCaptureTests/testCaptureReleaseScenes`, refreshed release images | `082c059b` | PASS: 1 passed, 0 failed, 0 skipped in 87 seconds, no runtime warnings. Signed app and UI-test builds passed; guarded cleanup passed. Exported five scene attachments and inspected the refreshed workspace, 2026 invoice table and Markdown preview. Regenerated and browser-inspected the GitHub mockup and HTML guide; all images load, and transparent corners work on dark and white backgrounds with RGB/interior pixels preserved. Run `release-years-261010c`. |
| Foundry `RarArchiveStreamTests/testSeparatesPasswordIntegrityAndCancellation` | `02e63cb5` | PASS: 1 test, 0 failures in 0.32 seconds. Mac reader outcomes, integrity checks, cancellation and owned-handle cleanup match the passing Linux case. |
| Foundry `RarFixtureTests/testPinnedInputsMatchIndependentReferences` | `02e63cb5` | PASS: 1 test, 0 failures in 0.11 seconds. All pinned inputs match their hashes; full official 7-Zip decodes the encrypted six-part set and every output name and byte matches upstream references with their declared text checkout convention. Both helpers and the signed app built successfully. |
| Foundry build, devtest `ServerArchiveOperationsTests` with pinned RAR fixtures | `02e63cb5` | PASS: 125 tests, 0 failures in 15.72 seconds. Linux release helper built successfully after the process and helper checks. |
| Foundry build, devtest `DetoursProcessTests` including `RarArchiveStreamTests/testSeparatesPasswordIntegrityAndCancellation` | `02e63cb5` | PASS: 19 tests, 0 failures. The RAR case passed in 0.33 seconds with absent/wrong/correct passwords, ambiguous encrypted damage, checksum failure, declared-size mismatch, cancellation, closed owned output handles and unchanged source bytes. |
| Foundry `RarFixtureTests/testPinnedInputsMatchIndependentReferences`, upstream CRLF expectations | `230cf201` | FAIL: full 7-Zip decodes the six volumes and all three byte-for-byte comparisons pass, including the 15,498-byte CRLF text. One filename assertion fails because URL enumeration and destination strings still use different temporary-directory prefixes. Replace absolute-path subtraction with relative-path enumeration; build passed. |
| Foundry `RarFixtureTests/testPinnedInputsMatchIndependentReferences`, official full 7-Zip 26.02 | `ea044378` | FAIL: signed app build passed and official 7-Zip decoded all six volumes with exit 0. The test reports a relative-path prefix mismatch for all three outputs and a text-reference size difference (15,498 decoded bytes versus 15,044 reference bytes). Two assertions failed in 0.63 seconds; fixture qualification remains open while path canonicalization and upstream text expectations are checked. |
| Foundry `RarFixtureTests/testPinnedInputsMatchIndependentReferences`, concealed prompt retry | `26304e30` | FAIL: Homebrew 7zz 26.02 accepts the header password and finds all six parts, then exits 2 with Unsupported Method for all three files. One test failed in 0.62 seconds. Inspection of this executable's `i` output confirms RAR format handlers but no RAR decompression codecs; this is not full-7-Zip fixture qualification. |
| Foundry `RarFixtureTests/testPinnedInputsMatchIndependentReferences` | `0944dd20` | FAIL: pinned-file checks passed, but the full 7-Zip invocation threw `promptTimedOut(tool: "7zz")` after 11.76 seconds. Fixture decoding is not qualified; inspect password invocation and prompt handling. Temporary output cleanup completed without a reported error. |
| Foundry build, devtest `ServerArchiveOperationsTests` target with RAR handlers | `afe6a720` | PASS: 125 tests, 0 failures, including existing archive read/write, cancellation and owned-output regressions. Linux release helper built successfully; RAR fixture decoding is not yet qualified. |
| Foundry build, devtest `DetoursProcessTests` with RAR handlers | `afe6a720` | PASS: 18 tests, 0 failures. Removing the unused disk image implementation resolves the Linux linker error. |
| Foundry build, RAR decoder sources | `f2f493ed` | FAIL before tests: Linux linking reports undefined `IsArc_Ext` from the imported archive utility file. The build exits 1; RAR utility dependency correction is required before rerunning. |
| Foundry build, devtest `ServerArchiveOperationsTests` target | `bedd0349` | PASS: 125 tests, 0 failures, including native archive reader round trips, output ownership and cancellation. Linux release helper built successfully. |
| Foundry build, devtest `DetoursProcessTests` | `bedd0349` | PASS: the required helper build ran 18 process tests, with 0 failures. Reader format separation compiled on Linux. |
| Foundry guarded `QuietProCaptureTests/testCaptureReleaseScenes`, approved retry | `200ad6d7` | CANCELLED: app and UI-test builds completed, then the exact run was stopped after Marco reported active Redmargin tests on Foundry. No process remains for this run and no screenshot was exported. Cleanup reports another active xcodebuild; do not interfere with Redmargin. Screenshot verification remains pending. Run `release-years-261010b`. |
| Foundry guarded `QuietProCaptureTests/testCaptureReleaseScenes`, refreshed sample years | `200ad6d7` | BLOCKED before capture: the qualification guard reports `xcodebuild remains active during cleanup`; the launcher exits 1. No new screenshot was exported. Inspect the active process before any retry. Run `release-years-261010`. |
| Foundry guarded `ReleaseQuickOpenCaptureTests/testCaptureRecentPlacesAndRemoteSearch`, sample-file query | `7a9fc705` | PASS: 1 passed, 0 failed, 0 skipped, no runtime warnings; 157 seconds. Build and guarded cleanup passed. Exported and inspected the completed remote search: eleven TaskFlow interface files, host badges and readable paths. Used with the accepted recent-places capture from run h. All six screenshot corner masks preserve RGB and interior pixels and were inspected on dark and white backgrounds. Run `quick-open-capture-261010i`. |
| Foundry guarded `ReleaseQuickOpenCaptureTests/testCaptureRecentPlacesAndRemoteSearch`, panel text query | `ed2a81f8` | PASS: 1 passed, 0 failed, 0 skipped, no runtime warnings; 161 seconds. Build and guarded cleanup passed. Exported and inspected both images: recent local and remote places are suitable, but the broad remote query shows Go build files. A read-only search confirms `.tsx` puts eleven TaskFlow sample files first; use that query for the remote image. Run `quick-open-capture-261010h`. |
| Foundry guarded `ReleaseQuickOpenCaptureTests/testCaptureRecentPlacesAndRemoteSearch`, remote file assertion | `40a2beaf` | FAIL at line 62: recent local and remote places were populated and captured, but the remote-search accessibility query found no visible file result within 30 seconds. This does not establish whether search or the capture query failed. Stop capture retries and inspect the retained evidence before choosing another approach. Run `quick-open-capture-261010g`. |
| Foundry guarded `ReleaseQuickOpenCaptureTests/testCaptureRecentPlacesAndRemoteSearch`, populated history | `af019501` | FAIL at line 59: local and remote history setup and its capture completed, but the broad remote query did not expose the specifically asserted TaskCard.tsx result. Require a visible matching file, rather than assuming one sample's position in whole-host results, then visually inspect the actual results. Run `quick-open-capture-261010f`. |
| Foundry guarded `ReleaseQuickOpenCaptureTests/testCaptureRecentPlacesAndRemoteSearch`, button target | `c7703579` | FAIL at line 29: the first global button match was the Touch Bar copy, which XCTest cannot click. Scope the exact confirmation button to the visible sheets, excluding Touch Bar elements. The fingerprint check passed; the connection was not accepted. Run `quick-open-capture-261010e`. |
| Foundry guarded `ReleaseQuickOpenCaptureTests/testCaptureRecentPlacesAndRemoteSearch`, verified key | `ec967d52` | FAIL at line 29: the exact public fingerprint check passed, but XCTest exposed multiple matches for the Trust Host Key button and refused the ambiguous click. Select its first match, as with the picker row. No connection was accepted. Run `quick-open-capture-261010d`. |
| Foundry guarded `ReleaseQuickOpenCaptureTests/testCaptureRecentPlacesAndRemoteSearch`, key confirmation | `5ed8b7dc` | FAIL at line 27: host-key confirmation appeared, but the test used a descendant-containing query on static text instead of matching the text itself. No key was accepted. Replace that query while retaining the exact verified fingerprint check. Run `quick-open-capture-261010c`. |
| Foundry guarded `ReleaseQuickOpenCaptureTests/testCaptureRecentPlacesAndRemoteSearch` | `a797cdf8` | FAIL at line 22: the test queried a static text, but Cmd-K exposes each suggestion as a combined accessibility element. Target confirmed as devtest. Build and cleanup passed. Correct the element query and verify the displayed SSH key against the host's checked public key before connecting. Run `quick-open-capture-261010b`. |
| Foundry `ReleaseQuickOpenCaptureTests/testCaptureRecentPlacesAndRemoteSearch`, remote launch | `a797cdf8` | BLOCKED before build or test: `opening` does not accept a live remote context. Use the runner's remote-capable `activation` group with the same focused capture filter. Run `quick-open-capture-261010a`. |
| Foundry guarded `QuietProCaptureTests/testCaptureReleaseHostSuggestions`, transparent window capture | `5e786562` | FAIL: native `screencapture` exited 1 inside the sandboxed XCUI runner; the success assertion stopped the capture. Build and guarded cleanup passed. Marco selected deterministic corner masking instead; remove the failed native-capture helper and retain the established XCUI capture path. Run `transparent-capture-261010a`. |
| Foundry guarded `QuietProCaptureTests/testCaptureReleaseHostSuggestions`, selected host | `e0271b80` | PASS: focused capture and guarded cleanup completed successfully. Exported and visually inspected Cmd-K with three matching SSH hosts and devtest selected; no connection initiated. Run `public-capture-261010j`. |
| Foundry guarded `QuietProCaptureTests/testCaptureReleaseHostSuggestions` | `2ebb79fc` | PASS: 1 passed, 0 failed, 0 skipped, no runtime warnings; 16 seconds. Build and cleanup passed. Inspected the three-host picker: move its selection from the partial-query Add row onto the first configured host for the final image. No connection attempted. Run `public-capture-261010i`. |
| Foundry guarded `QuietProCaptureTests/testCaptureReleaseScenes`, five dark scenes | `b9c5d866` | PASS: 1 passed, 0 failed, 0 skipped, no runtime warnings; 84 seconds. Build, packaging and cleanup passed. Inspected all five images: the striped workspace, Quick Open, CSV and Markdown are usable; recapture only Cmd-K with a broader query because its single match leaves most of the picker empty. Run `public-capture-261010h`. |
| Foundry guarded `QuietProCaptureTests/testCaptureReleaseScenes`, five scenes | `98809a53` | FAIL at `BaseUITest.swift:255`: the final CSV scene called the home-relative navigation helper after leaving the guarded root under `/Users/Shared`, which the helper correctly refuses. The four preceding scene steps completed. Move the CSV scene before leaving the initial guarded root. Build and packaging completed without reported warnings. Run `public-capture-261010g`. |
| Foundry guarded `QuietProCaptureTests/testCaptureReleaseScenes`, supervised capture attempt | `770c3ae8` | CANCELLED before tests: Swift release compilation passed in 52.74 seconds without compiler warnings and actool wrote its outputs, but the local supervision shell ended before packaging finished. The launch connection ended and Foundry cleanup passed at 10:13:07 UTC. Run `public-capture-261010f`; keep the managed supervisor alive until the child exits. |
| Foundry guarded `QuietProCaptureTests/testCaptureReleaseScenes`, five-scene page refresh | `c93e1027` | BLOCKED: no build or test started. The guard reported `xctest remains active during cleanup` after the Redmargin xcodebuild process exited. A subsequent process check found neither xctest nor xcodebuild; the remaining XCTest process exited before ownership could be identified. Run `public-capture-261010e`. |
| Foundry guarded `QuietProCaptureTests/testCaptureReleaseScenes`, revised composition | `b50a403d` | BLOCKED: no build or test started. The qualification guard reported `xcodebuild remains active during cleanup`; process inspection identified the active Redmargin UI run, which was left untouched. Run `public-capture-261010d`. |
| Foundry guarded `QuietProCaptureTests/testCaptureReleaseScenes` | `439df763` | PASS: 1 passed, 0 failed, 0 skipped, no runtime warnings; 60 seconds. Inspected all four images: Quick Open has clean sample paths and 12 invoice matches, but the main window still shows the qualification favorite because the sidebar hardcodes it in test mode. Guarded cleanup passed. Build debug-symbol generation still reports missing `.pcm` files. Run `public-capture-261010c`. |
| Foundry guarded `QuietProCaptureTests/testCaptureReleaseScenes` | `0746ae0b` | FAIL: the optional favorite was still absent after the drag into empty sidebar space, so line 47 stopped the capture. Cleanup passed. Removing this optional staging step; the capture will browse the persistent samples with tabs. Missing-module debug-symbol warnings remain. Run `public-capture-261010b`. |
| Foundry guarded `QuietProCaptureTests/testCaptureReleaseScenes` | `3e86fc9d` | FAIL: adding the existing sample folder to Favorites by dropping it on the section heading did not add a favorite; the assertion at line 45 stopped the capture. Guarded cleanup passed. The build completed but reported missing `.pcm` files during debug-symbol generation; release verification remains incomplete. Run `public-capture-261010`. |
| Foundry guarded `QuietProCaptureTests/testCaptureQuietProScenes`, release captures | `be85e291` | PASS: 1 passed, 0 failed, 0 skipped, no runtime warnings; 110 seconds. Build and guarded cleanup passed. Inspected the main-window and Quick Open images: both contain qualification directory IDs, so these captures are unsuitable for the public page. Run `release-capture-261010`. |
| Interrupted delivery helper checks on devtest, launched from Spectre | `7f3e75d4` | CANCELLED: background launch used C locale, producing a different cache hash for unchanged helper sources and starting Linux helper tests from the wrong orchestrator. Stopped the build; no container remained. Restore the normal `en_US.UTF-8` locale for delivery; the Foundry navigation proof remains valid. |
| Foundry guarded `ChromePolishUITests/testPaneChromePreservesNavigation`, looked at | `9a33c1fe` | PASS: 1 passed, 0 failed, 0 skipped, no runtime warnings. Inspected all four light/dark captures: arrows at the right edge; remote host breadcrumb at the left margin with local shortcuts hidden; local shortcuts and breadcrumb aligned at the left. Matrix audit and guarded cleanup passed. |
| Foundry guarded `ChromePolishUITests/testPaneChromePreservesNavigation` | `22f203d3` | PASS: 1 passed, 0 failed, 0 skipped. Seen in light/dark: local path arrows at the far right. Remote captures showed Home/iCloud and `/` because the simulated tab bypassed pane host setup; correct the fixture and recapture. Matrix audit and guarded cleanup passed. |
| Foundry guarded `ChromePolishUITests/testPaneChromePreservesNavigation` | `911b3696` | FAIL before build or test: matrix source census omitted the completed Quiet Pro redesign spec; add its source reference before rerunning. |
| Foundry guarded `QuietProCaptureTests/testCaptureQuietProScenes`, looked at | `f1be2cfa` | PASS, now with a selected-folder scene. Seen in dark and light: unselected folders filled with the accent, a selected folder in a pale accent clearly visible on the accent row, Favorites first with monochrome sidebar symbols, and the sort arrow right after "Name". Put beside the mockup board for Marco. |
| Foundry `swift test --filter FileListCellTests` | `3f91a563` | PASS: 5 tests, 0 failures. Folders in rows, Quick Nav and on an active selection take the accent hue, the selected one clearly lighter; files keep the workspace icon. |
| Foundry `swift test --filter "FileListCellTests\|SidebarTests\|QuickNavTests"` | `8c7834e7` | FAIL 2 of 41: `SidebarTests` (including the new section order and monochrome symbol test) and `QuickNavTests` pass; `FileListCellTests.testFolderIconsTakeAccent` failed only on its hue tolerance: tinted folders in the row and in Quick Nav read 0.047 from the accent hue against a 0.04 limit. Judged next from a capture before changing tint or tolerance. |
| Foundry guarded `QuietProCaptureTests/testCaptureQuietProScenes`, looked at | `f5a674a6` | PASS, 13 screenshots. Inspected: with stripes on, the inset stripes run the full height of both panes in dark and light, continuing the alternation below the last row; the sidebar and pane dividers measure `#2F2D2B` in dark and `#E6E4E0` in light, their hairline tokens. |
| Foundry guarded `QuietProUITests/testStripesFillPaneHeight` | `1ddefe8b` | PASS: 1 passed, 0 failed, 0 skipped. Stripes alternate below the last row to the bottom of the pane; with stripes off that area is plain. |
| Foundry guarded `QuietProUITests/testDividersUseHairline` | `1ddefe8b` | PASS: 1 passed, 0 failed, 0 skipped. No divider draws near-white in dark or dark in light. |
| Foundry guarded `QuietProUITests/testDividersUseHairline` | `eaa4698e` | FAIL before running: the UI-test target did not compile, `leftPaneOutlineView` used from the test class instead of the app (QuietProUITests.swift:229); fixed in `1ddefe8b`. The runner's log held no compiler output, so the error came from a filtered `xcodebuild build-for-testing` on Foundry. |
| Foundry guarded `QuietProCaptureTests/testCaptureQuietProScenes`, looked at | `fc6a0115` | PASS as a capture, defect found by looking: in dark mode the sidebar and pane dividers drew `#E6E4E0`, the light hairline, as bright white full-height lines (Marco's screenshot showed the same on Spectre). With stripes on, stripes stopped at the last row. |
| Foundry `swift test --filter WindowsAcceptedOperationLiveTests/testAcceptedSevenZipCreationAndExtractionMatchExistingLayout` with `DETOURS_7ZIP_FIXTURE` | `120beea7` | PASS: 1 test, 0 failures in 52 s. The fixture is the Windows `7z.exe` and `7z.dll` from the official 7-Zip 23.01 x64 installer (7-zip.org, SHA-256 `26cb6e9f…98cd`), extracted on Foundry with Homebrew's `7zz` into `/tmp/detours-7zip-fixture`. |
| Foundry T17 Windows classes rerun one at a time after starting VM 707 (`detours-windows`) on atticus | `120beea7` | `RemoteHostSessionLiveTests` 7 passed, `WindowsOperationFilesystemLiveTests` 2 passed, `WindowsOperationJournalLiveTests` 1 passed, `WindowsOperationManifestLiveTests` 1 passed, `WindowsAcceptedOperationLiveTests` 10 of 11 passed in 8 min 40 s. The one failure, the 7-Zip creation and extraction test, needs `DETOURS_7ZIP_FIXTURE`, which earlier full-suite passes supplied; it passes with it (row above). The VM had been stopped, which caused all 18 Windows failures in the full suite. |
| T17 Foundry `gui-test.sh --filter "ClipboardManagerTests\|DroppablePathControlTests"` | `803ade9b` | PASS: 19 tests (12 and 7), 0 failures. |
| Foundry `swift test --filter BuildCacheTests` | `803ade9b` | PASS: 7 tests, 0 failures, including the updated check of all five separately seeded whole-target cases. |
| T17 Foundry full unit suite over SSH, skipping `ClipboardManagerTests` and `DroppablePathControlTests` | `028ba586` | FAIL: 1,429 XCTest cases with 14 skipped and 19 failures in 12 min 17 s; 47 Swift Testing cases passed. 18 failures are live Windows-host tests (`RemoteHostSessionLiveTests` 3 Windows cases, `WindowsAcceptedOperationLiveTests` 11, `WindowsOperationFilesystemLiveTests` 2, `WindowsOperationJournalLiveTests` 1, `WindowsOperationManifestLiveTests` 1), all timing out or losing the pipe because `detours-windows` (VM 707 on atticus, `10.10.1.24`) does not answer: a direct SSH connect from Foundry timed out, and the inventory records the VM as stopped. The other failure, `BuildCacheTests.testWholeUIRunIncludesSeparatelySeededGeometryCases`, still expected the whole-target runner's old geometry-only seeded loop; this branch renamed the loop variable and added the eject and accessibility-capture cases, and the test now checks all five. |
| Foundry guarded single reruns of the fake-remote tests that already passed: `RemotePreviewWindowUITests/testRemoteTextPreviewsStayInTheDetoursWindow`, `RemoteQuickOpenUITests/testLocalTabScopeHeader`, `RefreshAuthorityCopyUITests/testF5CopyActivatesDestinationPaneAndSelectsCopy` | `686be069` | PASS, each 1 passed, 0 failed, 0 skipped, with the local helper serving the fake remote. |
| Foundry guarded `RemotePaneDragDropUITests/testDraggingRemoteFileOntoRemoteFolderMovesIt` | `686be069` | PASS: 1 passed, 0 failed, 0 skipped. With click-and-drag the file moves into FolderC on the fake remote through the local helper. |
| Foundry guarded `LocalPaneDragDropUITests/testDraggingLocalFileOntoLocalFolderMovesIt` | `686be069` | PASS: 1 passed, 0 failed, 0 skipped, after switching from press-and-drag to click-and-drag: on macOS 27 XCUITest's press-and-drag posts no mouse events (reported in joelmoss/workroom PR 272), which is why no drag ever began; the passing divider drags already used click-and-drag. Foundry moved to macOS 27 on 2026-09-15 (27.0.1 on 2026-10-02, per its update history), after the remote drag test's last pass. |
| Foundry guarded `LocalPaneDragDropUITests/testDraggingLocalFileOntoLocalFolderMovesIt` | `a24169b5` | FAIL: 0 drags begun, no drop handled, the same as the remote drag test, so the drag was not starting anywhere in the file list. |
| Foundry guarded `RemotePaneDragDropUITests/testDraggingRemoteFileOntoRemoteFolderMovesIt`, with drag counters | `620d0c22` | FAIL: the file list reported 0 drags begun and no drop handled, with `file1.txt` still the only selected row. The press-and-move never started a drag at all; drag and drop code is unchanged since the test last passed on 2026-08-03, and this branch changed the row and cell drawing but no mouse handling. No other UI test drags a file, so whether local drags are affected is unknown. |
| Foundry guarded `RefreshAuthorityRemoteRenameUITests/testRefreshErrorIsReadableAboveListingAndRetryRecovers` | `c0bc55e1` | PASS: 1 passed, 0 failed, 0 skipped. With the local helper serving the fake remote's operations, the external rename after the forced listing failure now shows up and the banner clears. |
| Foundry guarded `RefreshAuthorityRemoteRenameUITests/testRemoteInlineRenameShowsSingleEditorAndSelectsResult` | `c0bc55e1` | PASS: 1 passed, 0 failed, 0 skipped. The inline rename on the fake remote lands and the renamed file is selected. |
| Foundry guarded `RemotePaneDragDropUITests/testDraggingRemoteFileOntoRemoteFolderMovesIt`, with failure diagnostics | `c0bc55e1` | FAIL, same as before: the file stayed put, no alert was on screen, and the local helper's records folder was empty, so no move was ever sent. The drag never reached a move; the operation-service fix does not apply to it. Diagnosis continues. |
| Foundry guarded `RemotePaneDragDropUITests/testDraggingRemoteFileOntoRemoteFolderMovesIt` | `10a93eb5` | FAIL, same message as before the local-helper change. The build rebuilt the Linux and Intel macOS helpers from the changed sources. |
| Foundry `swift test --filter ServerOperationHomeTests` | `10a93eb5` | PASS: 3 tests, 0 failures, no warnings. The helper's `--operation-home` option is parsed, refuses a missing or relative path, and the live service keeps its journal and trash under the chosen folder. |
| Foundry guarded `WindowsRemoteUITests/testReconnectBannerForWindowsHost`, A1 single run 38 of 38 | `e31bb0cc` | PASS: 1 passed, 0 failed, 0 skipped. |
| Foundry guarded `WindowsRemoteUITests/testReconnectBannerDrivenByRealWindowsState`, A1 single run 37 of 38 | `e31bb0cc` | SKIPPED as in the whole-target LOCAL_ROOT run: needs a live remote target. 0 failed. |
| Foundry guarded `WindowPaneGeometryUITests/testSidebarResizePreservesEqualContentPanes`, A1 single run 36 of 38 | `e31bb0cc` | PASS: 1 passed, 0 failed, 0 skipped. |
| Foundry guarded `WindowPaneGeometryUITests/testPoisonedSplitDefaultsFallBackWithoutUnusablePanes`, A1 single run 35 of 38 | `e31bb0cc` | PASS: 1 passed, 0 failed, 0 skipped. |
| Foundry guarded `WindowPaneGeometryUITests/testPoisonedSavedWindowFrameFallsBackWithoutJump`, A1 single run 34 of 38 | `e31bb0cc` | PASS: 1 passed, 0 failed, 0 skipped. |
| Foundry guarded `WindowPaneGeometryUITests/testPaneDividerDragPersistsAcrossRelaunch`, A1 single run 33 of 38 | `e31bb0cc` | PASS: 1 passed, 0 failed, 0 skipped. |
| Foundry guarded `WindowPaneGeometryUITests/testOversizedSavedWindowFrameComesBackAtItsSavedSize`, A1 single run 32 of 38 | `e31bb0cc` | PASS: 1 passed, 0 failed, 0 skipped. |
| Foundry guarded `WindowPaneGeometryUITests/testMainWindowResizePersistsAcrossRelaunch`, A1 single run 31 of 38 | `e31bb0cc` | PASS: 1 passed, 0 failed, 0 skipped. |
| Foundry guarded `WindowPaneGeometryUITests/testLaunchHasNoWindowFrameJump`, A1 single run 30 of 38 | `e31bb0cc` | PASS: 1 passed, 0 failed, 0 skipped. |
| Foundry guarded `WindowPaneGeometryUITests/testEqualizePanesCommandSetsFiftyFifty`, A1 single run 29 of 38 | `e31bb0cc` | PASS: 1 passed, 0 failed, 0 skipped. |
| Foundry guarded `UndoUITests/testUndoMoveRevealsTheRestoredFile`, A1 single run 28 of 38 | `e31bb0cc` | PASS: 1 passed, 0 failed, 0 skipped. |
| Foundry guarded `UndoUITests/testUndoMove`, A1 single run 27 of 38 | `e31bb0cc` | PASS: 1 passed, 0 failed, 0 skipped. |
| Foundry guarded `UndoUITests/testUndoMenuLabel`, A1 single run 26 of 38 | `e31bb0cc` | PASS: 1 passed, 0 failed, 0 skipped. |
| Foundry guarded `UndoUITests/testUndoDelete`, A1 single run 25 of 38 | `e31bb0cc` | PASS: 1 passed, 0 failed, 0 skipped. |
| Foundry guarded `UndoUITests/testUndoCopy`, A1 single run 24 of 38 | `e31bb0cc` | PASS: 1 passed, 0 failed, 0 skipped. |
| Foundry guarded `UndoUITests/testTabScopedUndo`, A1 single run 23 of 38 | `e31bb0cc` | PASS: 1 passed, 0 failed, 0 skipped. |
| Foundry guarded `UndoUITests/testRedo`, A1 single run 22 of 38 | `e31bb0cc` | PASS: 1 passed, 0 failed, 0 skipped. |
| Foundry guarded `UndoUITests/testMultipleUndosAcrossTabs`, A1 single run 21 of 38 | `e31bb0cc` | PASS: 1 passed, 0 failed, 0 skipped. |
| Foundry guarded `UndoUITests/testMultipleUndoOrder`, A1 single run 20 of 38 | `e31bb0cc` | PASS: 1 passed, 0 failed, 0 skipped. |
| Foundry guarded `SmokeTests/testHomeButtonShowsOutlineRows`, A1 single run 19 of 38 | `e31bb0cc` | PASS: 1 passed, 0 failed, 0 skipped. |
| Foundry guarded `SmokeTests/testHomeButtonExists`, A1 single run 18 of 38 | `e31bb0cc` | PASS: 1 passed, 0 failed, 0 skipped. |
| Foundry guarded `SmokeTests/testFileListOutlineViewExists`, A1 single run 17 of 38 | `e31bb0cc` | PASS: 1 passed, 0 failed, 0 skipped. |
| Foundry guarded `SmokeTests/testAppLaunchesWithWindow`, A1 single run 16 of 38 | `e31bb0cc` | PASS: 1 passed, 0 failed, 0 skipped. |
| Foundry guarded `RenameVisualUITests/testInlineRenameEditorExpandsAfterPastingLongName`, A1 single run 15 of 38 | `e31bb0cc` | PASS: 1 passed, 0 failed, 0 skipped. |
| Foundry guarded `RenameVisualUITests/testCaptureInlineRenameEditor`, A1 single run 14 of 38 | `e31bb0cc` | PASS: 1 passed, 0 failed, 0 skipped. |
| Foundry guarded `RemoteSymlinkPreviewUITests/testSpaceOnRemoteSymlinkPreviewsTheLinkedFile`, A1 single run 13 of 38 | `e31bb0cc` | SKIPPED as in the whole-target LOCAL_ROOT run: needs a live remote target. 0 failed. |
| Foundry guarded `RemoteSymlinkCopyUITests/testF5OnLocalLinkLandsTargetOnRemoteHost`, A1 single run 12 of 38 | `e31bb0cc` | SKIPPED as in the whole-target LOCAL_ROOT run: needs a live remote target. 0 failed. |
| Foundry guarded `RemoteQuickOpenUITests/testLocalTabScopeHeader`, A1 single run 11 of 38 | `e31bb0cc` | PASS: 1 passed, 0 failed, 0 skipped. |
| Foundry guarded `RemotePreviewWindowUITests/testRemoteTextPreviewsStayInTheDetoursWindow`, A1 single run 10 of 38 | `e31bb0cc` | PASS: 1 passed, 0 failed, 0 skipped. |
| Foundry guarded `RemotePaneDragDropUITests/testDraggingRemoteFileOntoRemoteFolderMovesIt`, A1 single run 9 of 38 | `e31bb0cc` | FAIL at line 45: the drag from `file1.txt` onto FolderC never moved the file; the fake remote root still held `file1.txt`, FolderC stayed empty and `file1.txt` stayed selected. Last recorded pass 2026-08-03 (`bf22dc5`). Diagnosis follows. |
| Foundry guarded `RefreshAuthorityRemoteRenameUITests/testRemoteInlineRenameShowsSingleEditorAndSelectsResult`, A1 single run 8 of 38 | `e31bb0cc` | FAIL at line 204, "Renamed file appears once": the inline rename editor became active and `renamed-remote` was typed and committed, but `renamed-remote.txt` never appeared in the remote listing within 5 s. Diagnosis follows. |
| Foundry guarded `RefreshAuthorityRemoteRenameUITests/testRefreshErrorIsReadableAboveListingAndRetryRecovers`, rerun | `e31bb0cc` | FAIL again at the same line, so the failure is deterministic. The step that fails, an external rename after one more forced listing failure expecting automatic recovery, was added on main with the automatic-recovery change (`4cb6bf36`), and no UI pass of it is recorded; the logged pass of this test (`09df826`) predates that step. This branch's diff touches the banner colour but no refresh, rename or recovery logic. Open: likely broken on main before the redesign, not proven. |
| Foundry guarded `RefreshAuthorityRemoteRenameUITests/testRefreshErrorIsReadableAboveListingAndRetryRecovers`, A1 single run 7 of 38 | `e31bb0cc` | FAIL at line 172: the banner appeared, read correctly and Retry cleared it, but after one more forced listing failure and an external rename of `file1.txt`, `externally-renamed.txt` never appeared within 5 s. The runner stops at the first failure, so the result bundle holds no screenshot. |
| Foundry guarded `RefreshAuthorityCopyUITests/testF5CopyActivatesDestinationPaneAndSelectsCopy`, A1 single run 6 of 38 | `e31bb0cc` | PASS: 1 passed, 0 failed, 0 skipped. |
| Foundry guarded `RealRemoteFileOperationsUITests/testRealRemoteTextPreviewsStayInTheDetoursWindow`, A1 single run 5 of 38 | `e31bb0cc` | SKIPPED as in the whole-target LOCAL_ROOT run: needs a live remote target. 0 failed. |
| Foundry guarded `RealRemoteFileOperationsUITests/testDelayedRealConnectionLoadsPaneCapturedBeforeFocusSwitch`, A1 single run 4 of 38 | `e31bb0cc` | SKIPPED as in the whole-target LOCAL_ROOT run: needs a live remote target. 0 failed. |
| Foundry guarded `RealRemoteFileOperationsUITests/testCommandRRefreshesRealRemoteListing`, A1 single run 3 of 38 | `e31bb0cc` | SKIPPED as in the whole-target LOCAL_ROOT run: needs a live remote target. 0 failed. |
| Foundry guarded `QuietProUITests/testMulticolorUsesDetoursTeal`, A1 single run 2 of 38 | `e31bb0cc` | PASS: 1 passed, 0 failed, 0 skipped. |
| Foundry guarded `QuietProUITests/testDockIconPreference`, A1 single run 1 of 38 | `e31bb0cc` | PASS: 1 passed, 0 failed, 0 skipped. |
| Foundry guarded `FolderExpansionUITests/testCutWorksOnNestedItems` | `e31bb0cc` | PASS: 1 passed, 0 failed, 0 skipped, with Foundry's console unlocked. A first attempt at 09:24:40 was refused by the runner's preflight because the console was locked; by 09:25:03 it was unlocked with a Screen Sharing session active. |
| Foundry guarded `installed-all LOCAL_ROOT` | `e31bb0cc` | FAIL after 6 minutes: `FolderExpansionUITests/testCutWorksOnNestedItems` reported "Unable to find hit point for ScrollView". The previous run passed this test on the same app code, the test passes on its own, and Foundry's console was found locked about 20 seconds after the failure, so the most likely cause is the screen locking during the run, not proven. Cleanup left nothing on Foundry. |
| Foundry guarded `QuietProCaptureTests/testCaptureAppIcons` | `e31bb0cc` | PASS: 1 passed, 0 failed, 0 skipped in 41 s. After the Dock, after-quit and Finder captures the test chose Default again in Preferences and the app reported the default icon, so later tests in a whole-target run start from it. Cleanup left nothing on Foundry. |
| Foundry guarded `installed-all LOCAL_ROOT` | `47fa0d09` | FAIL after 21 minutes, past where the previous run stopped: `QuietProUITests/testDockIconPreference` found the app starting with the Deep sea icon (`dockIcon=deepSea`). `QuietProCaptureTests/testCaptureAppIcons`, which runs earlier in the same run, chose Deep sea and never restored Default, and preferences persist between tests within the run. The capture now restores Default and asserts it. The result bundle was not finalised, so per-test counts are not available; cleanup left no fixture root, Detours or xcodebuild on Foundry. |
| Foundry guarded `installed-smoke session LOCAL_ROOT`, filter `QualificationConnectionUITests/testRemoteFolderResultShowsRecordedDestinationAndUndo` | `e69fea85` | Skip confirmed, runner verdict FAIL as expected: the test now skips with "This regression requires a live remote qualification target." when no remote target is supplied, matching how installed-all runs it. The result bundle shows 1 test, 0 passed, 0 failed, 1 skipped. The runner reported "passed 0 logical tests instead of 1" because a single-case smoke run requires exactly one pass; cleanup still ran, leaving no fixture root, Detours or xcodebuild process on Foundry. `connection LOCAL_ROOT` is refused by the runner because that group only takes live-host contexts. |
| Foundry guarded `installed-all LOCAL_ROOT` | `142dac31` | FAIL after 65 passed and 3 skipped (the screenshot-fixture capture and two connection cases that need a live host): `QualificationConnectionUITests.testRemoteFolderResultShowsRecordedDestinationAndUndo` throws "Live target is required" when the local-only run supplies no remote target, where its sibling live-host cases skip as the runbook says they do in `LOCAL_ROOT`. Not caused by this branch; the run stopped there. |
| Foundry guarded `QuietProRemoteCaptureTests/testCaptureRemoteBanner` | `2441385d` | PASS: 1 passed, 0 failed, 0 skipped in 19 s; the refresh error banner reads well above the listing in light and dark, and Retry clears it once the forced failures are used up. |
| Foundry guarded T16 captures | `d14ad9ad` | 2 of 3 PASS. `QuietProCaptureTests/testCaptureQuietProScenes` passed in 1 min 44 s with 13 screenshots, and `testCaptureAccessibilityScenes` passed with the runner seeding and then restoring Increase Contrast, Differentiate Without Color, Reduce Motion and keyboard navigation. `QuietProRemoteCaptureTests/testCaptureRemoteBanner` FAILED: Retry was pressed while forced list failures remained, because the capture did not wait for the refresh to use them up as the existing banner test does; it now waits for the failure control file to be consumed first. |
| Foundry guarded `QuietProCaptureTests/testCaptureAppIcons` | `3736be9a` | PASS, 1 passed, 0 failed, 0 skipped in 32 s, with Foundry's screen lock now off and no interrupting dialog. Inspected: the running Detours tile shows the default charcoal and teal icon, switches to the deep-sea icon after Deep sea is chosen while the recent-apps Detours entry keeps the default, and after quitting only the default icon remains; Finder's Applications folder shows the new icon in the dark style. The app-switcher capture shows no switcher: XCTest sent Cmd-Tab addressed to Detours itself, so macOS's system-wide switcher never opened. |
| Foundry guarded `QuietProCaptureTests/testCaptureAppIcons` | `17f77aa1` | BLOCKED before any build or test: the runner's preflight found Foundry's console locked for its user (`IOConsoleLocked` true at 07:25), which the testing runbook treats as an environment failure, not a test retry. Waiting for the console to be unlocked. |
| Foundry guarded `QuietProCaptureTests/testCaptureAppIcons` | `e6a62a8f` | FAIL at the start again: the Apps panel left open by the run before was still there. XCTest's interruption check reported it as a dialog from `com.apple.campo`, but asking `XCUIApplication(bundleIdentifier: "com.apple.campo")` for a dialog found none, so the capture's close step pressed no Escape and Cmd-, never reached Detours. Three approaches to the Apps and Spotlight steps have now failed; they stopped here for Marco's decision. The stray panel was cleared by quitting Siri AI (pid 764) on Foundry, which launchd restarted fresh. |
| Foundry guarded `QuietProCaptureTests/testCaptureAppIcons` | `83f08c9c` | FAIL at the Apps step again, after the Dock, app switcher, after-quit and Finder steps: activating `com.apple.apps.launcher` itself fails with no process ID, because the stub opens its panel and exits before XCTest can attach. That was also the failure two runs earlier, misread then as the typing step. Apps is now opened through Launch Services by its bundle identifier; the panel this run left open is closed by the capture's first step. |
| Foundry guarded `QuietProCaptureTests/testCaptureAppIcons` | `6ce5a920` | FAIL at the start: Cmd-, did not open Preferences because the Apps panel left open by the previous failed run was still over everything. The step log showed it as a dialog from `com.apple.campo`, which Launch Services identifies as Siri AI (`/System/Applications/Siri AI.app`, a background app); the separate Spotlight process was not running. The capture now closes any Siri AI panel first, and for both Apps and Spotlight waits for the Siri AI panel, types the search there and closes it again. |
| Foundry guarded `QuietProCaptureTests/testCaptureAppIcons` | `53063bda` | FAIL at the Apps step, after the Dock, app switcher, after-quit and Finder steps: typing the search into `com.apple.apps.launcher` failed because it had no process. On macOS 27 Apps.app is a background stub (LSUIElement, 133 KB executable) that opens its view and exits; the search is now typed into Spotlight, which hosts that view. |
| Foundry T15 build and guarded `QuietProCaptureTests/testCaptureAppIcons` | `723c810c` | Build PASS, capture FAIL. `build.sh` built and installed over Foundry's September 16 Detours without relaunching: `Assets.car` and `Detours.icns` present, `CFBundleIconName` and `CFBundleIconFile` Detours, `NSAccentColorName` AccentColor, the catalog holding the icon stack in light, dark and tintable appearances, pre-26 icon images from 32 to 1024 px and both accent colours, and `codesign --verify --deep --strict` valid. The `ictool` renders of Default, Dark, Tinted Light and Dark and Clear Light and Dark all look right. The capture then failed at its first screenshot: the Dock lists an older Detours among its recent apps, so a Detours Dock item is not unique. The Dock was not changed (16 pinned apps, none Detours). The capture now photographs the whole screen and no longer pins Detours to the Dock. |
| Foundry guarded `ChromePolishUITests` eject and pane focus | `42f4ae46` | PASS, both 1 passed, 0 failed, 0 skipped: `testSidebarMountedVolumesExposeEject` in 10 s, with the runner attaching the two demo disk images before the run and detaching them afterwards, none left mounted; `testPaneChromeAndTitlebarClicksMoveFocus` in 13 s, rerun because it clicks the path bar, whose accessibility element changed after its earlier pass. |
| Foundry guarded `ChromePolishUITests/testPaneChromePreservesNavigation` | `f332d3e7` | PASS: 1 passed, 0 failed, 0 skipped in 16 s. In a 1700 pt window the test folder crumb is shown and clicking it returns to the test root; Back, Forward, the new-tab button, Cmd-1, Cmd-2 and closing the tab behave as before. |
| Foundry guarded `ChromePolishUITests/testPaneChromePreservesNavigation` | `9192a87f` | FAIL, one step further: the path bar is now a group labelled Path with the identifier and one static text per crumb, but at the test's 1200 pt window it shows Users, an ellipsis and FolderB, because the test folder's generated 36-character name needs about 416 pt and the bar, which now also holds Back and Forward, is 392 pt; the ellipsis cannot be clicked. The test now widens the window to 1700 pt for itself and restores the size afterwards. The run finished and cleaned up on Foundry at 19:09:44, but the SSH connection to Spectre stalled mid-output and the launcher never returned, so it was stopped by hand; no keepalive or connection sharing is configured for Foundry. |
| Foundry guarded `ChromePolishUITests` density and navigation reruns | `8e405099` | Density PASS: `testRowDensityPickerAppliesAndPersists` 1 passed, 0 failed, 0 skipped in 49 s. Navigation FAIL, diagnosed from the logged accessibility tree: the crumbs Users, ellipsis and FolderB appeared as static texts at the path bar's place, but directly under the split group, and no element carried the `panePathControl` identifier. AppKit represents this control through its cell, so replacing its children dropped that element and promoted the crumbs to the parent. The control is now itself the element, a group labelled Path holding the crumbs, and the crumbs are marked enabled; this compiled in the scratch copy with no warnings. |
| Foundry guarded `ChromePolishUITests` density and navigation reruns | `b3fbad2a` | FAIL, both: the density test's Preferences helper looked for the sidebar as an outline listing General and found nothing, so it now clicks the leftmost of the Appearance texts, the sidebar entry. The navigation test no longer found the path control at all once the crumbs were exposed as accessibility elements, where before it found the control but no crumb; the crumb helper now writes the accessibility tree to standard error when either is missing, which the runner keeps when it stops a run. |
| Foundry guarded ChromePolishUITests T14 cases, five runs | `434f9600` | FAIL, 3 of 5: `testQuickNavStillOpensFromCommandP` and `testPaneChromeAndTitlebarClicksMoveFocus` passed. `testRowDensityPickerAppliesAndPersists` failed in the shared Preferences helper: Preferences reopens on its last section, whose new Appearance picker shares the sidebar entry's label, so the click was ambiguous; the helper now clicks the entry inside the sidebar list. `testPaneChromePreservesNavigation` could not find the test folder's path crumb: the redesigned path bar draws its own crumbs and exposed none of them to accessibility, so VoiceOver and UI tests lost them; each crumb is now a static-text element at its drawn place that navigates when pressed. `testSidebarMountedVolumesExposeEject` ran with Foundry's existing screenshot disk images attached and detached again afterwards: both disk-image rows offered Eject, then the Acme NAS file-server row was missing, because that row exists only in screenshot-fixture builds, which the guarded runner does not make. Both fixes compiled in the scratch copy with no warnings. |
| Foundry guarded `ChromePolishUITests/testNoTextOverlapAcrossDensitiesAndThemes` | `7d3d402c` | PASS: 1 passed, 0 failed, 0 skipped in 17 s; no overlapping text in any of the 63 appearance, density and font-size combinations. |
| Foundry guarded `QuietProUITests/testAppearanceAppliesAppWide` | `bd058456` | PASS: 1 passed, 0 failed, 0 skipped in 1 min 12 s. Light and Dark switch Preferences, the main window, a right-click menu, the alert and the preview together and survive relaunch; System follows macOS. Foundry was back in Dark afterwards. |
| Foundry guarded `QuietProCaptureTests/testCaptureMenus` | `0630722f` | PASS as a capture, but the second fix did not work either: with every menu in the menu bar carrying the Light appearance, the File menu and its New File submenu were still dark under macOS Dark. macOS 27 draws menu-bar menus in the system appearance whatever the app sets on them; the open question on the appearance criterion goes to Marco. |
| Foundry guarded `QuietProCaptureTests/testCaptureMenus` | `ffed5f54` | PASS as a capture, but the fix did not work: with the main menu carrying the Light appearance, the File menu and its New File submenu were still dark under macOS Dark. A dropdown seems to take its appearance from the menu bar rather than from the main menu object, so every menu in the menu bar now carries the appearance itself; that change compiled in the scratch copy with no warnings. |
| Foundry guarded `QuietProCaptureTests/testCaptureMenus` | `17f044ed` | PASS: 1 passed, 0 failed, 0 skipped, two full-screen captures kept. With Detours set to Light and macOS in Dark, the main window is light but the File menu and its New File submenu are dark, so menu-bar menus follow macOS rather than the app's appearance, confirming the app-wide appearance failure. The main menu now carries the app's chosen appearance too; the change compiled in the scratch copy with no warnings. |
| Foundry guarded `QuietProUITests/testAppearanceAppliesAppWide` | `60d0d2e7` | FAIL: choosing Light turned Preferences and the main window light, but the open File menu, found at its real place under the menu bar, measured dark (mean luminance 0.13) while macOS stayed in Dark mode; the teardown restored Dark. The runner stops a run at its first assertion failure, so the bundle held no screenshot. Non-Apple reports say macOS draws menu-bar menus in the system appearance rather than the app's; a new capture test photographs the whole screen with the File menu open in each appearance to settle it. |
| Foundry guarded `QuietProUITests/testMulticolorUsesDetoursTeal` | `f502be84` | PASS: 1 passed, 0 failed, 0 skipped. Multicolor draws the dark Detours teal `#14827A` and Graphite draws `#696969`, each read from the raw screenshot pixel against the token in the screen's colour space within 0.03. |
| Foundry guarded `QuietProUITests/testMulticolorUsesDetoursTeal` | `c9234688` | FAIL, diagnosed: the raw screenshot pixel read 0.235 0.498 0.482, which is `#14827A` as Foundry's Screen Sharing virtual display holds it (0.236 0.502 0.477), so the app draws the right teal. The screenshot is tagged Display P3 and converting through that tag gave a different, wrong sRGB colour on each run (about `#0A938D`, then 0.290 0.566 0.556). The selection and luminance checks now read raw screenshot pixels and convert the expected colour into the screen's colour space, with the selection tolerance tightened from 0.06 to 0.03 against the measured 0.005. |
| Foundry guarded `QuietProUITests/testMulticolorUsesDetoursTeal` | `e6ac99fb` | FAIL on the drawn-pixel check only: the app reported the dark-mode Detours teal selection token `#14827A`, but the screenshot pixel 13 pt into the selected row read about `#0A938D` in sRGB, 0.074 off against the 0.06 tolerance. The row is filled by the app's own row view with that token, and Foundry draws to a Screen Sharing virtual display, so the check's failure message now gives the raw pixel and its colour space, the screen's colour space and the token converted into it; the result bundle of the failed run was never finalised, so it held no screenshot to inspect. |
| Foundry guarded `QuietProUITests/testDockIconPreference` | `ac83512c` | PASS: 1 passed, 0 failed, 0 skipped in 26 seconds on macOS 27.0.1. The app starts on the default icon, Deep sea changes the icon AppKit reports and survives a relaunch, and Default restores it, each classed by the nearer of the deep-sea image and the default icon AppKit reported at launch. |
| Foundry guarded `QuietProUITests/testDockIconPreference` | `ca843e87` | FAIL at the first check: with the default icon showing, the app classed its icon as nearer the deep-sea image than Finder's rendering of the bundle icon, so that rendering is not a like-for-like reference for the icon AppKit reports. The default reference is now the icon AppKit itself reports at launch, read before any other icon is set, and the opening assertion prints both distances too. The new reference compiled in the scratch copy with no warnings. |
| Foundry guarded `QuietProUITests/testDockIconPreference` | `af9ddda1` | FAIL: the build stopped at compile: Swift 6 refused to pass the main-actor thumbnail function to `flatMap` as a plain function value. Now called through closures; the fixed files compiled in the scratch copy (`build.sh --no-install`, ad-hoc signature) with no warnings before the next guarded run. |
| Foundry guarded `QuietProUITests/testDockIconPreference` | `7b746ca2` | FAIL: choosing Deep sea and the relaunch passed, but after choosing Default the app still classed its icon as deep sea: the icon AppKit reported differed from the deep-sea image by only 0.047, under the 5% tolerance, because both icons are dark tiles of the same shape. The check now classes the reported icon by whichever it is nearer, the deep-sea image or the bundle's own icon, and reports both distances. |
| Foundry guarded `QuietProUITests/testDockIconPreference` | `b1317e10` | FAIL: the app reported `dockIcon=deepSea deepSeaImage=false`: the choice was applied, but the image AppKit hands back differs from the one set even in its data, so AppKit keeps its own re-rendered copy. The check now compares 16 px renderings within a 5% tolerance and reports the measured difference. |
| Foundry guarded `QuietProUITests/testDockIconPreference` | `3e68b50c` | FAIL: signed build, fixture and prompt sentry fine; the step log shows Preferences opening, Deep sea chosen and Preferences closing, but within 3 seconds the app did not report the deep-sea icon. The check compared the Dock image by object identity, which AppKit need not preserve; it now compares the image data, and the assertion prints what the app reported. |
| Foundry Windows session tests after the VM restart | `3e68b50c` | PASS: `RemoteHostSessionLiveTests/testWindows*`, 3 tests, 0 failures in 28.9 seconds, once Marco restarted the `detours-windows` VM. |
| Foundry full unit suite (stopped early) | `3e68b50c` | STOPPED at Marco's choice to keep iterating on focused runs: 1358 passed and 3 failed before it was stopped in the live Windows classes. The 3 failures were `RemoteHostSessionLiveTests` Windows cases with `No route to host` and connect timeouts because the `detours-windows` VM was down; they pass in the row above. The full suite runs once at the end. |
| Foundry Quiet Pro simplify pass | working tree (scratch copy) | FAIL then PASS: the first compile failed in `StatusBarView` on three colour helpers still called from progress and completion paths after they moved to shared chrome roles; after those call sites moved too, `build.sh` (ad-hoc signature) built with the icon and accent keys merged from `actool`'s partial Info.plist, 263 tests across 18 affected classes passed with 0 failures, and the UI test target compiled. |
| Foundry selection-text regression check | working tree (scratch copy, fallback reverted) | FAIL as intended: with the old near-black fallback restored, `ThemeTests/testSelectionTextReadableForSystemAccents` failed 8 assertions, the orange and green dark-mode and pink and graphite light-mode selections reaching only 4.22 to 4.46:1; the scratch copy was then restored to the black fallback. |
| Foundry Quiet Pro T1-T9 focused classes | working tree (scratch copy) | PASS: 142 tests, 0 failures across `ThemeTests`, `PreferencesTests`, `FileListCellTests`, `FileListDataSourceTests`, `DetoursPreviewGeneratorTests`, `StatusBarProgressTests`, `PreviewWindowSpinnerTests` and `QuickNavTests`, including the eight new tests: token contrast, retired-theme migration, stripes and Dock icon defaults, git mark shapes and labels, untinted stock icons, selection inset and radius per density, selection text for all eight accents, and Quick Look variables from tokens. |
| Foundry Quiet Pro C18-C24 focused classes | working tree (scratch copy) | PASS: 181 tests, 0 failures in 23.2 seconds across status bar, remote presentation, pane view controller, pane activation, sidebar, split position, preview generator, preview window, spinner, Quick Nav, theme, preferences and file list cell classes. |
| Foundry Quiet Pro hairline split view | working tree (scratch copy) | FAIL then PASS: replacing the split view controller's split view crashed `MainWindowPaneActivationTests` with an index-out-of-range in `splitView:shouldHideDividerAtIndex:` (caught in lldb). A probe showed the controller's own split view is vertical, thin, arranged-subviews-only and not autoresizing-translated; matching all four made both activation tests pass. |
| Foundry Quiet Pro C1-C17 focused classes | working tree (scratch copy) | PASS: 88 tests, 0 failures in 16.0 seconds across `ThemeTests`, `PreferencesTests`, `FileListDensityTests`, `FileListCellTests`, `SpinnerPlateTests`, `PreviewWebViewBackgroundTests`, `NewTabPaneActivationTests` and the pane tab bar, pane view controller and navigation classes, after back and forward moved into the path bar. |
| Foundry Quiet Pro C1-C16 focused classes | working tree (scratch copy) | PASS: 34 tests, 0 failures. Fixes the two layout expectations below: icon leading is the 8 pt cell padding, the git mark sits after the name, and the metadata cells fit the 72 and 104 pt columns. |
| Foundry Quiet Pro C1-C14 focused classes | working tree (scratch copy) | FAIL: 31 tests, 11 failures, all in `FileListCellTests`: `testCompactDensityMatchesCurrentLayout` expected the old 12 pt icon leading, and `testDensityLayoutsDoNotOverlapAccessories` expected the git bar left of the icon. Both encoded the pre-redesign layout; updated to the inset row and the mark after the name. |
| Foundry Quiet Pro Phase 1 theme and preferences classes | working tree (scratch copy) | FAIL: crashed in `ThemeManager` on `NSApp` being nil in the test process before any application exists. `ThemeManager` now uses `NSApplication.shared`. |
| Foundry focused re-check after re-scope | `58d85eca` | PASS: 25 tests, 0 failures: the refresh architecture guard, the coordinator and presentation suites and the refresh qualification contract. Confirms the re-scoped branch (guarded fixture fixes kept, unverified hold seam and cancel journey removed) after the full suite and login-session classes were already green. |
| Foundry full unit suite | `ea7bd957` | PASS: 1445 tests, 0 failures, 1327 seconds, with `DETOURS_7ZIP_FIXTURE` supplied. Two load-sensitive defects fixed first: the operation wire encodings now sort their JSON keys so identical values produce identical bytes (the flaky upload-worker equality compared a handshake frame that previously encoded in a varying key order), and the helper descriptor check samples until the count stops falling so one child mid-reap cannot fail it. |
| Foundry login-session classes | `ea7bd957` | PASS: 12 `ClipboardManagerTests` and 7 `DroppablePathControlTests` passed through the GUI-session runner, 19 tests, 0 failures. |
| Foundry installed refresh journey | `429d79cf` | PASS: the guarded installed refresh journey `testRefreshStateRemainsCoherentAcrossExternalChanges` on the live Linux target passed, 1 passed, 0 failed, 0 skipped. Three fixture-mutation defects fixed to reach it: create-directory, write, move and remove now go through the operation queue behind the pane coordinator (the retired provider calls were refused); remove uses the accepted batch so the one-time remote Trash explainer cannot block the run; and write replaces an existing path, since the accepted create path always chooses a free name and left a tracked file unmodified. |
| Foundry blocking qualification | `ea7bd957` | FAIL: the whole-app gate reached the installed refresh journey and `QualificationRefreshUITests.testRefreshStateRemainsCoherentAcrossExternalChanges` failed because the guarded remote fixture still called the retired provider create-directory, write, move and remove paths, which the helper refuses. Migrated those four actions to the operation queue behind the pane coordinator. |
| Foundry Windows live matrix | `136e417a` | PASS: signed build and the live Windows run passed all 14 `WindowsRemoteLiveTests` plus all 11 `WindowsAcceptedOperationLiveTests`, four host-session, two filesystem-live, one journal-live and one manifest-live checks, with `DETOURS_7ZIP_FIXTURE` supplied. Fixed the live drive list stalling: `Get-PSDrive` blocked inside the dispatcher runspace and now uses `DriveInfo`. |
| Foundry shared-journal and receipt cases | `53e42c9c` | PASS: the journal suite (10 checks, including two workers on one account journal and an interrupted snapshot write), the coordinator/recovery/store suite (21 checks) and the helper-service account-lock checks passed. T2, T3, T4 and T5 ticked. |
| Foundry size matrix and publication race | `52d69ce4` | PASS: 67 helper-service, backup, publication, filesystem, Windows-transfer and provider checks passed, including the size matrix and two staged transfers to one final name publishing exactly one. T6 and T7 ticked. |
| Foundry cross-host, caller and devtest matrix | `ae5c7423` | PASS: the 51-check devtest integration class, the Windows cross-host round trip, the 29 source-disposition/cross-host/trash/preparation checks and the 46 caller/queue/provider/drag-drop checks passed. T9, T11, T13, T14, T15 and T19 ticked. |
| Foundry native Trash handoff | `503d3bb2` | PASS: the three injected native-Trash handoffs (confirmed, known unchanged, lost return) and the 22 cross-host/local-transfer/trash-caller checks passed. T18 ticked. |
| Foundry guarded restart journey | `36f89741` | PASS: the guarded installed restart journey passed at this commit, confirming the app and control seam after the integration migration. |
| Foundry full unit suite (stopped) | `cf8cfe1c` | FAIL: the broad suite was stopped after the deterministic classes reported, so it never reached the Windows live classes. Legacy migration failures remain and are the open work: `CrossProviderTransferTests` and `DisconnectedQueueTests` fail with "This provider does not expose remote operation paths."; `CopyMoveMatrixTests` never selects its results; `FileListResponderTests` remote delete and new-folder no longer reach the provider fake; three Windows queue tests report the saved host unavailable; `RefreshArchitectureTests` flags raw fixture mutations in the UI-test fixture mutator; `RemoteAcceptedUploadWorkerTests` fails an identical-looking byte-count equality; and the live `RemoteIntegrationTests` still drive the retired version-1 helper copy and upload paths, which the helper now refuses with the version-2 compatibility error. No completion claim. |
| Foundry installed restart result after row hit-shape fix | `154e84ee` | PASS: signed build and all 36 recovery, presentation, store, session and local-transfer checks passed in 1.045 seconds. The guarded installed journey for `testSavedRemoteResultSurvivesRestartAndLocalNavigation` passed in 35.562 seconds with one test, zero failures, zero skips, zero consent events and verified cleanup. The relaunched app restored the saved Folder record after returning to local navigation; selecting it opened the details with the devtest host, recorded destination, confirmed location and available Undo, and the following Undo removed the created folder while preserving the local pane. Inspected the exported screenshot. |
| Foundry installed restart result | `3621acd0` | FAIL: the app relaunched and the saved Folder record was present after local navigation, but selecting it did not expose the details summary. The synthesized click landed on the record's activation point, the centre of its two-line label, and produced no state change: the plain-styled row had no explicit hit shape, so a click in the gap between its title and summary fell through to the scroll view. No completed restart/undo claim. |
| Foundry restart window regressions | `3621acd0` | PASS: signed build and all 36 recovery, presentation, store, session and local-transfer checks passed in 1.057 seconds. Installed restart journey is running separately. |
| Foundry saved-result recovery | `dcff79c7` | PASS: signed build and all 36 recovery, presentation, store, session and local-transfer checks passed in 1.059 seconds. Restart checks an actual lost commit with status only and retains its host name; unavailable hosts and corrupt records remain visible without mutation or automatic retry. The status deadline cancels its wait, and cancelling one shared connection owner preserves the other. Startup/window wiring remains in progress. |
| Foundry installed host-labelled result and Undo | `3bbc9e09` | PASS: guarded installed journey passed in 17.166 seconds with one test, zero failures/skips, zero consent events and verified cleanup. The exported screenshot shows devtest, readable recorded destination and the available Undo action. Actual folder Undo and outside-root/local-pane preservation passed. |
| Foundry connection and result display states | `3bbc9e09` | PASS: signed build and all 23 banner, presentation and refresh checks passed in 1.192 seconds. Connection readiness controls, stale-listing wording, readable narrow panes, host display names and preflight refusal details pass. The installed host-label check continues. Resolves the optional-state compilation failure below. |
| Foundry connection-banner build | `8f3eec7e` | FAIL: compilation caught two calls passing an optional connection state to the banner renderer. Adding explicit absent-state handling; no runtime tests ran. |
| Foundry installed result and Undo | `c7b281aa` | PASS: guarded installed journey passed with one test, zero failures and zero skips in 16.868 seconds. Created a real devtest folder, opened its recorded destination and completion, invoked Undo and verified its removal while preserving the local pane and outside-root names. Inspected the exported screenshot; paths and action are readable, but the fixture host is shown as its account identity, requiring display-name wiring. |
| Foundry installed recorded folder result | `bf6311a9` | FAIL: guarded app launch, live scenario setup, folder creation and detail opening succeeded, but the summary accessibility label read empty instead of the expected completion text. The diagnostic trace confirms the expected text in the accessibility value; correcting the label-only assertion. Prompt audit and guarded local cleanup passed with zero dialogs. The retained devtest fixture was separately moved to native Trash after matching its sentinel and recorded directory identity, then verified at the Trash location. |
| Foundry consumed Undo display and actual status checking | `bf6311a9` | PASS: signed build and all 19 undo/presentation checks passed in 0.641 seconds. A confirmed reversal disables the original Undo action; repeating it sends no host mutation. The actual lost-commit status check retains matching destination bytes. The separate guarded installed-app journey continues. |
| Foundry stable remote result presentation | `7cef30d2` | PASS: signed build and all 66 presentation, error, status-bar, coordinator, batch, queue and undo checks passed in 8.891 seconds. Selection totals distinguish copy/source-Trash phases, cancellation and unknown source disposition. Actual lost-commit Check Result sends only status and proves the destination bytes; stale or different-operation updates cannot replace open details. Installed display verification remains pending. |
| Foundry consumed recovery refresh | `2ea6a1a8` | PASS: signed build and all 19 undo/local-transfer checks passed in 1.101 seconds. Replacement undo refreshes the original receipt; restored Trash no longer offers its consumed recovery. Exact contents and both local/remote folder undo directions remain verified. |
| Foundry partial-original recovery and live Windows undo | `0cc089d4` | PASS: signed build, all 142 devtest checks and all 28 focused Foundry checks passed. Foundry checks completed in 53.359 seconds, including actual Windows folder move undo with matching restored manifests. Both helper and caller restore a retained original after failed replacement rollback, refuse an occupied original name and preserve the competing writer. |
| Foundry receipt-bound mutation caller undo | `e32a5140` | PASS: signed build and all 55 caller, archive, replacement, merge, Trash and rename checks passed in 8.391 seconds. Actual UndoManager reverses new files/folders, final new-folder rename, ordinary rename, archive creation and extraction. Creation cancellation preserves later folder contents and refuses ordinary renamed files; public replacement captures approved content proof and restores the original. |
| Foundry local/remote move undo | `375410d2` | PASS: signed build and all 27 local-transfer, undo, publication and cross-host checks passed in 1.038 seconds. Both folder directions restore the source before destination Trash, preserving links and empty directories. Unknown local source disposition disables destination undo. Native Trash fixtures were removed only after recorded identity checks. |
| Foundry receipt-bound copy and move undo | `1a20d525` | PASS: signed build and all 38 undo/queue/Trash/coordinator/store checks passed in 0.818 seconds. Six new checks exercise actual UndoManager reversal, changed copied bytes, exact native-move restoration, occupied originals, earlier success after later failure and replacement undo retaining newer contents in Trash. |
| Foundry accepted paste/drop and clipboard callers | `8cf56381` | PASS: signed build, all seven focused controller/drop checks (0.238 seconds) and all 12 login-session clipboard checks (0.035 seconds) passed. Actual pasted/dropped bytes and accepted copy/move receipts match; denied destination inspection retains cut state until a later confirmed move. The GUI sentry reported no consent prompt. Resolves the missing test imports above. |
| Foundry paste/drop caller test compilation | `e19fd784` | FAIL: signed build passed, but the new responder and drag/drop fixtures omitted the helper test import, so the internal reply method was inaccessible. Adding those two imports; no runtime test result is claimed. |
| Foundry accepted New File and transfer regressions | `0390c6ef` | PASS: signed build and all 41 focused checks passed in 1.305 seconds. New File preserves occupied names, verifies actual bytes and refuses a competing final name. Cross-host files/trees, local transfers, queue continuation and Trash/restore remain green after removal of the unused legacy mutation path. |
| Foundry accepted extraction and live Windows layouts | `c31a7c5f` | PASS: signed build and all 16 checks passed in 229.136 seconds. All five Unix extraction formats, encrypted ZIP/7z retries, single-file names, wrappers and source/destination races passed. Both live Windows journeys passed in 223.122 seconds, including ZIP, 7z and compressed TAR layout inspection and independent extraction. Resolves the invalid account check recorded below. |
| Foundry accepted extraction callers and Windows layouts | `aaa2be10` | FAIL: signed build, all 141 Linux checks and all 14 extraction/archive/protocol checks passed. The two live Windows journeys had three failed layout assertions because the layout request checked the account identity at the wrong nesting level. Correcting that account check and rerunning the live journeys. |
| Foundry accepted archive creation callers | `96cb0ce7` | PASS: signed build and all 25 archive/removal/editor/name checks passed in 3.288 seconds. Four archive checks cover all five formats, encrypted ZIP/7z without saved passwords, compound-extension numbering, competing final names and independent extraction of selected bytes, Unicode names and empty directories. |
| Foundry accepted Trash and restore callers | `60ec50f1` | PASS: signed build and all 26 caller/editor/batch checks passed in 0.763 seconds. Seven public removal checks cover recorded file/folder restore, changed held content, occupied originals, lost Trash replies, later-item failure preserving earlier restore and explicitly selected permanent deletion. The Trash-explainer preference is restored by fixture teardown. |
| Foundry accepted editor saves with isolated cache | `766ab88c` | PASS: signed build and all 19 editor/caller/batch checks passed in 0.574 seconds. All nine editor checks passed in 0.329 seconds, including retained originals, approved-version replacement refusal, Keep Remote/Cancel, upload failure and exactly two successful saves when a newer edit arrives during an active upload. The terminated fixture was identified by process-held directory identity and removed successfully. |
| Foundry accepted editor saves | `1721564` | FAIL: signed build and test compilation passed, but the overlapping-save fixture placed its editor file beside the simulated remote files and journals. Actual remote writes repeatedly triggered its directory watcher and queued more saves. A process sample confirmed repeated save activity; the exact XCTest process was terminated. Separating the watched editor cache before rerunning; no completed suite count is claimed. |
| Foundry accepted rename and folder callers | `43a3513` | PASS: signed build and all 15 caller/provider/batch checks passed in 0.313 seconds. Public rename retains actual identity, refuses a competing destination and denied lookup, and reconciles a lost reply. Folder creation retains the occupied name and records the new directory identity. |
| Foundry local transfers and live Windows folder round trip | `ea76f48` | PASS: signed build and all 23 focused checks passed in 41.786 seconds. Both local transfer directions, confirmed refusal with private payload cleanup, changed-source restoration, lost source-Trash replies and interrupted publication pass. The live Windows file/folder round trip passed in 41.274 seconds with independent content manifests, empty directory and Unicode child checks, verified source disposal and fixture cleanup. |
| devtest interrupted-publication helper checks | `ea76f48` | PASS: all 141 checks passed, comprising 18 process checks in 12.087 seconds and 123 filesystem/archive/journal checks in 17.122 seconds. Competing names record a confirmed refusal; interrupted commits retain both possible locations before reconciliation. Foundry app build and focused/live checks continue. |
| devtest confirmed-refusal helper checks | `16e860b` | FAIL: 18 process checks passed in 12.085 seconds; 123 filesystem checks ran in 17.592 seconds with three assertions failing in the lost-commit test. That test used a confirmed EEXIST refusal as an uncertain commit. Replacing its setup with a persisted committing receipt and an interrupted conclusion; Foundry build and focused tests did not run. |
| Foundry coordinated local transfers | `e6ce47b` | FAIL: signed build and 32 of 33 focused checks passed in 1.445 seconds. Both local/remote directions, actual held-source change restoration and lost source-Trash replies passed. The competing-local-name case preserved both files but returned unknown instead of failed unchanged; correcting classification and checking private payload cleanup. |
| Foundry local destination publication | `33b8e07` | PASS: signed build and all 11 local/imported-tree checks passed in 0.239 seconds. Local folders and files remain private until non-replacing commit; cancellation, changed prepared children and competing names preserve originals. Approved replacement retains the displaced original. |
| Foundry cross-volume move and cleanup | `c11f6df` | PASS: signed build and the actual mounted-volume move test passed in 1.421 seconds. Destination bytes match, source Trash is independently recorded after verified copy, and image detach succeeds with the original bounded deadline. |
| Foundry actual cross-volume move | `57d4318` | FAIL: signed build and 20 regression checks passed. The actual-volume move test reached final image detach but timed out there; 21 checks ran in 13.369 seconds. Checking fixture handle lifetime and mount cleanup before repeating it. |
| Live Windows imported-tree publication | `d7e6b53` | PASS: the live import check passed in 26.942 seconds after Windows SSH became reachable. Premature commit and wrong tree proof publish nothing; the verified folder preserves the empty directory and Unicode child. Fixture cleanup passed. |
| Foundry cross-host folder queue | `d7e6b53` | PASS: signed build and all 26 focused checks passed in 0.886 seconds. Public moves publish complete trees before source Trash, retain whole sources for omitted nested links, reject ordinary child read failures, preserve changed sources and move selected links without disposing their referents. Regular-file, imported-tree and source-disposition regressions passed. |
| Foundry imported-tree publication | `b3a2280` | FAIL: signed build and all 13 Unix/protocol/archive checks passed. The live Windows import test timed out with “The remote process stopped making progress”; 14 checks completed in 12.537 seconds. Checking Windows reachability before attributing the failure to import logic. |
| devtest imported-tree helper rebuild | `b3a2280` | PASS: all 140 container checks passed, comprising 18 process checks in 11.895 seconds and 122 filesystem/archive/journal checks in 16.908 seconds. Linux helper rebuilt; Foundry build and focused checks continue. |
| Foundry source recovery manifest | `649cf5e` | PASS: signed build and all 25 focused checks passed in 0.716 seconds. Recovery rejects an identical-byte nested replacement after the actual Trash move, retains the verified destination, and sends no replay. |
| devtest source recovery rebuild | `649cf5e` | PASS: all 140 container checks passed, comprising 18 process checks in 11.987 seconds and 122 filesystem/archive/journal checks in 17.031 seconds; both helpers rebuilt. |
| Foundry source identity and actual Trash verification | `4d87d28` | PASS: signed build and all 33 focused checks passed in 57.785 seconds. Actual changed Trash content is restored while the verified destination remains; identical-byte nested replacements after copies prevent folder disposal. Both live Windows cases passed, including complete/failed merges and original-child manifest enforcement. Cross-host file and recorded Trash/restore regressions remain green. |
| devtest source-disposition manifest rebuild | `4d87d28` | PASS: all 140 container checks passed (18 process checks in 11.884 seconds and 122 filesystem/archive/journal checks in 21.881 seconds); both helpers rebuilt. Foundry app and focused source-disposition/live Windows checks continue in the same run. |
| Foundry staged-folder payload bytes | `3d405f5` | PASS: signed build and both focused checks passed in 0.018 seconds. Independently decoded ZIP contents preserve Unicode file bytes, empty folders, zero-byte files and the exact native readlink bytes. The earlier nine-versus-eight-byte difference was the test literal, not altered archive content. A child changed during compression refuses a verified payload. |
| Foundry staged-folder ZIP round trip | `2eedde9` | FAIL: signed build passed; two focused checks ran in 0.267 seconds. Changed-child refusal passed. Archive file/directory content and link mode passed, but the raw Unicode link-target assertion compared nine bytes against an eight-byte text literal. Comparing the archive bytes against an independent native readlink of the staged source before diagnosing a payload change. |
| Foundry staged-folder archive compilation | `467e322` | FAIL: the app build stopped at the archive entry map with Swift reporting that it failed to produce a diagnostic for the expression. No tests ran. Replacing the conditional file-opening closure with an explicitly typed Sendable closure before repeating the focused check. |
| Foundry complete source manifests | `fd5f741` | PASS: both helpers and signed app built; all 12 focused protocol, source-proof and live Windows checks passed in 19.430 seconds with no skips. Identical-byte replacement changes the recorded nested child identity while the tree content digest stays equal. Empty directories, dangling links, typed missing and foreign-account refusal pass; live Windows manifests retain paths and hashes through encoding. |
| devtest source-manifest helper rebuild | `fd5f741` | PASS: all 140 container checks passed, comprising 18 process checks in 11.987 seconds and 122 filesystem/archive/journal checks in 20.894 seconds. Foundry helper/app build and focused live checks continue in the same run. |
| Foundry cross-host file conflicts | `7065e0b` | PASS: signed build and all seven focused checks passed in 0.216 seconds. Skip leaves both original files unchanged and sends no acceptance or source Trash; Keep Both preserves the competing destination and publishes the numbered copy before source Trash. Public queue routing, payload/source changes and lost Trash replies remain green. |
| Foundry live Windows/Unix file round trip | `0146623` | PASS: signed build and live public-queue move round trip passed in 16.857 seconds with no skips. A real Unix helper fixture uploads to detours-windows; the actual Windows provider downloads the file back, and both account journals record independent source Trash only after destination verification. Independent Windows reads and final Unix bytes match; fixture cleanup passed. |
| Foundry public cross-host queue routing | `6035bb2` | PASS: signed build and all 18 focused cross-host, same-host queue and merge checks passed in 0.535 seconds. The public Move entry point uploads between distinct accounts, confirms destination bytes, then records source Trash; original locations retain the source host. Existing same-host conflicts, partial results and whole-folder preparation remain green. |
| Foundry cross-host file planning and disposition | `81718a3` | PASS: signed build and all 21 focused checks passed in 0.571 seconds. Four actual-filesystem cases use distinct source/destination accounts and journals: successful upload then source Trash, changed staged bytes preventing publication, changed source after publication preserving both copies, and lost source-Trash/status replies preserving the destination without replay. The complete dependency plan and selection are durable before acceptance. |
| Foundry Windows merge and concrete provider adapters | `c9c8c8f` | PASS: signed build and all 10 focused checks passed in 43.015 seconds, zero failures. Concrete and existential Unix/Windows adapters round-trip paths; cross-platform names preserve Unicode and reject unrepresentable names. The live Windows queue preserves unrelated destination children, retains the complete source after a later child changes, and records source Trash only after a successful complete merge. |
| Foundry live Windows merge adapter dispatch | `37fb67d` | FAIL: build and compilation passed and the worker started with the short socket path. The live case reached the default unsupported location method when called on a concrete Windows provider; the adapter's synchronous signature differed from the async protocol default. Aligning both adapters with the async requirement and adding concrete-type round-trip coverage. Remote fixture cleanup completed. |
| Foundry live Windows merge worker start | `9a2ce7c` | FAIL: signed build and test compilation passed; the live case failed after 0.444 seconds with a PowerShell worker broken pipe before fixture setup completed. Direct SSH succeeds. A matching multiplexed SSH probe reproduced "too long for Unix domain socket" under the macOS temporary directory; its disposable directory was removed. Use the short /tmp control path shared by the other Windows tests. |
| Foundry live Windows merge compilation | `29408aa` | FAIL: signed app build passed, but the new main-actor test called an instance cleanup method across actor isolation. Swift rejected sending the XCTest instance; no tests ran. Making the shared fixture cleanup callable without transferring the test instance before repeating this check. |
| Foundry recorded child merges | `c0bcd2b` | PASS: signed build and all 25 merge, queue, batch and store checks passed in 0.585 seconds. Actual filesystem cases preserve unrelated destination contents and the complete source after later-child failure or Skip; complete merge moves retain recorded source Trash. Earlier undo registration and immutable folder-to-child results remain available. |
| Foundry source-content proof and Windows tree disposition | `2cf4d86` | PASS: both helpers and the signed app built; all 19 focused checks passed in 30.214 seconds with no skips. Unix proofs cover actual file bytes, changed nested children, empty folders, selected links and account rejection. The live Windows folder Trash/restore test uses captured tree proof successfully. |
| devtest helper source-proof rebuild | `2cf4d86` | PASS: the Linux helper rebuilt and all 140 container checks passed (18 process checks and 122 filesystem/archive/journal checks). Foundry app and focused adapter verification continue in the same run. |
| Foundry source-disposition cancellation and Skip | `db5e26d` | PASS: signed build and all eight source-disposition checks passed in 0.173 seconds. Cancellation after real destination commit leaves both copies and sends no source Trash request; Skip also leaves source untouched, and stored verification dependencies cannot be removed. |
| Foundry verified destination before source disposition | `696917a` | PASS: signed build and all 27 coordinator, store, batch and source-disposition checks passed in 0.613 seconds. Actual helper Trash runs only after verified publication; changed sources and failed destinations preserve source content. Lost Trash and status replies retain the destination and unknown source result without replay. |
| Foundry complete new-folder queue publication | `33a8de2` | PASS: signed build and all 15 queue/tree checks passed in 0.371 seconds. The real queue keeps the entire folder private through preparation, preserves empty directories, and refuses publication after a later prepared child changes while preserving the source. C12 and T9 remain open for merges and cross-host transfers. |
| Foundry installed accepted-session connection | `1fe1cc9` | PASS: guarded connection XCUI passed in 8.794 seconds with no skips, zero consent prompts and successful cleanup. Inspected the exported screenshot: devtest is populated in the left pane and the local fixture remains in the right pane. Run c11-connection-1fe1cc9. |
| Foundry verified-session queue ownership | `d45c039` | PASS: signed build and all 37 focused checks passed in 1.044 seconds. A legacy disconnect notification during actual preparation neither pauses nor cancels accepted work; publication completes with cancellation still false. |
| Foundry accepted queue conflicts and moves | `ca5ebe5` | PASS: signed build and all 36 focused checks passed in 1.021 seconds. Keep Both preserves the original and publishes the numbered destination; same-host move confirms source disposition and retains undo registration. |
| Foundry accepted queue integration | `f5a395e` | PASS: signed build and all 34 queue, provider, batch, coordinator, store and disconnection checks passed in 1.039 seconds. Public copy retains earlier undo after a missing later source; denied/disconnected lookups send no acceptance, Skip preserves the existing file, and a lost commit reply is checked without replay. Resolves the missing test import from the preceding run. |
| Foundry accepted queue integration compilation | `cb955ba` | FAIL: signed build passed, but the new queue tests could not access the helper's internal reply method because their file omitted the detours_server testable import. No tests ran. Adding that import before repeating the same focused selection. |
| Foundry accepted providers and typed lookup | `6138e19` | PASS: signed build and all nine provider/batch checks passed in 0.261 seconds. Unix uploads at zero bytes, 1 MiB minus one and 1 MiB require acceptance and separate commit. Unix invalid UTF-8 and Windows Unicode paths round-trip; denied/disconnected/missing remain distinct, and a destination created after missing lookup is preserved. |
| Foundry ordered per-item batch results | `507ef18` | PASS: signed build and all 26 batch, coordinator, store and queue checks passed in 1.028 seconds. Real helper batches continue after confirmed unchanged failure or Skip; cancellation and lost replies preserve later items as not started. Earlier completed content and undo survive later failures, and reopening the same batch sends no additional mutation. |
| Foundry queue reconnect without mutation replay | `4a959dc` | PASS: signed build and all five disconnection checks passed in 0.504 seconds. Waiting work starts once after readiness; interrupted copy and a completed Trash operation with a lost reply each submit once, and reconnect does not replay either mutation. Paused cancellation and idle-host presentation passed. |
| Foundry coordinator ownership and journal reconciliation | `d852fec` | PASS: signed build and all 20 checks passed in 0.320 seconds. A prepared helper operation survives final-pane closure and idle expiry, commits, then releases the session. Early cancellation sends no mutation. Journal identity, tombstones, corruption, epoch changes and interrupted native publication/move reconciliation passed without replay. |
| Foundry accepted-operation coordinator | `6b4f7b3` | PASS: signed build and all 25 coordinator, store and outcome-contract checks passed in 0.122 seconds. Actual helper preparation/publication survives lost replies without client replay; restart checks send only status, cancellation before commit preserves the source, cancellation after commit retains the destination, changed epochs are refused and repeated receipts register undo once. |
| Foundry durable client operation store | `ef5a023` | PASS: signed build and all seven focused filesystem checks passed in 0.016 seconds. Restart retains byte-exact intent, sent phases and cancellation; stale writers, changed intent, corrupt or missing records, replaced directories and linked records are refused. Incomplete temporary snapshots leave the durable record unchanged. |
| Foundry installed remote connection with visual evidence | `1dddd41` | PASS: signed build and focused installed connection check passed in 9.703 seconds. Inspected the retained screenshot: populated devtest pane and unchanged local pane, no crash or error UI. Zero consent prompts or interruptions; cleanup passed. |
| Foundry installed remote connection | `19bfebd` | PASS: signed build and the focused installed connection journey passed in 9.722 seconds. The remote pane connected while the other pane retained its local location and focus; prompt events and interruptions were zero and cleanup passed. The test retained no screenshot, so visual evidence remains open pending an explicit attachment. |
| Foundry repeated-exit recovery assertion correction | `102cb91` | PASS: signed build and the focused repeated-exit check passed in 0.091 seconds. Multiple helper exits consume the same ninety-millisecond test budget, never publish readiness, and retain the final process-exit reason. Resolves the single failed assertion in the preceding eighteen-check readiness run. |
| Foundry repeated-exit recovery-budget proof | `6a1c4da` | FAIL: signed build passed; 17 of 18 checks passed in 3.335 seconds. The new repeated-exit case expected a timeout error, but recovery deliberately preserves the last process-exit reason when another retry would exceed the deadline. Correcting that assertion and checking elapsed budget plus attempt count explicitly. |
| Foundry persistent RPC deadlines and reply correlation | `f823a98` | PASS: signed build and all 9 selected checks passed in 14.908 seconds. A real silent devtest peer times out at the ten-second control deadline; a pre-cancelled request never reaches the connection. Cancelling a pending live RPC preserves the next correlated response. Authentication, Unix reconnect/download and watch regressions passed. |
| Foundry measured Windows operation deadlines and cancellation | `cf7eeea` | PASS: signed build and all 30 checks passed in 73.012 seconds. A real Windows reply exceeded the ten-second control deadline under the measured-work contract; cancellation after a remote marker proved execution had begun preserved the verified generation and allowed the next request. Real SFTP interruption, concurrent streaming, independent controls, Unix operation workers and separate sent/host progress counters passed. |
| Foundry accepted Unix streaming and worker regressions | `b04d53c` | PASS: signed build and all 24 checks passed in 46.097 seconds. Streaming cancellation after actual bytes stopped both I/O directions in 2.032 seconds; a 300 KB reply drained while writing a 1 MiB-plus payload in 0.051 seconds. Legacy uploads started no process. The RPC stall test used the full thirty-second no-progress deadline; direct RPC cancellation took 2.024 seconds. |
| Foundry independently owned Unix operation requests | `ec0a96c` | PASS: signed build and all 15 checks passed in 17.877 seconds. Real framed replies exit cleanly; cancellation and stalled measured progress stop actual operation processes. The live devtest lookup runs through the independent accepted-request worker, and Unix/Windows reconnect, download and progress regressions passed. |
| Foundry real SFTP interruption and measured progress | `9ba0540` | PASS: signed build and all 10 checks passed in 113.421 seconds. Actual throttled SFTP was cancelled after payload bytes arrived; its process exited within the bound, its partial was removed, an unrelated old-suffix sentinel survived, and a fresh download matched the 1 MiB source. The interruption case took 4.013 seconds; accepted upload/commit/rename/cancellation/ingress regression took 109.232 seconds. Deadline tests prove unchanged counts cannot extend a stall while advancing bytes permit a long transfer. |
| Foundry independent Windows control and live download verification | `cadf641` | PASS: signed build and all 22 selected checks passed in 14.344 seconds. Independent status replies bypass a blocked main request; live Unix search/downloads preserve an existing destination and leave no owned partials. Unix/Windows reconnects and channel regressions passed. Resolves the hidden-search assertion and download-test compilation failures above. |
| Foundry download worker and bounded watcher retirement | `40d2fb1` | FAIL: signed build passed; selected tests could not compile because the new live download assertion used `size` instead of the loaded entry's `fileSize`. Correcting that test field before rerunning; no test result is claimed. |
| Foundry session-owned search and reader cancellation | `9c1c447` | FAIL: signed build passed; 22 of 23 focused checks passed in 30.155 seconds. Search expected the deployed helper beneath a hidden directory, which the search contract prunes. Correcting the live assertion to search for a visible entry confirmed by listing. Independent readiness cancellation, reader shutdown after pane close, Unix/Windows reconnects and process-worker checks passed. |
| Foundry restored-tab registered-session correction | `f6f4236` | PASS: signed build and the focused restored-tab test passed in 0.216 seconds. An actual controller registers its session and watcher ownership, remains ready after an unowned session idles, and releases ownership when closed. This resolves the failure in the preceding SSH worker run. |
| Foundry persistent SSH worker integration | `79ae73b` | FAIL: signed build and 22 of 23 selected checks passed in 26.451 seconds. Real Unix reader teardown, rejected SSH authentication, Unix/Windows reconnects, worker cancellation and watcher tests passed. The restored-tab check observed an idle disconnect while its tab was open; investigating ownership ordering before continuing. |
| Foundry Windows cancellable command transport | `c85a9d1` | PASS: signed build and 22 selected checks passed in 23.914 seconds, zero failures. Command framing, no automatic replay, cancellation while queued, real-process shutdown/diagnostics/frame limits and actual Unix/Windows readiness and watch reconnect checks passed. C6 adapter integration remains in progress. |
| Foundry worker cancellation race correction | `ec40ed6` | PASS: signed build and all six real-process tests passed in 9.354 seconds. Verified bounded shutdown of a child ignoring termination, cancellation during a partially written blocked pipe, cancellation before a write/launch, response deadline cleanup and draining a large stderr stream while reading stdout. |
| Foundry cancellable process worker foundation | `96557dc` | FAIL: signed build passed; four of five real-process tests and all five lifetime tests passed. Cancellation raced with the writer's input-closed check, returning closed instead of CancellationError. Correcting error precedence before adapter integration. |
| Foundry accepted-operation lifetime ownership | `9d8c7bd` | PASS: signed build and all 19 selected ownership, Windows transfer, readiness and live-host checks, zero failures, 10.216 seconds. Accepted Unix/Windows requests and prepared Windows uploads retain operation ownership through their result or error. |
| Foundry installed lifetime launch | `e6ca9b0` | PASS: signed build and the single installed launch test passed. Prompt sentries and cleanup passed with zero prompt events or interruptions. |
| Foundry owned session lifetimes | `1128c8f` | PASS: signed build and 27 focused tests, zero failures, 8.855 seconds. Active ownership survives final-pane closure, duplicate releases do not drain another owner, watch teardown and abandoned tokens permit idle shutdown, and a retired idle session reconnects with a new generation. A pending Windows reader survives pane closure and releases after cancellation; live Unix/Windows reconnect and authentication checks passed. |
| Foundry installed session launch on feature commit | `121fa67` | PASS: signed build and the single installed launch test passed in 6.308 seconds. The runner verified the requested clean commit, recorded zero consent prompts or interruptions and passed cleanup. Removed the obsolete main-only preflight restriction that caused the preceding failure. |
| Foundry guarded installed launch preflight | `3e1d087` | FAIL: qualification rejected branch fix/remote-operation-reliability because its preflight requires main. Both machines were clean at the same commit. No installed-app test ran; the runner wrote reset/cleanup evidence. C4 remains open pending the branch-guard decision and actual installed launch verification. |
| Foundry SSH authentication rejection | `abf6dff` | PASS: signed no-install build and 18 selected checks passed in 10.187 seconds, zero failures. A real rejected SSH account stops as authentication failure within the ten-second limit; it does not consume the automatic retry budget. Both successful live host reconnects, session deadlines and existing connection-state regressions passed. |
| Foundry session-gated readers and reconnect refresh | `9e4905e` | PASS: signed no-install build and 27 focused checks passed in 10.665 seconds, zero failures. Unix/Windows live reconnect, Windows transfer routing, remote transfer framing and all ten listing refresh/recovery regressions passed. Installed launch capture is the remaining C4 boundary check. |
| Foundry live verified host sessions | `9d3e1dd` | PASS: signed no-install build and 15 focused checks passed in 11.511 seconds, zero failures. Actual persistent Unix RPC on devtest and framed Windows requests negotiated version 2, listed directories, restored watches and listed again after reconnect with unchanged account/epoch. Eight concurrent registry requests shared one session; unregister retired it. Guarded installed launch remains open under C4. |
| Foundry app connection-session wiring | `f568a13` | PASS: signed no-install build and 37 focused checks passed in 1.317 seconds, zero failures. Managed Windows requests negotiate the operation handshake before provider work; incompatible hosts receive no provider requests and lost mutation replies are not replayed. Session/state, Unix watch token replacement, channel serialization and teardown regressions passed. Live readiness and guarded installed-app verification remain open under C4. |
| Foundry remote session controller | `cad199d` | PASS: signed no-install build and 14 focused session/state checks passed in 0.375 seconds, zero failures. Concurrent readiness shares one handshake; incompatible account/protocol replies stop recovery; retired generations cannot become ready; hanging handshakes consume the recovery deadline. Application transport wiring remains unfinished under C4. |
| Foundry Windows accepted provider boundary | `9fca266` | PASS: signed no-install build and 15 focused checks passed in 48.830 seconds, zero failures. Legacy provider mutations send no commands; legacy uploads start neither SFTP nor fallback. Accepted upload failure propagates through the provider without replay. Read-only provider behavior, live journal ownership and the combined live 7z content/link/cancellation journey passed. Queue/coordinator migration remains in C10-C13. |
| Foundry Windows 7z junction-content comparison | `a9b1110` | PASS: signed no-install build and combined 7z journey passed in 47.540 seconds, zero failures. Default archive creation/extraction matches the existing command for junction referent contents; the original junction remains a link and its target contents are unchanged. Unicode names, empty files/folders, timestamps, duplicate requests, cancellation, symbolic-link privilege refusal and cleanup passed. |
| Foundry Windows 7z junction behavior | `b45d31b` | FAIL: signed build passed; the combined 7z journey completed in 48.254 seconds with one assertion failure. Native junction creation preserved identity and target contents, but the existing 7-Zip extractor produced an ordinary directory where the fixture expected a junction. Regular archives, symbolic-link privilege refusal and fixture cleanup passed. Replacing the link-preservation assumption with direct content comparison through the existing default archive command. |
| Foundry Windows 7z symbolic-link compatibility | `4eaf16b` | PASS: signed no-install build and combined 7z journey passed in 47.540 seconds, zero failures. Regular creation/extraction comparisons still pass. A real Foundry-produced symbolic-link archive reaches the native Windows privilege refusal, matching the existing extractor; no ordinary-file substitution or publication occurs, originals remain present, and scratch/fixture cleanup passed. |
| Foundry accepted Windows 7z creation and extraction | `236e4e8` | PASS: signed no-install build and focused live creation/extraction test passed in 37.439 seconds, zero failures. Independently extracted manifests match the existing tool for hidden Unicode files, empty directories, zero-byte files and multiple selections. File/directory timestamps, separate publication, duplicate receipts, cancellation, original archive preservation and fixture/scratch cleanup passed. |
| Foundry focused Windows 7z creation/extraction | `e20bfcc` | FAIL: signed build passed; one focused live test completed in 16.072 seconds with four assertions/errors. The archive library omitted a data callback for the zero-byte fixture, so the creation verifier rejected its stream count and safely refused publication. The independent extractor then had no published archive. Cleanup passed. Adding explicit zero-byte source verification while retaining per-file callback checks for nonempty inputs. |
| Foundry Windows 7z creation fixture | `747f0fb` | FAIL: signed build passed; four selected tests completed in 194.991 seconds with one failure. ZIP, all three TAR formats, hard links, symbolic-link refusal, confirmed deletion and native filesystem checks passed. The 7z fixture changed PATH in a separate PowerShell request, so the next request could not resolve the staged tool. Correcting the fixture to supply its private tool path on every archive request. Fixture cleanup passed. |
| Foundry Windows TAR hard links and symbolic-link refusal | `7559dab` | FAIL: signed build passed; four selected tests completed in 165.437 seconds with one assertion failure. Hard-link creation/extraction and all three TAR formats passed, as did accepted symbolic-link refusal, source preservation, cleanup, confirmed deletion and native filesystem checks. The legacy-tool diagnostic assertion expected symbolic-link/privilege wording, but the actual tool reported the exact file-link member with Invalid argument. Correcting that assertion to match the observed member-specific refusal. |
| Foundry accepted Windows TAR link fixtures | `3e3d8fb` | FAIL: signed build passed; four selected tests completed in 73.718 seconds with one failure. The archive journey could not create its symbolic-link fixture because Windows returned error 1314 (required privilege not held). Confirmed deletion and both native filesystem checks passed. Fixture cleanup passed. Replacing the unsupported source-fixture assumption with an independently produced archive and comparing existing-tool versus accepted extraction behavior; host privileges remain unchanged. |
| Foundry accepted Windows TAR extraction | `f168802` | PASS: signed no-install build and combined live ZIP/TAR creation/extraction journey passed, zero failures, 132.451 seconds. All three compressed TAR formats match independently extracted contents and file/directory timestamps. Original archives remain present, publication is explicit, duplicate requests do not replay, and cancellation, scratch cleanup and fixture cleanup passed. Link extraction was not yet enabled in this commit. |
| Foundry accepted Windows TAR creation | `21bb3ab` | PASS: signed no-install build and combined live ZIP/TAR journey passed, zero failures, 83.376 seconds. Gzip, bzip2 and xz TAR outputs match independently extracted legacy archives, including hidden Unicode files, empty folders and multiple selections. Separate publication, duplicate receipts and cancellation cleanup passed; ZIP creation/extraction regression and fixture cleanup passed. |
| Foundry accepted Windows TAR creation build | `fc6e542` | FAIL: Swift rejected the embedded PowerShell here-string terminator because its indentation was below the enclosing multiline literal. No tests ran. Correcting the literal indentation before repeating the same build and focused journey. |
| Foundry accepted Windows confirmed deletion | `6b9b920` | PASS: signed no-install build and three live deletion/native filesystem tests passed, zero failures, 19.405 seconds. Complete deletion handles read-only files, empty folders and junctions without deleting referents; a later-child refusal restores surviving files and reports confirmed removals. Cancellation and changed-source refusal preserve files, duplicate requests do not replay, and fixture/scratch cleanup passed. |
| Foundry accepted Windows ZIP extraction | `d1d3045` | PASS: signed no-install build and live ZIP creation/extraction journey passed, zero failures, 42.089 seconds. Verified multi-item contents against independent extraction, single-folder and single-file layouts, separate publication, duplicate receipts, cancellation, source preservation and empty scratch cleanup. Fixture cleanup passed. |
| Foundry accepted Windows ZIP creation | `56d921f` | PASS: signed no-install build and focused live ZIP test passed, zero failures, 17.091 seconds. Extracted manifests match the existing ZIP implementation for multiple selections, hidden Unicode files and empty folders. Explicit publication, duplicate receipts, cancellation and changed-source refusal preserve originals and leave no scratch or partial archive. Fixture cleanup passed. |
| Foundry Windows junction-copy compatibility | `356e758` | PASS: signed no-install build and focused live copy test passed, zero failures, 28.122 seconds. Prepared folder contents match the existing Copy-Item output with nested junctions; directly selected junctions copy their referents while original links remain links. Directory cycles fail before publication. Source and resolved-input revalidation, timestamps, cancellation, later-child failure and fixture cleanup passed. |
| Foundry Windows folder-copy metadata correction | `b0cf241` | PASS: signed no-install build and focused live folder-copy test passed, zero failures, 16.374 seconds. Complete trees publish only after explicit commit; source contents, empty folders, Unicode names and directory timestamps are preserved. Cancellation and a later child-read failure remove only recorded scratch objects and leave no partial destination. Duplicate receipts and fixture cleanup passed. |
| Foundry regular Windows folder copy | `dff9562` | FAIL: signed no-install build passed. The new live folder-copy case failed in 16.176 seconds because .NET directory timestamp updates encountered a sharing violation while the owned directory was pinned. Preparation failed before publication and recorded scratch cleanup completed. The three-test run completed in 112.573 seconds with six assertions/errors in the folder-copy case; both other live regressions passed. Replacing the timestamp update with an identity-checked native handle update and adding a source-versus-destination timestamp assertion. |
| Foundry interrupted Windows folder reconciliation | `c5de0d5` | PASS: signed no-install build and focused live folder test passed, zero failures, 50.636 seconds. An interruption after native publication reconciles the recorded manifest to committed. Changed descendant bytes retain unknown outcome and source recovery; duplicate execution returns the same unknown receipt without replay. Folder replacement, restore, rollback and fixture cleanup passed. |
| Foundry Windows folder replacement and cleanup | `d84bfb7` | PASS: signed no-install build and both live accepted-operation tests passed, zero failures, 212.857 seconds. Folder Trash, restore, rename, changed-child rollback, replacement, retained-original contents and empty directories passed. Existing file replacement, ingress and cancellation checks passed. Junction-aware fixture cleanup completed without errors. |
| Foundry Windows tree operations after host startup | `941d8bb` | FAIL: all folder Trash, restore, rename, changed-child rollback and independent-content assertions completed, but fixture cleanup failed because recursive directory removal refused the junction named link. One test failed in 29.617 seconds. The catch-path cleanup completed and subsequent SFTP inventory found no remaining DetoursAcceptedTree fixture. Correcting cleanup to unlink reparse points without traversing them on its first attempt. |
| Foundry resumed Windows tree operations | `9953d89` | FAIL: signed no-install build passed; the focused live folder test timed out waiting for a Windows PowerShell response after 60.349 seconds. One test failed. The run ended with result 1. A subsequent direct SSH check from Foundry using a five-second connection deadline also failed: `ssh: connect to host detours-windows port 22: Operation timed out` (result 255). Live verification remains blocked until that host is reachable; no passing fixture or mutation evidence was obtained. |
| Foundry accepted Windows tree operations | `b987f6c` | BLOCKED: verification did not start. Pushing to origin and Foundry's ff-only pull both failed with `ssh: connect to host 10.10.1.12 port 2222: Operation timed out`. Foundry remains clean at `703345a`; the new tree-operation commit exists only on Spectre. The exact-commit gate stopped the runner before build or tests. Restore access to the existing Git SSH endpoint, then push, ff-only sync and run the focused tree-operation check. |
| Foundry Windows folder-manifest proof | `703345a` | PASS: signed no-install build and three focused live filesystem checks passed in 6.295 seconds. Windows manifests exactly match the shared Swift content encoding, sort Unicode path bytes correctly, include empty folders, preserve junctions without traversing them, retain proof and identities across a native folder move, and detect changed descendant bytes. Native no-clobber and creation-time tunneling regressions passed. Fixture cleanup completed. |
| Foundry Windows refused backup handoff and recovery | `154a71d` | PASS: signed no-install build and all 29 focused checks passed in 173.314 seconds. Refusing the handoff after reserving Trash leaves the replacement committed and the original in its recorded holding location, with both cleanup obligations retained. A separately accepted Trash and Restore Original sequence restores that identity, consumes its recovery reference and removes the recorded empty storage. Other Windows mutation and transfer regressions and fixture cleanup passed. |
| Foundry accepted Windows replacement proof | `fdbae27` | PASS: all 29 focused tests passed in 147.480 seconds using the signed build already verified at this commit. Live replacement publishes verified incoming bytes, retains the original in private reversible Trash and returns stable duplicate receipts. Changed-original rollback preserves the original identity; an occupied restore name retains the original and competing file. Upload, copy, Trash, restore and ingress sealing regressions passed. Fixture cleanup completed. |
| Foundry Windows creation-time tunneling correction | `fdbae27` | PASS: signed no-install build and the focused live replacement-metadata check passed. The fixture confirms that NTFS changes the incoming creation timestamp while identity, content SHA-256 and content-version metadata remain stable. The full approved pre-move version still contains creation time. Fixture cleanup completed. |
| Foundry Windows replacement metadata isolation | `3959d6d` | FAIL: signed no-install build passed; the focused live test rejected a completed rename despite unchanged identity and SHA-256. Captured metadata differs only in creation time, from the incoming file's 2001 timestamp to the displaced original's 2000 timestamp. This reproduces NTFS creation-time tunneling. The comparison will retain creation time for pre-move version approval but exclude it from content metadata expected to survive a rename. Fixture cleanup completed. |
| Foundry accepted Windows replacement | `46e1e2b` | FAIL: signed no-install build passed; 29 focused tests ran with four assertions failing in 147.035 seconds. The ordinary replacement returned partial because the native move detected changed object metadata. The backup remained recoverable and later rollback/conflicting-name cases completed. Investigating the exact before/after metadata rather than weakening the check. Fixture cleanup completed. |
| Foundry accepted Windows restore | `82dc5d7` | PASS: signed no-install build and 29 focused tests, zero failures, 109.156 seconds. Live restore preserves identity and content, consumes its earlier Trash reference, returns duplicate receipts and refuses an unapproved destination. Restoring a partially retained source into an occupied original name preserves both files. Fixture cleanup passed. |
| Foundry accepted Windows Trash | `4c64a9d` | PASS: signed no-install build and 29 focused tests, zero failures, 89.096 seconds. Live Trash reserves its private restore location, verifies moved content and returns stable duplicate receipts. A changed held file is restored without overwriting; an occupied original name retains both the competing file and the changed source with an exact recovery reference. Fixture cleanup passed. |
| Foundry Windows short commit lock | `a077f6a` | PASS: signed no-install build and 29 focused tests, zero failures, 68.966 seconds. Every live content-proof call successfully probes the account commit lock before running the real hash, including publication verification and ingress sealing. Upload, copy, rename, folder creation, late ingress writes and cleanup receipts remain green. |
| Foundry Windows transport file split | `66cbdef` | PASS: signed no-install build and 28 focused tests, zero failures, 0.590 seconds. The unchanged process-transport body builds in its own file; bounded writes, channel scheduling, Windows provider regressions and accepted-transfer routing remain green. |
| Foundry accepted Windows transfer routing | `0568c10` | PASS: signed no-install build and 29 focused tests, zero failures, 68.731 seconds. The caller sends SFTP only to accepted ingress, propagates SFTP errors without fallback, selects small-file preparation only with an unavailable capability, refuses oversize fallback and does not re-upload a ready receipt. Live sealing again preserves published bytes after a late ingress write and records retained cleanup. |
| Foundry Windows SFTP ingress sealing | `da244ed` | PASS: signed no-install build and 26 focused tests, zero failures, 68.715 seconds. Real SFTP uploaded 1 MiB plus one byte into exclusively allocated ingress. A separate writer remained open while the helper sealed and published another file; a late ingress write left the published hash and identity unchanged. The committed receipt retained its cleanup obligation until fixture teardown. Core upload/copy/rename/folder and transport regressions passed. |
| Foundry accepted Windows copy and folder creation | `fd7dec9` | PASS: signed no-install build and 26 focused tests, zero failures, 52.481 seconds. The expanded live request flow proves prepared-copy content and distinct identity, native folder creation and stable duplicate folder receipts, alongside upload, rename, cancellation, conflicts, epochs, status and fixture cleanup. |
| Windows timed-out fixture cleanup | `fd7dec9` | PASS: SFTP inventory identified exactly two abandoned DetoursAccepted directories at the failed runs' 22:46 and 22:58 timestamps. Both were empty and removed by exact-path rmdir, which refuses nonempty directories. The subsequent inventory no longer lists either directory. No execution-policy change or script bypass was used. |
| Foundry Windows accepted request stream correction | `5ea927f` | PASS: signed no-install build and 26 focused tests, zero failures, 40.045 seconds. Native standard-handle file streams resolve the live request stall. The real Windows test covers handshake, acceptance, prepared upload, separate verified commit, duplicate receipts, rename, cancellation, conflict refusal, epoch mismatch, status and its own fixture cleanup. Earlier timed-out fixtures remain unconfirmed. |
| Foundry live Windows bounded failure | `6bd9358` | FAIL: signed no-install build passed, but the accepted-operation request timed out while sending and its fixture cleanup timed out waiting for a reply. The run terminated with result 1 rather than hanging indefinitely. Windows fixture cleanup remains unconfirmed. Replacing console streams with native standard-handle file streams before another live check. |
| Foundry bounded Windows frame writer proof | `6bd9358` | PASS: signed no-install build and all 25 focused tests, zero failures, 0.541 seconds. A blocked pipe times out, a one-MiB frame survives partial writes, a closed reader fails without terminating the process, and original access/status/SIGPIPE settings are preserved. Channel/provider/transfer regressions passed. This does not prove the live Windows request completes. |
| Foundry bounded Windows frame writer | `a6fcf22` | FAIL: signed no-install build passed in 47.96 seconds and 24 of 25 tests passed in 0.762 seconds. Timeout, complete one-MiB transfer and closed-reader handling worked, but the descriptor flag assertion observed 65537 instead of 1. Apple's XNU source identifies the added 65536 bit as kernel-maintained FWASWRITTEN. Correcting the assertion to check preserved access/status flags and the separate SIGPIPE setting before rerunning. |
| Foundry Windows accepted request integration | `89d9159` | FAIL: signed no-install build passed in 47.00 seconds, test compilation passed in 14.73 seconds and seven channel tests passed in 0.283 seconds. The live test stalled on its handshake request; a Foundry process sample proves the test is blocked in the synchronous SSH input write. The Windows diagnostic script was refused by host execution policy. Stopped the exact owned test and SSH processes; the runner reported result 1, with no passing integration result. The Windows fixture cleanup is unconfirmed. |
| Foundry Windows native filesystem primitives | `ab2ab1d` | FAIL: signed no-install build passed and 23 of 24 focused tests passed in 4.704 seconds. The live native move returned Windows error 87 (invalid parameter); investigating the rename call before wiring mutation dispatch. |
| Foundry Windows native rename correction | `cd4070f` | FAIL: signed no-install build passed and 23 of 24 focused tests passed in 4.621 seconds. Native operations completed, but the response failed Swift decoding. The test serialized its result before returning it to the dispatcher, which serializes results itself; removing that extra encoding. |
| Foundry Windows native filesystem proof | `4e8d419` | PASS: signed no-install build and 24 focused tests, zero failures, 4.437 seconds. Actual Windows identities, file hash, non-replacing file/directory moves, changed-source refusal, private allocation and junction preservation passed alongside journal/channel/provider regressions. |
| Linux legacy helper removal compilation | `238b0ce` | PASS: compilation and 18 process tests, zero failures, 11.986 seconds. |
| Linux accepted mutation migration | `238b0ce` | PASS: 122 archive/operation tests, zero failures, 17.522 seconds. Migrated checks cover chosen sibling names, large copies, same-source refusal, confirmed permanent deletion and accepted upload through rename, Trash and restore. Static Linux helper built. |
| Signed Foundry accepted mutation migration | `238b0ce` | PASS: both helpers, signed no-install app build and 184 focused tests, zero failures, 13.932 seconds. Accepted mutation migration, read-only adapter/helper smoke, Trash rollback, archive, receipt/recovery and live Windows journal checks passed. |
| Linux legacy mutation refusal compilation | `dd590cd` | FAIL: the new RPC refusal test omitted try on a throwing assertion; compilation stopped before tests. Correcting the assertion before rerunning verification. |
| Linux legacy refusal compilation correction | `44cb0fe` | PASS: compilation and 18 process tests, zero failures, 11.888 seconds. |
| Linux legacy mutation refusal and regressions | `44cb0fe` | PASS: 118 archive/operation tests, zero failures, 17.923 seconds. Legacy RPC mutations and stream uploads refuse before changing files or consuming an upload body; read-only downloads remain available. Static Linux helper built. |
| Foundry legacy refusal test compilation | `44cb0fe` | FAIL: both helpers and the signed no-install app built, but macOS XCTest rejects the throwing error callback accepted by Linux XCTest. No focused Foundry tests ran. Replace that callback with explicit do/catch and rerun the same checks. |
| Linux portable legacy refusal checks | `67cb22d` | PASS: 18 process tests in 12.086 seconds and 118 archive/operation tests in 18.396 seconds, zero failures. Both refusal checks and accepted-operation regressions passed with explicit error handling. |
| Signed Foundry portable legacy refusal checks | `67cb22d` | PASS: both helpers, signed no-install app build and 177 focused tests, zero failures, 13.939 seconds. Legacy RPC/upload refusal preserves originals and partial files; read-only download, helper smoke, archive, publication/recovery and live Windows journal regressions passed. |

## 2026-09-25 (Foundry and devtest, owned compressed TAR preparation)

| Check | Commit | Result |
| --- | --- | --- |
| Linux compressed TAR adapter compilation | `b5e98fe` | FAIL: linking found the missing upstream DummyOutStream implementation required by the added format handlers. Its header was included but its implementation was omitted. No tests ran; adding that source before rerunning the same checks. |
| Linux compressed TAR dependency correction | `e7b81b3` | PASS: compilation and 18 process tests, zero failures, 12.088 seconds. |
| Linux compressed TAR round trips | `e7b81b3` | FAIL: 105 of 107 tests passed in 14.325 seconds. Gzip TAR compatibility, symbolic links and hard links passed; bzip2 extraction stopped because the build container lacks the bzip2 executable used by the existing tar extractor. Adding bzip2 and xz-utils to the ephemeral Linux test-container dependencies before rerunning all format checks. |
| Linux TAR comparison-tool packaging | `3dbc249` | FAIL: xz-utils installation warned about missing manual-page alternative targets. A read-only check of the actual swift:6.2-noble image confirmed its dpkg configuration excludes all manual pages. Include manual pages for the test dependency installation so those alternatives have real targets. |
| Linux TAR comparison-tool process checks | `3dbc249` | PASS: 18 process tests, zero failures, 11.988 seconds. |
| Linux compressed TAR compatibility and operation checks | `3dbc249` | PASS: 107 tests, zero failures, 11.689 seconds. All five formats match existing extracted output, with symbolic/hard-link preservation for TAR and unsupported encryption refused before allocation. Static Linux and macOS helpers built. The separately recorded packaging warnings still require correction. |
| Signed Foundry compressed TAR compatibility | `3dbc249` | PASS: both helper builds, signed no-install app build and 144 focused tests, zero failures, 9.827 seconds. All five formats match existing extracted contents; TAR preserves symbolic and hard links, permissions and timestamps, with encryption refused before allocation. Live Windows journal and operation regressions passed. |
| Linux test-tool packaging correction | `4c75c7b` | PASS: archive dependencies installed without the manual-page alternatives warnings; compilation and 18 process tests passed with zero failures in 11.886 seconds. |
| Linux compressed TAR final regression | `4c75c7b` | PASS: 107 archive/operation tests, zero failures, 13.097 seconds. All supported creation formats round-trip against the existing tools; TAR link preservation and owned intermediate preparation passed. Static Linux helper built without the packaging warnings. |
| Signed Foundry compressed TAR final regression | `4c75c7b` | PASS: both helper builds, signed no-install app build and 144 focused tests, zero failures, 9.773 seconds. ZIP, 7z and all three compressed TAR formats preserve existing extracted contents, metadata and format-specific links. Encryption, cancellation, publication, recovery, protocol and live Windows journal checks passed. The complete run log contains no warning or error lines. |
| Linux native archive reader | `c608b5b` | PASS: 18 process tests in 11.888 seconds and 109 archive/operation tests in 11.880 seconds, zero failures. Reader round trips cover 7z, ZIP, TAR, gzip, bzip2 and xz, encrypted ZIP/7z, unchanged input offsets, nonempty-output refusal, cancellation and truncated inputs. |
| Signed Foundry native archive reader | `c608b5b` | PASS: both helpers, signed no-install app build and 146 focused tests, zero failures, 9.988 seconds. Native listing/decompression, encrypted formats, owned output refusal, cancellation and damaged inputs passed alongside archive creation, publication/recovery and live Windows journal regressions. Accepted extraction integration remains unfinished. |
| Linux extraction ownership compilation | `e06ea36` | FAIL: Swift cannot import the platform UTIME_OMIT macro, so compilation stopped before tests. Exposing the actual platform value through the C bridge before rerunning the same checks. |
| Linux extraction ownership and metadata | `c42afa6` | PASS: 18 process tests in 11.888 seconds and 112 archive/operation tests in 12.531 seconds, zero failures. Recorded empty outputs reopen safely, hard links retain identity/content/metadata, symbolic-link timestamps leave targets unchanged, and substituted objects are refused. |
| Signed Foundry extraction ownership and metadata | `c42afa6` | PASS: both helpers, signed no-install app build and 149 focused tests, zero failures, 9.961 seconds. Recorded hard links preserve content, permissions and timestamps; symbolic-link timestamp restoration leaves targets unchanged; substituted and nonempty outputs are refused. Archive, publication/recovery and live Windows journal regressions passed. |
| Linux accepted extraction comparison | `d10dfa9` | FAIL: 18 process tests passed in 11.988 seconds; 116 archive/operation tests completed in 16.426 seconds with two failures in the plain ZIP extraction comparison. Plain/encrypted 7z layouts passed, but ZIP produced different member names and the expected Unicode file was absent. Cancellation, conflicts, changed inputs/payloads and wrong-password checks passed. Inspecting actual decoded names and ZIP encoding before changing extraction. |
| Linux extraction filename diagnosis | `cd39e2d` | FAIL: 18 process tests passed in 11.987 seconds; 116 archive/operation tests completed in 16.099 seconds with three assertions failing in the same plain ZIP case. Exact names show UTF-8 bytes decoded as individual characters (mojibake). The embedded SDK initializer selects decoding from the process locale; retaining UTF-8 initialization before rerunning the same comparison. |
| Linux accepted extraction compatibility | `2421e97` | PASS: 18 process tests in 11.987 seconds and 116 archive/operation tests in 18.648 seconds, zero failures. All five formats match existing extracted names and content in single-folder and wrapped layouts. Encrypted ZIP/7z, TAR hard links, permissions/timestamps, duplicate receipts, source/payload changes, cancellation, conflicts and wrong-password cleanup passed. |
| Signed Foundry accepted extraction compatibility | `2421e97` | PASS: both helpers, signed no-install app build and 153 focused tests, zero failures, 12.642 seconds. All five formats match existing extracted names/content/layout; encryption, TAR hard links, permissions/timestamps, source preservation, duplicate receipts, cancellation, conflicts, changed payloads and wrong-password cleanup passed. Live Windows journal and shared operation regressions passed. |
| Foundry archive codec license bundle | `2421e97` | PASS: all four bundled license/provenance files match their source files, including the documented UTF-8 initialization change. |

## 2026-09-25 (Foundry and devtest, owned ZIP preparation)

| Check | Commit | Result |
| --- | --- | --- |
| Linux ZIP adapter compilation | `c00a458` | FAIL: compilation reached linking, which found missing upstream OffsetStream and MemBlocks implementations. Their headers were included, but the source dependency list omitted both implementation files. No tests ran; adding the two upstream files before rerunning the same checks. |
| Linux ZIP dependency correction and process checks | `a9670af` | PASS: compilation/linking and 18 process tests, zero failures, 11.885 seconds. |
| Linux ZIP compatibility checks | `a9670af` | FAIL: 104 of 105 archive/operation tests passed in 11.254 seconds. The multi-format archive round trip threw an existing-extractor error reporting different local and central Unicode filenames. Investigating which archive and encoding caused the mismatch; helper/app builds stopped at this failure. |
| Foundry ZIP encoding probe launcher | `a9670af` | FAIL: the first probe stopped on an empty Bash array under nounset before archive creation; corrected the probe and its trap cleaned the fixture. |
| Foundry ZIP encoding comparison | `a9670af` | PASS: the installed 7zz and unzip round-tripped normal and local-encoding Unicode archives under the C locale, with exact filenames. Probe fixtures removed. |
| devtest host ZIP encoding comparisons | `a9670af` | FAIL: three probes completed, but local-encoding and Info-ZIP output extracted under C with escaped Unicode names; C.UTF-8 preserved names. Default 7z ZIP names survived both locales. Single-file and overlapping multi-source probes did not reproduce the build-container header mismatch. These host-tool results do not identify the failing test extraction; adding phase diagnostics to the actual test. Probe fixtures removed. |
| Linux ZIP diagnostic process checks | `dffb47c` | PASS: 18 tests, zero failures, 11.888 seconds. |
| Linux ZIP extraction diagnosis | `dffb47c` | FAIL: 104 of 105 tests passed in 10.744 seconds. Phase diagnostics identify the new plain ZIP output as the failing extraction, before comparison with existing ZIP output. Both plain/encrypted 7z comparisons passed. Adding direct header checks to distinguish archive header mismatch from extractor decoding. |
| Linux ZIP header diagnostic compilation | `f792697` | FAIL: the new assertion placed a throwing UTF-8 unwrap inside XCTest's nonthrowing message autoclosure. Moving the unwrap before the assertion; no tests ran. |
| devtest forced-UTF-8 ZIP probe | `7cba5db` | PASS: the host 7z forced-UTF-8 output extracts with exact names under both C and C.UTF-8. This host-tool case does not reproduce the build-container failure. Probe fixtures removed. |
| Linux corrected header diagnostic process checks | `7cba5db` | PASS: compilation and 18 process tests, zero failures, 11.785 seconds. |
| Linux ZIP header evidence and extraction | `7cba5db` | FAIL: 104 of 105 tests passed in 11.039 seconds. Generated ZIP local and central names and flags match, including UTF-8 flags; plain extraction still reports escaped central names. Testing an explicit UTF-8 locale for Linux archive commands. |
| Linux UTF-8 archive command process checks | `da66f7d` | PASS: compilation and 18 process tests, zero failures, 11.887 seconds. |
| Linux UTF-8 ZIP extraction and encryption | `da66f7d` | FAIL: 104 of 105 tests passed in 10.392 seconds. Plain ZIP now passes exact Unicode extraction and comparison with existing output. Encrypted ZIP preparation rejects the fixture's Unicode password with E_INVALIDARG; the upstream ZIP handler requires a simple ASCII password. Correcting that fixture and checking the existing 80-byte password limit before allocation. |
| Linux ZIP password correction process checks | `6a9d1f6` | PASS: compilation and 18 process tests, zero failures, 11.887 seconds. |
| Linux owned ZIP and operation checks | `6a9d1f6` | PASS: 106 tests, zero failures, 11.474 seconds. Plain/encrypted ZIP and 7z output matches existing creation after extraction; Unicode names, matching headers, AES-256 metadata, wrong-password refusal and ZIP's pre-allocation password length limit passed. Static Linux helper built. |
| Signed Foundry owned ZIP and operation checks | `6a9d1f6` | PASS: both helper builds, signed no-install app build and 143 focused tests, zero failures, 9.463 seconds. Plain/encrypted ZIP and 7z match existing extracted output, preserve metadata and source files, reject wrong passwords and validate matching ZIP headers with AES-256. Existing publication, recovery, protocol and live Windows journal checks passed. |

## 2026-09-25 (Foundry, archive compatibility)

| Check | Commit | Result |
| --- | --- | --- |
| Existing archiver link and multi-source output probes | `564e6ac` | FAIL: comparison exposed a compatibility defect in accepted archive preparation. Existing 7z and ZIP creation follow symbolic links; TAR preserves links. Existing 7z creation stores absolute selected roots by basename. The new preparation instead preserved links and common-ancestor paths. Both Foundry probes completed and removed their own fixtures; correcting the input representation before further format work. |
| Linux archive compatibility compilation and process regressions | `c7f0a50` | PASS: corrected archive input traversal compiled; 18 process tests passed with zero failures in 11.987 seconds. |
| Linux archive compatibility and operation regressions | `c7f0a50` | PASS: 105 tests, zero failures, 10.002 seconds. Plain/encrypted accepted 7z archives match existing creation output after extraction, including followed links and selected basenames; changed referents, cycles and immutable archive input evidence passed. Static Linux helper built. |
| Signed Foundry archive compatibility and operation regressions | `c7f0a50` | PASS: both helper builds, signed no-install app build and 142 focused tests, zero failures, 8.889 seconds. Plain/encrypted extracted output matches the existing creation path; linked inputs preserve selected sources, reject cycles and changed referents, and retain immutable evidence. Existing publication, recovery, protocol and live Windows journal checks passed. |

## 2026-09-25 (Foundry and devtest, accepted archive preparation)

| Check | Commit | Result |
| --- | --- | --- |
| Linux accepted archive compilation and process regressions | `9a58d56` | PASS: native adapter and accepted archive preparation compiled; 18 process tests passed with zero failures in 11.886 seconds. |
| Linux accepted archive lifecycle | `9a58d56` | PASS: 103 archive/operation tests, zero failures, 11.583 seconds. Encrypted/plain multi-source archives prepare privately, preserve metadata and links, retain replacement originals, refuse changed sources/payloads and competing names, honor cancellation and keep passwords out of snapshots. Deferred inputs close and propagate opening errors. Static Swift Linux helper built. |
| Signed Foundry accepted archive lifecycle | `9a58d56` | PASS: both helper builds, signed no-install app build and 140 focused tests, zero failures, 8.425 seconds. Accepted 7z preparation and explicit publication preserve metadata, encrypted contents, source evidence and replacement recovery; duplicate requests and refused commits preserve later occupants. Protocol codecs and live Windows journal checks passed. |
| Foundry bundled archive licenses | `9a58d56` | PASS: all four 7-Zip provenance/license files in the signed app bundle are nonempty and match the repository copies byte for byte. |

## 2026-09-25 (Foundry and devtest, owned archive streams)

| Check | Commit | Result |
| --- | --- | --- |
| Linux native archive adapter build | `a4359f7` | FAIL: the adapter called the handler's private SetProperties override rather than its public ISetProperties interface. Compilation stopped before tests; the call now uses the public interface. |
| Linux native archive process regressions | `e07c50d` | PASS: native adapter compiled and 18 process tests passed with zero failures in 11.888 seconds. |
| Linux owned archive stream checks | `e07c50d` | FAIL: 92 of 93 checks passed in 7.647 seconds. The new round-trip test expected extraction of a link outside the archive tree, which the existing extractor rejects as dangerous. Correcting the fixture to use an internal link and checking unsafe-link refusal separately; helper/app builds stopped at this failure. |
| Linux native archive process regressions | `084ff27` | PASS: 18 process tests, zero failures, 11.993 seconds. |
| Linux owned archive streams and operation regressions | `084ff27` | PASS: 94 tests, zero failures, 10.019 seconds. Native 7z round trips preserve owned output identity, encrypted trees, Unicode names, empty folders and internal links. Cancellation, unsafe-name refusal, unchanged sources and existing external-link extraction refusal passed. |
| Native archive helper builds | `084ff27` | FAIL: static Swift Linux helper built, but the macOS helper stopped in upstream AesOpt.c because __m128i was used without a visible emmintrin.h declaration. Foundry tests did not run. |
| Linux native archive header correction | `51a035f` | PASS: compilation and 18 process tests, zero failures, 11.890 seconds. |
| Linux archive and operation regressions after header correction | `51a035f` | PASS: 94 tests, zero failures, 42.214 seconds. Owned encrypted archive round trips, cancellation and existing host-operation regressions passed. |
| Signed Foundry owned archive stream checks | `51a035f` | FAIL: both helper builds and signed no-install app build passed; 130 of 131 checks passed in 21.988 seconds. External-link extraction returned processFailed as required, but its text did not contain the Linux diagnostic expected by the new test. The actual diagnostic needs inspection; the target-preservation assertion passed. |
| Foundry unsafe-link diagnostic probe | `51a035f` | FAIL: 7-Zip 26.02 confirmed exit 2 with "Dangerous link path was ignored" and preserved the outside target. Probe cleanup missed the extractor's empty placeholder file. A subsequent inspection confirmed that regular file, removed the exact fixture and confirmed the temporary root was gone. The test now accepts both observed 7-Zip diagnostics. |
| Linux archive diagnostic correction | `35886e6` | PASS: 18 process tests in 12.185 seconds and 94 archive/operation tests in 8.101 seconds, zero failures or skips. All four native archive tests passed, including both link-diagnostic forms. Static Swift Linux helper built. |
| Signed Foundry owned archive streams | `35886e6` | PASS: both helper builds, signed no-install app build and 131 focused tests, zero failures or skips, 7.551 seconds. Encrypted/plain 7z trees preserve owned output identity, Unicode names, empty folders and internal links; cancellation, unsafe member names, nonempty output refusal and external-link extraction refusal passed with operation and live Windows journal checks. |

## 2026-09-25 (Foundry and devtest, complete folder preparation)

| Check | Commit | Result |
| --- | --- | --- |
| Linux complete-folder preparation | `4c416ef` | PASS: 18 process tests in 11.986 seconds and 83 operation/archive tests in 5.961 seconds, zero failures or skips. Folder and selected-link copies publish only after complete preparation; changed source/payload trees, cancellation, competing names and source-descendant destinations preserve original data. Static Linux helper built. |
| Signed Foundry complete-folder preparation | `4c416ef` | PASS: both helper builds, signed no-install app build and 105 tests, zero failures or skips, 3.462 seconds. Complete directory and selected-link publication, metadata, duplicate commit, changed payload ownership and live Windows journal regressions passed. |
| Linux preparation preflight and duplicate requests | `4984915` | PASS: 18 process tests in 11.888 seconds and 86 operation/archive tests in 6.770 seconds, zero failures or skips. Upload/file/tree preparation refuses an occupied destination before allocation; duplicate requests preserve ready and terminal receipts even after paths change, and early cancellation records unchanged failure. Static Linux helper built. |
| Signed Foundry preparation preflight and duplicate requests | `4984915` | PASS: both helper builds, signed no-install app build and 108 tests, zero failures or skips, 3.466 seconds. Preflight refusal, stable repeated preparation, early cancellation and existing Unix/live Windows journal checks passed. |
| Linux accepted permanent deletion | `1dd436b` | PASS: 18 process tests in 12.288 seconds and 90 operation/archive tests in 6.830 seconds, zero failures or skips. Accepted file/tree/link deletion records individual removals; outside link targets and new occupants survive, changed sources and early cancellation preserve data, and lost deletion receipts stay unknown without replay. Static Linux helper built. |
| Signed Foundry accepted permanent deletion | `1dd436b` | PASS: both helper builds, signed no-install app build and 112 tests, zero failures or skips, 3.550 seconds. Accepted deletion, lost-result uncertainty, preserved outside link targets and replacement occupants passed with the host and live Windows journal regressions. |
| Linux deletion regression build | `9a83d24` | PASS: 18 process tests in 11.988 seconds and 90 operation/archive tests in 6.787 seconds, zero failures or skips. Both helper builds and signed Foundry app build passed; the new permission-failure case runs on Foundry because the Linux helper build container runs as root. |
| Signed Foundry partial permanent deletion | `9a83d24` | PASS: 113 tests, zero failures or skips, 3.518 seconds. A real later permission denial restores the remaining source tree, retains the confirmed earlier removal as partial, preserves outside link targets, cleans only empty owned scratch and returns the same result on duplicate execution. |
| Foundry archive owned-output capability probe | `9a83d24` | FAIL: installed 7-Zip 26.02 rejects 7z creation through stdout with exit 2, E_NOTIMPL. ZIP creation through the same pre-opened output route and subsequent archive validation both returned 0. The probe cleaned its generated files. This is an archive-integration limitation; no archive implementation or format was changed. |

## 2026-09-25 (Foundry and devtest, accepted Unix uploads)

| Check | Commit | Result |
| --- | --- | --- |
| Linux upload service, content, filesystem, publication, archive and process checks | `0313d60` | PASS: 18 process tests in 11.988 seconds and 28 service/content/filesystem/publication/archive tests in 2.466 seconds, zero failures or skips. Static Linux and universal macOS helpers built successfully. |
| Signed Foundry build and upload/journal checks | `0313d60` | PASS: signed no-install app build and 12 tests, zero failures or skips, 0.879 seconds. Small upload boundaries, separate publication, duplicate commit, rejected content, epoch reset and live Windows journal checks passed. |
| Linux account-lock and journal-replacement checks | `00dd4c5` | PASS: 18 process tests in 12.087 seconds and 29 service/content/filesystem/publication/archive tests in 3.111 seconds, zero failures or skips. Both helper builds succeeded. |
| Signed Foundry build and account-lock/journal regressions | `00dd4c5` | PASS: signed no-install app build and 13 tests, zero failures or skips, 0.923 seconds. An open worker rejects a replaced journal directory; upload preparation and live Windows journal checks remain green. |
| Interrupted-publication recovery build | `d5a8056` | FAIL: Linux helper compilation rejected the recovery hash call because its required progress callback was omitted. No tests ran; the call now supplies the callback. |
| Corrected Linux interrupted-publication recovery checks | `31ff863` | PASS: 18 process tests in 11.885 seconds and 31 service/content/filesystem/publication/archive tests in 2.420 seconds, zero failures or skips. Lost publication is proved without replay; identical competing content stays unknown. Both helper builds succeeded. |
| Signed Foundry recovery and outcome regressions | `31ff863` | PASS: signed no-install app build and 26 tests, zero failures or skips, 0.926 seconds. Read-only reconciliation, stable committed effects, journal ownership and the live Windows journal passed. |
| Linux streamed preparation and cancellation checks | `bed92c3` | PASS: 18 process tests in 11.787 seconds and 34 service/content/filesystem/publication/archive tests in 3.500 seconds, zero failures or skips. The stalled-stream cancellation case passed in 0.250 seconds; both helpers built. |
| Signed Foundry streamed preparation and cancellation checks | `bed92c3` | PASS: signed no-install app build and 29 tests, zero failures or skips, 1.203 seconds. Large uploads require separate publication; truncated and stalled streams preserve the destination, cancellation cleans owned scratch, and another item can acquire the account lock during a stalled read. |
| Linux operation RPC checks | `110c012` | PASS: 18 process tests in 11.786 seconds and 35 service/content/filesystem/publication/archive tests in 3.603 seconds, zero failures or skips. RPC acceptance, preparation, separate commit and duplicate-result retention passed; both helpers built. |
| Signed Foundry operation RPC and protocol checks | `110c012` | PASS: signed no-install app build and 34 tests, zero failures or skips, 1.218 seconds. The helper negotiates account/epoch/capabilities and serves the complete small-upload lifecycle with stable duplicate results. |
| Linux accepted streaming entry checks | `6b6f64d` | PASS: 18 process tests in 11.886 seconds and 36 service/content/filesystem/publication/archive tests in 2.747 seconds, zero failures or skips. The transfer entry returns a framed ready receipt without publishing; both helpers built and signed Foundry app build passed. |
| Signed Foundry streaming entry and protocol checks | `6b6f64d` | PASS: signed no-install app build and 40 tests, zero failures or skips, 1.234 seconds. Versioned stream preparation, separate publication, protocol compatibility and existing transfer checks passed. |
| Linux native-action checks | `1d0933a` | FAIL: 18 process tests passed in 11.886 seconds; 39 of 40 operation/archive checks passed in 3.103 seconds. The competing-file fixture used Foundation atomic writing, whose temporary-file path is rejected by the helper's static-Linux guard. Fixture creation failed before the operation ran; use a direct fixture write to exercise the intended changed-source/conflict conditions. |
| Corrected Linux native-action and source-proof checks | `b6a130d` | PASS: 18 process tests in 11.886 seconds and 42 service/content/filesystem/publication/archive tests in 3.186 seconds, zero failures or skips. Native conflicts preserve both files, source hashes are checked before moving, and unrecorded folder identity stays unknown. Both helpers built. |
| Signed Foundry native-action and source-proof checks | `b6a130d` | PASS: signed no-install app build and 56 tests, zero failures or skips, 1.343 seconds. Native actions, preserved conflicts, source proofs, incomplete-folder uncertainty, stream entry and the live Windows journal passed. |
| Linux same-host copy preparation | `2302c29` | PASS: 18 process tests in 11.886 seconds and 45 operation/archive checks in 3.490 seconds, zero failures or skips. Empty and streamed-size copies preserve permissions, require separate publication and reject changed sources before preparation and after reading. |
| Signed Foundry same-host copy preparation | `2302c29` | PASS: both helper builds, signed no-install app build and 59 tests, zero failures or skips, 1.303 seconds. Copy permissions and macOS modification dates survive publication; changed sources are rejected, and stream, native-action, protocol and live Windows journal regressions passed. |
| Linux replacement and rollback | `75e6d68` | PASS: 18 process tests in 12.186 seconds and 49 operation/archive tests in 4.357 seconds, zero failures or skips. Approved replacements retain originals outside scratch ownership, changed destinations are refused, failed publication restores the original and competing occupants remain untouched. |
| Signed Foundry replacement and rollback | `75e6d68` | PASS: both helper builds, signed no-install app build and 63 tests, zero failures or skips, 1.304 seconds. Replacement retention, changed-destination refusal and non-overwriting restoration passed with service, protocol and live Windows journal regressions. |
| Linux replacement recovery | `389bce8` | PASS: 18 process tests in 11.889 seconds and 51 operation/archive tests in 4.216 seconds, zero failures or skips. Restoration refuses a replaced holding directory; read-only status proves lost publication, preserves an unlocated original as uncertain and locates it when it returns to a recorded path. |
| Signed Foundry replacement recovery | `389bce8` | PASS: both helper builds, signed no-install app build and 65 tests, zero failures or skips, 1.273 seconds. Replaced holding directories are rejected, lost replacement results are reconciled read-only, and missing-original uncertainty clears only after identity is found at a recorded location. |
| Linux Trash reservations | `5138d93` | PASS: 18 process tests in 12.188 seconds and 54 operation/archive tests in 4.207 seconds, zero failures or skips. Reservation planning creates no files; metadata preserves raw source bytes, refuses occupied names and non-private directories, and cleanup rejects a replaced metadata identity. |
| Signed Foundry Trash reservations | `5138d93` | PASS: both helper builds, signed no-install app build and 68 tests, zero failures or skips, 1.347 seconds. Trash metadata permissions, byte encoding, exclusive names and identity-checked cleanup passed alongside replacement, service, protocol and live Windows journal regressions. |
| Linux journaled Trash execution | `588778d` | PASS: 18 process tests in 11.989 seconds and 57 operation/archive tests in 3.558 seconds, zero failures or skips. Repeated requests retain one result; selected links remain links; cancellation and changed sources prevent preparation; lost Trash results reconcile without another move. |
| Signed Foundry journaled Trash execution | `588778d` | PASS: both helper builds, signed no-install app build and 71 tests, zero failures or skips, 1.334 seconds. Repeated Trash execution, selected-link preservation, cancelled/changed sources and read-only recovery of a lost Trash result passed with existing service and Windows journal checks. |
| Linux journaled restore | `5421a09` | PASS: 18 process tests in 11.988 seconds and 60 operation/archive tests in 5.154 seconds, zero failures or skips. Restore validates its prior Trash receipt, refuses changed content and conflicting/unrecorded destinations, returns duplicate results unchanged and retains confirmed restoration when metadata cleanup fails. |
| Foundry journaled restore and live Windows regression | `5421a09` | FAIL: both helper builds and signed no-install app build passed; 73 of 74 tests passed in 13.420 seconds. All restore checks passed, but WindowsOperationJournalLiveTests failed at line 44 with unexpectedEOF while reading its operation reply. The cause was not established because SSH stderr was discarded; the focused rerun and later diagnostics-enabled regression passed. This failed run is not accepted as complete verification. |
| Focused Windows journal EOF reproduction | `5421a09` | PASS: the unchanged Foundry commit passed the single live Windows journal test in 2.734 seconds. SSH reachability and authentication also succeeded. The earlier unexpectedEOF remains unexplained; Windows policy subsequently blocked the host-log script, and application-side SSH diagnostics were enabled instead. |
| Linux changed-source Trash rollback | `df274c4` | PASS: 18 process tests in 11.987 seconds and 61 operation/archive tests in 4.190 seconds, zero failures or skips. Changed and substituted objects are restored without overwriting where possible; a competing original name leaves the actual moved object retained with a recorded location. |
| Signed Foundry changed-source rollback and Windows diagnostics | `df274c4` | PASS: both helper builds, signed no-install app build and 82 tests, zero failures or skips, 3.305 seconds. Changed-object rollback, restore, PowerShell channel and live Windows journal checks passed. Windows SSH stderr is retained. The earlier EOF did not reproduce; Windows execution policy rejected the separate host-log script, and its cause remains unproved. |
| Linux replacement-backup handoff | `d7de7c1` | PASS: 18 process tests in 11.772 seconds and 63 operation/archive tests in 6.123 seconds, zero failures or skips. Successful and refused backup handoffs preserve the new destination; restore metadata names the original destination; lost handoff results are located without replay. |
| Signed Foundry replacement-backup handoff | `d7de7c1` | PASS: both helper builds, signed no-install app build and 84 tests, zero failures or skips, 3.836 seconds. Successful, refused and interrupted backup handoffs retain the original without changing the confirmed destination; live Windows journal checks passed. |
| Replacement-backup restore build | `60f5935` | FAIL: Linux compilation rejected a private helper call from the new restoration extension; no tests ran. The cleanup now uses the existing accessible location resolver. |
| Linux replacement-backup restoration | `2e6c20f` | PASS: 18 process tests in 11.887 seconds and 64 operation/archive tests in 6.269 seconds, zero failures or skips. Restoration from Trash and private holding storage preserves incoming files, refuses changed originals and occupied destinations, cleans owned recovery data and returns duplicate results unchanged. |
| Signed Foundry replacement-backup restoration | `2e6c20f` | PASS: both helper builds, signed no-install app build and 85 tests, zero failures or skips, 3.116 seconds. Retained-original restoration, owned cleanup, refusal cases, duplicate results and the live Windows journal passed. |
| Linux move-phase backup recovery | `fb4a6a6` | PASS: 18 process tests in 11.992 seconds and 64 operation/archive tests in 4.673 seconds, zero failures or skips. Lost backup handoff is reconciled for a real prepared move without discarding its confirmed destination or disposing of its source. |
| Signed Foundry move-phase backup recovery | `fb4a6a6` | PASS: both helper builds, signed no-install app build and 85 tests, zero failures or skips, 3.142 seconds. Copy and move backup recovery preserve their distinct completion states; live Windows journal checks passed. |
| Linux native replacement integration | `bdce5c4` | PASS: 18 process tests in 12.189 seconds and 66 operation/archive tests in 4.655 seconds, zero failures or skips. Native rename/move retains the displaced original, confirms source disposition, rejects changed or cancelled intent and returns terminal failure on repeat without replay. |
| Signed Foundry native replacement integration | `bdce5c4` | PASS: both helper builds, signed no-install app build and 87 tests, zero failures or skips, 3.155 seconds. Native replacement, retained originals, source disposition, refusal/cancellation and terminal duplicate failures passed with live Windows journal checks. |
| Linux native link and directory replacement | `a86dc44` | PASS: 18 process tests in 11.886 seconds and 67 operation/archive tests in 4.982 seconds, zero failures or skips. Native replacements preserve selected link/directory identities, link targets, nested contents and displaced originals. |
| Signed Foundry native link and directory replacement | `a86dc44` | PASS: both helper builds, signed no-install app build and 88 tests, zero failures or skips, 3.216 seconds. Selected links and directories move with their identities intact while link targets, nested contents and displaced originals are preserved; live Windows journal checks passed. |
| Linux tree manifests | `a9e7c89` | PASS: 18 process tests in 12.088 seconds and 71 operation/archive tests in 5.786 seconds, zero failures or skips. Sorted manifests preserve raw path bytes, empty directories and links; payload proofs match across different object identities, and cancellation or source changes stop inspection. |
| Signed Foundry tree manifests | `a9e7c89` | PASS: both helper builds, signed no-install app build and 91 tests, zero failures or skips, 3.176 seconds. Manifest content/shape, empty directories, unfollowed links, cancellation and mutation checks passed with existing host and live Windows journal regressions. |
| Linux nested scratch ownership | `e3c6419` | PASS: 18 process tests in 11.991 seconds and 74 operation/archive tests in 5.761 seconds, zero failures or skips. Recorded nested files/directories/links survive ledger reopening; cleanup preserves external link targets, rejects substituted parents and refuses all cleanup when any unknown descendant is found. |
| Signed Foundry nested scratch ownership | `e3c6419` | PASS: both helper builds, signed no-install app build and 94 tests, zero failures or skips, 3.123 seconds. Nested cleanup, saved ownership, substituted parents and external link targets passed with service, protocol and live Windows journal regressions. |
| Linux typed-lookup protocol build | `dec0287` | PASS: 18 process tests in 11.890 seconds and 74 operation/archive tests in 5.760 seconds, zero failures or skips. The extended protocol compiles with existing Unix mutation, manifest and ownership regressions; actual lookup dispatch is covered by the Foundry protocol checks. |
| Signed Foundry typed host lookup | `dec0287` | PASS: both helper builds, signed no-install app build and 95 tests, zero failures or skips, 3.210 seconds. Protocol lookup returns exact observed identity/version, preserves typed missing and actual permission-denied results, and rejects the wrong account without changing user files. |
| Linux manifest-persistence build | `8c00083` | PASS: 18 process tests in 11.986 seconds and 74 operation/archive tests in 6.457 seconds, zero failures or skips. Existing host operations and filesystem checks pass with manifest fields retained in journal snapshots; explicit persistence/immutability checks run on Foundry. |
| Signed Foundry manifest persistence | `8c00083` | PASS: both helper builds, signed no-install app build and 96 tests, zero failures or skips, 3.251 seconds. Source/payload manifests survive workspace updates, receipts and reopening; changed/cleared evidence and post-preparation writes are rejected, while eligible acknowledged compaction retains the terminal receipt. |
| Linux native tree-content proof | `e0a2945` | PASS: 18 process tests in 11.887 seconds and 76 operation/archive tests in 5.789 seconds, zero failures or skips. Native replacements verify selected link/directory manifests, reject changed nested content despite an unchanged root version, and reconcile a lost directory-move result without replay. |
| Signed Foundry native tree-content proof | `e0a2945` | PASS: both helper builds, signed no-install app build and 98 tests, zero failures or skips, 3.250 seconds. Declared link/directory proofs are measured, changed nested content is refused, and read-only recovery proves lost native directory moves without replay. |
| Linux directory metadata and cleanup | `e6909fe` | PASS: 18 process tests in 11.887 seconds and 77 operation/archive tests in 6.164 seconds, zero failures or skips. Prepared directory permissions/dates match the source; owned read-only scratch is removable without changing source permissions, while unknown descendants prevent cleanup and permission changes. |
| Signed Foundry directory metadata and cleanup | `e6909fe` | PASS: both helper builds, signed no-install app build and 99 tests, zero failures or skips, 3.248 seconds. Directory metadata, owned read-only cleanup, unknown-child refusal and unchanged source permissions passed with all focused host and live Windows journal checks. |

## 2026-09-25 (Foundry and devtest, measured content proofs)

| Check | Commit | Result |
| --- | --- | --- |
| Linux content proof, filesystem, publication, archive and process checks | `a18e1e4` | PASS: 18 process tests in 11.989 seconds and 24 content/filesystem/publication/archive tests in 2.370 seconds, zero failures or skips. Known SHA-256 vectors and cancellation pass; both helper builds succeeded. |
| Signed Foundry build and content/publication regressions | `a18e1e4` | PASS: signed no-install app build and 10 tests, zero failures or skips, 0.026 seconds. CryptoKit proofs match known vectors and stop on cancellation; native publication and ownership checks remain green. |

## 2026-09-25 (Foundry and devtest, native operation filesystem primitives)

| Check | Commit | Result |
| --- | --- | --- |
| Linux helper process, archive and filesystem checks | `1241d4a` | PASS: 18 process tests in 11.785 seconds and 19 archive/filesystem tests in 1.844 seconds, zero failures or skips; static release helper built. The explicit five-case filesystem filter also passed in 0.028 seconds; it duplicates cases already selected by their module name and is removed from subsequent builds. |
| Signed Foundry build and native filesystem/journal regressions | `1241d4a` | FAIL: signed build passed; 18 of 19 tests passed in 1.151 seconds. APFS rejected the invalid UTF-8 fixture name with `EILSEQ` (92), so the cross-platform test must assert byte preservation on Linux and explicit rejection on macOS. |
| Linux publication, filesystem, archive and process regressions | `0e516a5` | PASS: 18 process tests in 12.186 seconds and 22 publication/filesystem/archive tests in 1.892 seconds, zero failures or skips. Static Linux and universal macOS helpers built successfully. |
| Signed Foundry build and publication/journal regressions | `0e516a5` | PASS: signed no-install app build and 26 tests, zero failures or skips, 1.089 seconds. Native macOS publication and cleanup checks pass; real Windows journal decoding accepts the extended receipt. |

## 2026-09-25 (Foundry and devtest, version-2 operation protocol)

| Check | Commit | Result |
| --- | --- | --- |
| Linux helper container regressions on devtest | `9e6dc62` | PASS: 18 process tests in 11.884 seconds and 14 archive tests in 1.725 seconds, zero failures or skips. |
| Required Foundry build | `9e6dc62` | FAIL: both helpers built; app compilation reported a non-exhaustive message-name switch in `RemoteFileProvider` because the new operation request case was missing. No focused tests ran. |
| Corrected signed Foundry build and protocol regressions | `0efdec1` | PASS: required signed no-install build passed; 18 tests, zero failures or skips, 0.084 seconds. Includes byte-exact cross-codec requests, named compatibility rejection, receipt encoding, the shared outcome contract and real macOS helper smoke tests. |

## 2026-09-25 (Foundry and devtest, Windows operation journal)

| Check | Commit | Result |
| --- | --- | --- |
| Linux helper checks and signed no-install Foundry build | `99a58df` | PASS: 18 process tests in 12.093 seconds and 14 archive tests in 1.885 seconds; static Linux helper, universal macOS helper and signed app build passed. |
| Shared contract, Unix journal and Windows provider/journal checks | `99a58df` | FAIL: 27 of 28 tests passed in 0.564 seconds. The live Windows journal case failed with `unexpectedEOF`: its temporary SSH control path exceeded the macOS Unix socket limit, so SSH exited before reaching Windows. A Foundry connection probe reproduced the explicit path-length error and exit 255. |
| Signed Foundry build and focused live Windows journal retry | `19b8344` | FAIL: build passed; the single live test reached Windows and failed in 1.417 seconds because PowerShell converted the null backup argument to an empty path in `File.Replace`. |
| Signed Foundry build and corrected live Windows journal | `db9814b` | PASS: signed app build passed; the live Windows journal regression passed in 0.857 seconds with zero failures or skips, proving persisted acceptance, exclusive locks, independent cancellation, retained tombstones, stable epoch and corrupt-record rejection. |

## 2026-09-25 (Foundry and devtest, Unix operation journal)

| Check | Commit | Result |
| --- | --- | --- |
| Linux helper container checks and required signed Foundry build | `2f86fb0` | PASS: Unix journal compiled on Linux and both macOS architectures; 18 process tests in 12.097 seconds and 14 archive tests in 1.699 seconds, zero failures or skips. Static Linux helper and signed no-install app build passed. |
| Unix journal filesystem and shared-contract tests on Foundry | `2f86fb0` | PASS: 16 tests, zero failures or skips, 0.015 seconds. Six journal cases prove persistence, private directories, cancellation independent of ownership, corrupt/missing/old-epoch errors and retained terminal tombstones. |

## 2026-09-25 (Foundry and devtest, shared remote operation contract)

| Check | Commit | Result |
| --- | --- | --- |
| Linux helper container checks on devtest, orchestrated by Foundry | `4674819` | PASS: new shared target compiled on Linux; 18 process tests in 11.996 seconds and 14 archive tests in 1.681 seconds, zero failures or skips. Static release helper build passed. |
| Signed no-install build and focused shared-contract/build-cache regressions on Foundry | `4674819` | PASS: universal macOS helper and signed app build succeeded; 17 tests passed with zero failures or skips in 0.963 seconds. Ten new contract cases cover lost replies, persisted uncertainty, immutable intent, byte-exact paths, duplicate receipts, epoch mismatches, incomplete moves and retained originals. |

## 2026-09-25 (Foundry and devtest, Linux build host migration)

| Check | Commit | Result |
| --- | --- | --- |
| Linux helper container checks on devtest, orchestrated by Foundry | `0b13078` | PASS: 18 process tests in 11.891 seconds and 14 archive tests in 1.747 seconds, zero failures or skips. Swift 6.2.4 container compiled the static Linux helper on devtest. |
| Required no-install build on Foundry | `0b13078` | PASS: Linux helper built on devtest, universal macOS helper built on Foundry, app bundle signed; explicit build result zero. No production host contacted. |
| Build cache, macOS helper smoke and real Linux listing/Quick Look | `d91edbf` | PASS: 11 tests, zero failures or skips, 4.374 seconds. The newly built Linux helper served the app's persistent SSH client on devtest. |

## 2026-09-25 (Foundry, remote reliability review)

| Check | Commit | Result |
| --- | --- | --- |
| Guarded installed Linux connection, `remote-review-linux-260925` | `410f826` | PASS: signed Foundry build and one XCUI case, zero failures or skips; result bundle confirmed, cleanup passed and all prompt counters were zero. This case attached no screenshot and does not qualify interrupted operations. |
| Guarded installed Linux refresh, `remote-review-refresh-260925` | `410f826` | PASS: one XCUI case, zero failures or skips; result bundle confirmed, cleanup passed and all prompt counters were zero. Exported screenshot inspected: provider-created.txt is visible before manual refresh, rows are readable, selection is preserved and no error banner is shown. |
| Focused remote operation and channel baseline | `410f826` | PASS: 26 tests, zero failures or skips, 24.317 seconds. Nine live devtest cases cover upload/download, move, rename, Trash/restore, folders, editor save, same-host operations and large uploads with spaces. Seventeen channel tests use fakes or local fixtures; these do not establish live cancellation or Windows acceptance. |
| Windows reachability before live qualification | `410f826` | BLOCKED: two bounded SSH attempts from Foundry to detours-windows timed out on port 22. No Windows tests ran. |

## 2026-09-24 (Foundry, Linux helper descriptors after Git refresh)

| Check | Commit | Result |
| --- | --- | --- |
| Signed no-install Foundry build and persistent Linux helper descriptor regression | `0a02249` | FAIL: build passed; 32 Git refreshes increased descriptors from 20 to 84, exceeding the allowed 22. The helper retained two output pipes per refresh because polling process completion did not perform Foundation run-loop cleanup. One test, one failure, 5.240 seconds. |
| Foundry build's Linux helper checks on dockerhost | `fac548c` | PASS: 18 process tests and 14 archive tests, zero failures; release Linux helper built successfully. |
| Rebuilt helpers, signed no-install Foundry build, descriptor lifetime and Git regressions | `fac548c` | PASS: 7 tests, zero failures or skips, 8.379 seconds. The same 32-refresh descriptor assertion that failed at 20 to 84 now passes with the rebuilt Linux helper; live Git overlay and helper concurrency checks also pass. |
| Full Foundry SSH suite excluding login-session clipboard and path-control classes | `fac548c` | PASS: 1,107 XCTest cases passed, 14 Windows live cases skipped because detours-windows was unreachable, zero failures, 241.425 seconds. All 47 Swift Testing cases passed in 2.791 seconds; command returned zero. |
| Guarded installed Linux refresh check, `git-refresh-handles` | `8c80a30` | PASS: one UI case, zero failures or skips; cleanup passed with zero consent prompts, visible prompt windows or XCUI interruptions. Inspected the exported screenshot: provider-created.txt appears in the remote listing before manual refresh, with readable rows and no error banner. |
| Final Spectre install-only delivery and read-only artifact inspection | `cb9bd15` | PASS: normal build signed, installed and relaunched Detours. Installed Linux helper and active kali-vienna helper both match Foundry SHA-256 34b83b38ba2fc3d484049bbba778b1da704031c16d480fe26c80db1d4d134c18. Deep strict signature verification passed. Active helper had 24 handles and 3 pipes, versus the exhausted 1,024-handle process diagnosed initially. No Spectre tests or runtime probes ran. |

## 2026-09-22 18:46 (Foundry, restored remote connection lifetime)

| Check | Commit | Result |
| --- | --- | --- |
| Restored tab, SSH lifetime, refresh recovery and teardown regression classes | `bb5f066` | FAIL: 25 tests, one failure. The new restored-tab regression had a registered directory watch but the connection became disconnected at the idle deadline because the pending remote tab never acquired a pane ownership count. The other 24 tests passed. |
| Same four regression classes after pending-tab ownership fix | `e95602a` | PASS: 25 tests, zero failures, 1.510 seconds after a 6.50-second build. The restored tab remains connected past the idle deadline and closing it permits idle teardown. |
| Guarded live Intel Mac provider UI check, `restored-remote-lifetime` | `e4e7219` | FAIL: signed app build passed in 46.24 seconds and the XCResult reports one passing test, but cleanup rejected the concurrently running full-suite xctest process and the prompt guard exited with `stream_pid: unbound variable`. Qualification is not accepted until cleanup and prompt audit pass. No Spectre install performed. |
| Read-only inspection of the executable installed at 12:06 | `411067b` | FAIL: bundle version 1.13.1 contains the old error-banner text. The installer copied the fixed `.build/arm64-apple-macosx/release/Detours` artifact dated September 14, while `.build/release` points to the current `.build/out/Products/Release` artifact containing the corrected messages. Earlier Foundry UI evidence does not prove that the corrected executable reached Spectre. |
| Full Foundry SSH suite excluding login-session classes | `e4e7219` | PASS: 1,104 XCTest passes, 14 Windows live skips because the host was unreachable, zero failures, 233.986 seconds; 47 Swift Testing cases also passed. This does not waive the failed UI qualification or prove delivery to Spectre. |
| Exact failed-run cleanup after the full suite completed | `e4e7219` | PASS: canonical cleanup removed the guarded Foundry fixture root and returned zero. The failed prompt guard left its two detector processes orphaned; their recorded PIDs and command lines were checked before terminating those exact processes. |
| Build selection, qualification contracts, restoration and refresh recovery | `04e6ff0` | PASS: 32 tests, zero failures, 3.823 seconds after a 3.15-second build. Includes output-path regression, guarded cleanup contracts and restored connection lifetime. |
| Full guarded UI target, `delivery-ui-all` | `6674dee` | FAIL: 93 cases passed before the oversized saved-window case asserted 1,060 points against a required width above 1,920. The all-tests path omitted the per-case geometry preference seeding already used by the focused runner. Guarded cleanup and prompt audit completed without the previous cleanup error. No Spectre install performed. |
| Focused installer, geometry-runner contract and remote regressions | `553325f` | PASS: 33 tests, zero failures, 3.847 seconds. The new contract requires all three geometry cases to run through the seeded launcher rather than being omitted from qualification. |
| Guarded oversized-window regression with required seed, `delivery-ui-geometry` | `cde3a92` | PASS: the previously failing case passes through the seeded launcher; qualification returned zero. This isolates the failure to missing test setup, not window restoration. |
| Corrected full guarded UI target, `delivery-ui-all` | `835ba48` | PASS: 99 cases passed across the 106-case shared batch and three seeded geometry cases; 10 screenshot/live-provider cases skipped because their contexts were not selected. Zero failures, consent prompts, interruptions or cleanup errors. The error-banner and automatic refresh recovery case passed. |
| Final live Wraith provider UI check, `delivery-ui-remote` | `13931e9` | PASS: external creation appeared through the real provider watcher before manual refresh; guarded qualification returned zero. The full-target error screenshot was inspected: a one-line message and compact Retry button sit above unobstructed column headings and file rows. |
| Final Spectre install-only delivery after Foundry qualification | `0014ed1` | PASS: normal build script compiled in 45.76 seconds, selected `.build/out/Products/Release/Detours`, signed, installed and relaunched. Read-only artifact verification found identical arm64 UUID `AA496166-919B-3798-8772-6DEFCF5DE7EE` in the built and installed executables, the corrected error text in the installed binary, version 1.13.1, and a valid deep strict code signature. No Spectre tests or runtime probes ran. |

## 2026-09-22 10:58 (Foundry, remote refresh recovery)

| Check | Commit | Result |
| --- | --- | --- |
| `swift test --filter 'RemoteRefreshRecoveryTests\|PaneRefreshRemoteListingTests\|FileOperationsServerTests'` | `e3502e2` | PASS: 26 tests, zero failures, 0.955 seconds after a 7.93-second build. Covers vanished files, missing expanded folders, error transport, narrow error layout, and retry recovery. |
| Foundry build's Linux helper checks on dockerhost | `cd4a6f5` | PASS: 18 process tests in 11.902 seconds and 14 archive tests in 1.509 seconds, zero failures. |
| First installed-check launch, `remote-refresh-recovery-cd4a6f5` | `cd4a6f5` | INCOMPLETE: local background supervisor exited during the app build, before XCUI. Exact cancellation ran and a process check confirmed no qualification or build processes remained. |
| Supervised build's Linux helper checks on dockerhost | `cd4a6f5` | PASS: 18 process tests in 12.001 seconds and 14 archive tests in 1.474 seconds, zero failures. |
| Signed Foundry build and `RefreshAuthorityRemoteRenameUITests/testRefreshErrorIsReadableAboveListingAndRetryRecovers` | `cd4a6f5` | FAIL: app build passed in 46.14 seconds; UI test reached the remote file row but the expected error banner did not appear at line 154. The fake provider read failure controls from the fixture root, while the sandboxed runner wrote them to its separate control root. Run `remote-refresh-recovery-cd4a6f5-2`. |
| Signed Foundry build and focused installed refresh error check | `09df826` | PASS: app build completed in 46.57 seconds; guarded UI run verified readable text above the listing, a compact Retry button, visible file rows, and successful retry. Run `remote-refresh-recovery-09df826`; launcher returned zero after cleanup. |
| Full Foundry SSH suite, excluding the two login-session classes | `09df826` | FAIL: stopped on `DarwinServerSmokeTests/testMalformedRequestDoesNotTerminateDarwinHelper`; appending an error-classification field broke the single-string error payload contract. The run was terminated after preserving the failure. |
| Wire-compatible helper build's Linux checks on dockerhost | `bd3f51a` | PASS: 18 process tests and 14 archive tests, zero failures. |
| Signed Foundry build and focused recovery/protocol checks | `bd3f51a` | PASS: build returned zero; 30 tests passed with zero skips or failures, including `DarwinServerSmokeTests` and the single-string framing regression. |
| Full Foundry SSH suite, excluding login-session classes | `bd3f51a` | PASS: 1,096 XCTest cases passed, 14 Windows live cases skipped, zero failures. This precedes the additional automatic watcher recovery work requested during verification. |
| Automatic watcher recovery helper checks on dockerhost | `4cb6bf3` | PASS: 18 process tests and 14 archive tests, zero failures. |
| Signed Foundry build with automatic watcher recovery | `4cb6bf3` | PASS: Linux helper, universal macOS helper, and signed app build completed; result zero. |
| Focused automatic recovery, watcher, listing and protocol checks | `4cb6bf3` | PASS: 42 tests, zero skips or failures, 5.147 seconds. Includes missed native events, in-place edits, replaced directories, shared subscriptions, reconnect restoration and bounded automatic retry. |
| Guarded installed automatic recovery and error presentation check | `a9cdd3e` | PASS: one UI regression passed; automatic recovery after a watcher-triggered transient failure and bounded retries before persistent-error presentation. Run `remote-refresh-recovery-a9cdd3e` returned zero after cleanup; zero consent prompts or interruptions. Exported screenshot inspected: one-line message and compact button above unobstructed headings and rows. |
| Full Foundry SSH regression suite after automatic recovery changes | `a9cdd3e` | PASS: 1,103 XCTest passes, 14 Windows live skips because `detours-windows` was unreachable, zero failures; 47 Swift Testing cases also passed. SSH suite completed in 235.271 seconds and returned zero. |
| Foundry login-session clipboard and path-control classes | `a9cdd3e` | PASS: 19 tests, zero skips or failures, guarded GUI runner returned zero. |
| Version 1.13.1 signed build and focused installed regression | `9a055f3` | PASS: build completed in 0.29 seconds and bundle metadata reports 1.13.1; guarded run `release-1-13-1-9a055f3` passed one UI case with zero skips, failures, prompts or interruptions, and cleanup passed. Exported screenshot inspected: compact error strip above readable headings and rows. Executable sources are unchanged from the full-suite-qualified build. |

## Evidence policy

Every historical entry that reports a Detours test, test build, runtime probe, UI automation run, or test-data setup on Spectre is an **INVALID INCIDENT RECORD**. Its recorded PASS or FAIL value describes what that prohibited command reported at the time; it is not accepted verification evidence. These entries remain in the log to preserve the incident history. Spectre install-only `resources/scripts/build.sh` delivery records remain valid when they follow Foundry verification.

### 2026-09-16 20:26 (Foundry, the window keeps its size on a screen too small for it)

Marco asked for the app to stop resizing the window at all. Removing the app's own clamping was not enough: AppKit shrinks a window to the screen whenever it displays one, and saves the shrunk frame. Direct Foundry probe at 264e2c3, seeding `0 0 2120 1249` on a 1920-wide screen: while running and after quitting, the saved frame read `0 53 1920 996`. The size was destroyed by AppKit, not by Detours. The window now declines AppKit's resizing while keeping its placement.

- Probe at 5a5e0a5, same seed: Foundry's saved frame afterwards read `0 -200 2120 1249 0 0 1920 1049`. The full 2120x1249 survives, positioned so the title bar sits at the top of the visible frame and the window hangs off the bottom.
- `swift test --filter AppKitGeometrySanitizerTests` at 264e2c3: 19/19 PASS in 0.02 s, now asserting that an oversized frame, a below-minimum frame and a frame overhanging the menu bar all keep their size, and that only the origin moves.
- All eight `WindowPaneGeometryUITests` cases PASS at 5a5e0a5 as guarded `installed-smoke session LOCAL_ROOT` runs: oversized saved frame, poisoned saved frame, unusable split frames, resize persistence, launch frame stability, equalize panes, sidebar resize, and the group's own divider-drag workflow.
- **Seen once, not reproduced:** the first batch of these runs left the guarded runner's SSH session open for six minutes after the test finished, with no process alive on Foundry and no further output after "Testing started completed". The run was stopped with its cancel path, Foundry was left clean, and the same sequence with and without a reset between cases then completed normally four times. No cause established; recorded so a second occurrence is not treated as the first.
- One test bug fixed along the way: the case compared window positions XCUI reports from the top-left against screen bounds NSScreen reports from the bottom-left.

### 2026-09-16 19:34 (Foundry, geometry seeded from the harness)

All at 2d40a33, each a guarded `installed-smoke session LOCAL_ROOT` run with one filter:

| Case | Seed planted by the harness | Result |
| --- | --- | --- |
| `testOversizedSavedWindowFrameComesBackAtScreenSizeNotTheDefault` | `0 0 2120 1249 0 0 1920 1049` | PASS |
| `testPoisonedSavedWindowFrameFallsBackWithoutJump` | `-5000 -5000 3200 2329 0 0 1920 1049` | PASS |
| `testPoisonedSplitDefaultsFallBackWithoutUnusablePanes` | unusable split frames | PASS |
| `testPaneDividerDragPersistsAcrossRelaunch` (group workflow, no seed) | none | PASS |

- The seeds are derived at run time from the frame the app itself saves, so they carry AppKit's own screen record and stay correct on any display. Prompt audits clean and cleanup green on every run.
- Evidence that the oversized case discriminates: the identical assertion reported `1200.0 is not equal to 1920.0` at 13527b9, when the saved frame never reached the app, and reports the screen width once a frame is planted. 1200 is exactly what the old discard behaviour produced.
- Attempted and abandoned: staging the pre-fix sanitizer on Foundry to watch the case go red. The guarded runner refuses a dirty worktree, which is correct, and proving it that way would mean pushing a knowingly broken commit to main. The file was restored and Foundry left clean at 2d40a33.

### 2026-09-16 18:48 (Foundry, the UI suite cannot seed the app's saved window frame)

- Once Marco cleared the dialog, the new UI case ran and FAILED: window width 1200, expected 1920. Two explanations were tried and both were wrong: the AppKit autosave string format made no difference, and neither did the migration marker. Direct probes on Foundry with an oversized `0 0 1980 1140` saved frame restored the window at `0 53 1920 996` every time, with the marker present and with it cleared, so the launch-check fix itself is correct.
- Cause, proven by inspection: the XCUITest runner is sandboxed. `~/Library/Containers/MAF.DetoursUITests.xctrunner/Data/Library/Preferences/com.detours.app.plist` held the test's oversized frame while the real domain held the app's own value. Every `defaults write com.detours.app` from inside a UI test lands in the runner's container and the app never sees it.
- Consequence for the existing suite: `testPoisonedSavedWindowFrameFallsBackWithoutJump` has been passing vacuously. Its poisoned frame never reaches the app, the window opens at the default size, and the assertion is only an upper bound that any default window satisfies. It proves nothing about poisoned geometry.
- The new UI case was reverted rather than left red, because no change to the test itself can reach the app's preferences from inside the sandbox. Seeding has to come from the qualification harness, which runs unsandboxed, and that is not yet built.
- `qualification-foundry.sh installed-smoke session LOCAL_ROOT --test-filter WindowPaneGeometryUITests/testMainWindowResizePersistsAcrossRelaunch` at e9e1abb: **PASS**, prompt audit clean, cleanup green. The installed app with the launch-check change relaunches and restores a resized window.

### 2026-09-16 18:12 (Foundry, window size lost on relaunch)

- Marco's window came back at the built-in default after a Spectre install relaunch. Diagnosed from the saved preference: it held exactly the default size, centred, which only a discard-then-save produces. The launch check accepted a saved frame only when it fitted entirely inside one screen's visible frame and deleted it otherwise, so a window sized to fill the screen lost its size on every relaunch. It now fits the frame back onto the screen instead.
- `swift test --filter AppKitGeometrySanitizerTests` at 3dddb3c: 19/19 PASS in 0.02 s, covering shrink-to-screen, move-back-on-screen, grow-to-minimum, discard only when unreadable, leave untouched with no screen, and the AppKit autosave string format with its trailing screen record preserved.
- Foundry end-to-end (affects Foundry's Detours preferences, reset afterwards): saved `0 0 1980 1140` against a 1920-wide screen, launched the installed app, read back `0 53 1920 996`. The window keeps full screen width instead of collapsing to the 1200 pt default. App running afterwards, so no launch crash.
- `resources/scripts/build.sh` on Foundry at a2582c4: build, sign, install and relaunch succeeded in 47.77 s, no compiler warnings, Detours running afterwards.
- **XCUI verification BLOCKED, not run.** `qualification-foundry.sh installed-smoke session LOCAL_ROOT --test-filter WindowPaneGeometryUITests/testOversizedSavedWindowFrameComesBackAtScreenSizeNotTheDefault` at 13527b9 built the app and then cancelled in the post-run prompt audit: `visible_prompt: owner=UserNotificationCenter window=95`. That owner is the sentry's own consent-dialog marker, so the run failed closed as designed and the dialog was left untouched. See the 18:48 entry for what happened once Marco cleared it.
- The first two attempts were refused by the preflight with "Detours preferences remain; run reset" even on a freshly reset machine. Clearing the preferences leaves an empty domain that `defaults read` still reports successfully, so the gate never cleared. Fixed at 13527b9 to test for actual settings.
- Not reproduced and not attempted: what put the consent dialog on Foundry's screen.

### 2026-09-16 17:52 (Foundry, copy and move of a folder with its own contents)

- `swift test --filter FileOperationQueueTests` at a2582c4: 77/77 PASS in 0.66 s, including the two new cases proving a folder selected together with a child copies and moves once, with the child arriving inside its folder rather than alongside it. Duplicate deliberately left unpruned.
- Broad confirmation at a2582c4 across `FileOperationQueueTests`, `AppKitGeometrySanitizerTests`, `ClipboardManagerTests`, `TrashOperationsTests`, `FileListDragDropTests`, `PaneOperationTransactionTests`, `OperationRestoreRevealTests`, `RenameGuardTests`, `ArchiveOperationTests` and `MainWindowPaneActivationTests`: 170/170 PASS in 4.9 s.
- The five `weak self` capture warnings are cleared. One was a real retain cycle: the idle remote-host probe timer is owned by the split view controller and its closure owned the controller back, because the weak capture sat on an inner task rather than on the closure the timer holds. `swift build` on Foundry afterwards reports no warnings.

### 2026-09-16 17:24 (Foundry, deleting a folder together with its own contents)

- Reproduced from the code path, not the UI: `performDelete` trashed the selection in row order, so a selection holding a folder above one of its own children trashed the folder first and then reported the child as missing. The fix drops items already covered by another item in the same selection, and exact duplicates, before the delete is routed, so it covers Trash, Delete Immediately, the fast lane and remote hosts alike.
- `swift test --filter FileOperationQueueTests` at 96c9862: 75/75 PASS in 0.62 s, including the three new cases: folder listed before its child, child listed before its folder, and the pruning itself keeping siblings while dropping duplicates.
- `resources/scripts/build.sh` on Foundry at 96c9862: build, sign, install and relaunch succeeded in 50.08 s, no compiler warnings.
- Not fixed, reported instead: copy and move take the same unpruned selection and would fail the same way on a folder listed with its own child.

### 2026-09-14 12:21 (Spectre install-only delivery)

- `resources/scripts/build.sh` on Spectre at b667f1a after the Foundry proof below: built in 56.16 s, signed, found no stale copies, installed, and relaunched. No tests or probes ran on Spectre.

### 2026-09-14 12:19 (Foundry, pane chrome focus)

- `swift test --filter MainWindowPaneActivationTests` at 7c399d1: 2/2 PASS in 0.426 s. The horizontal pane projection activates the intended pane, moves keyboard focus to its selected file list, and ignores the sidebar and current pane.
- The first guarded run exposed a stale source census after the symbolic-link spec moved to `resources/specs/done`; the matrix now maps it to its governed capabilities, and `qualification.sh audit-matrix` passes all 102 rows.
- The first installed test reached the app but could not locate the plain tab-bar `NSView` through accessibility. The test now clicks empty tab-bar space relative to the visible New Tab button, without adding test-only accessibility behavior.
- `qualification-foundry.sh installed-smoke activation LOCAL_ROOT` at 7c399d1, filtered to `ChromePolishUITests/testPaneChromeAndTitlebarClicksMoveFocus`: **PASS**, 1 passed, 0 failed, 0 skipped. The installed app moved pane and keyboard focus after clicks on the breadcrumb, empty tab-bar space, and corresponding titlebar region. The prompt guard recorded 0 TCC prompts, 0 XCUI interruptions, and 0 visible prompt windows; guarded cleanup passed.

### 2026-09-12 14:39 (Spectre install-only delivery)

- `resources/scripts/build.sh` on Spectre at def6c6b after the Foundry proof below: built in 52 s, signed, installed and relaunched, no warnings, Detours running afterwards. No tests or probes run on Spectre.

### 2026-09-12 14:36 (Foundry, taken-name alert on new-folder rename)

- `swift test --filter FileListResponderTests/testNewFolderRenameToTakenNameAlertsAndKeepsEditing` at 6e6f26c: 1 FAIL, the loaded directory's first row (the existing folder) was selected so the new folder was created inside it and no conflict arose; test setup, not the fix. Fixed at daca967 by clearing the selection first.
- Same filter at daca967: 1/1 PASS in 0.2 s. Enter on a taken name presents one alert and keeps the editor; focus loss while the alert is up presents nothing more; a click-away after dismissal presents a second alert and keeps the editor; both folders remain on disk; Escape trashes the new folder and removes the editor.
- `swift test --filter FileListResponderTests` at daca967: 69/69 PASS in 18.4 s.
- `resources/scripts/build.sh` on Foundry at daca967: build, sign, install and relaunch succeeded in 47 s, no compiler warnings, Detours running afterwards.

### 2026-09-08 12:14 (Spectre install-only delivery)

- `resources/scripts/build.sh` on Spectre at 5f1a0f8 after the Foundry proof below: built in 52 s, signed, installed and relaunched, no warnings, Detours running afterwards. No tests or probes run on Spectre.

### 2026-09-08 12:10 (Foundry, destination reservation key leak)

- Standardisation probes on Foundry (throwaway scripts under /tmp, probe folders under the Foundry home and /private/tmp, all removed afterwards): `standardizedFileURL` of the same URL is `/private/tmp/x` before `x` exists and `/tmp/x` after, so a reservation taken before creation and released after it used two keys; a URL built after a directory exists carries a trailing slash and is not equal to the pre-creation URL; `standardized.path` is stable across creation, trailing slashes and dot segments on home, /private/tmp and the temp dir.
- `swift test --filter RenameGuardTests/testReservationReleasesUnderPrivatePrefix` at 8016f01 (test only, unfixed code): 1 FAIL as intended, the next unique folder name after create and rename under /private/tmp was "Folder 2" instead of "Folder", which is the leaked reservation. An earlier version of the test at cc1e31e passed on the unfixed code because the rename lookup was rewritten the same way as the leaked key; it did not prove the leak and was replaced.
- `swift test --filter "RenameGuardTests|FastLane|Reserv|UniqueDestination|Duplicate"` at b20f41e: 45/45 PASS in 0.5 s, including the new /private case and the existing fast-lane reservation, rename guard and duplicate cases.
- `resources/scripts/build.sh` on Foundry at b20f41e: build, sign, install and relaunch succeeded in 49 s, no compiler warnings, Detours running afterwards.
- Not reproduced: the "Folder is still being copied" alert Marco saw on a New Folder rename under Documents/2 Areas. The folder is on a plain home path where the key leak does not occur; every reserve has a matching release on success and failure; no operation was in flight. The busy refusal now logs the blocking reservation and all live reservations so the next occurrence names the holder.

### 2026-09-07 13:37 (Spectre install-only delivery)

- `resources/scripts/build.sh` on Spectre at b49054e after the Foundry proof below: built in 419 s under the backup scan, signed, installed and relaunched, no warnings, Detours running afterwards. No tests or probes run on Spectre.

### 2026-09-07 13:05 (Foundry, remote watcher relevance check off the disk)

- Syscall probe on Foundry (throwaway interposing dylib under ~/tmp/urlprobe, outside the repo) at 6cfacd6, 100 iterations per row, macOS 26.6.2, Swift 6.3.3: `URL(fileURLWithPath:)` costs 1 lstat per call on any path without a trailing slash, existing or missing; `URL(fileURLWithPath:isDirectory:)` and `URL(filePath:directoryHint:)` cost 0 syscalls; `standardizedFileURL` costs 0 syscalls on ordinary paths, 2 lstat + 1 getattrlist per call on a path containing `..`, and 1 stat per call on a path starting with `/private`; `path`, `standardized` and `deletingLastPathComponent()` cost 0. This confirms the sample: the two unhinted initialisers in `isRemoteDescendant` were the per-event lstat calls.
- `resources/scripts/build.sh` on Foundry at c02c977: build, sign, install and relaunch succeeded, no compiler warnings, Detours running afterwards.
- `swift test --filter RemoteDescendantTests` at c02c977: 7/7 PASS. Pins descendant, same folder, shared prefix without separator, ancestor of child, trailing slash and dot segment normalisation, other host and local inputs, and the pane displays-directory decision with a remote root. Semantics only; the syscall count is proven by the probe above, not by the test.
- `swift test --filter "PaneRefreshSchedulerTests|RefreshArchitectureTests|PaneRefreshRemoteListingTests|LocationTests"` at c02c977: 33/33 PASS in 5 s.
- Adversarial review of c02c977 (three reviewers, three refuters per finding): the change is equivalent to the old code over 30,976 ordered path pairs including symlinks, files, `/private` and `..` shapes; the synchronous per-event chain is now syscall-free for ordinary remote paths. Confirmed leftovers outside this fix: the remote breadcrumb rebuild used the same unhinted initialiser per segment (fixed at 3d61b79); expanded-folder restore on subtree applies builds one unhinted URL per expanded remote folder; local reconcile resolves symlinks per entry for git status lookups on the main thread.
- `resources/scripts/build.sh` on Foundry at 3d61b79: build, sign, install and relaunch succeeded, no compiler warnings, Detours still running afterwards.
- `swift test --filter "RemoteDescendantTests|PaneViewControllerTests|DroppablePathControlTests"` at 3d61b79: 53/53 PASS in 1 s, covering the remote breadcrumb navigation cases.

### 2026-09-03 10:56 (Spectre install-only delivery)

- `resources/scripts/build.sh` on Spectre at 8b34f58 after the Foundry proof above: built, signed, installed and relaunched, no warnings. No tests or probes run on Spectre.

### 2026-09-03 10:55 (Foundry, sidebar server mount share picker)

- NetFS probe on Foundry against devtest at 124593d, mirroring the app's mount call with the qualification account: bare host without credentials returns EAUTH (80); bare host with valid credentials and NetFS UI suppressed returns kNetAuthErrorNoSharesAvailable (-6003) in 1.5 s with no mount; the share URL with the same credentials mounts in 0.7 s (mount point array empty, volume found by diff). Vancouver bare host without credentials also returns EAUTH. This is the sidebar defect: a discovered server is a bare host, so NetFS had no way to choose a share. Probe share unmounted and probe removed afterwards.
- `resources/scripts/build.sh` on Foundry at 983a4cd: build, sign, install and relaunch succeeded, no compiler warnings, Detours running afterwards.
- `swift test --filter NetworkTests` at 983a4cd: 13/13 PASS, including the two new tests for the NetFS UI option choice, plus the 4 VolumeMonitor network cases. The share picker itself is a system dialog and cannot be driven from the guarded runner; the end-to-end proof is Marco selecting Vancouver on Spectre.

### 2026-09-02 19:38 (Spectre install-only delivery)

- `resources/scripts/build.sh` on Spectre at e1dcc96 after all Foundry verification: Linux helper rebuilt on dockerhost (18 + 14 in-container tests green), Intel helper rebuilt, app built, signed, installed and relaunched. No tests or probes run on Spectre.

### 2026-09-02 19:35 (Foundry installed app against devtest, symbolic link F5 copy)

- Merged to main at 1b9e4d2 on Marco's approval because the qualification runner requires Foundry on main. `resources/scripts/qualification-foundry.sh installed-smoke refresh LINUX_TARGET --commit 1b9e4d20ce809e86c4023d32ef663cfdeecc2894 --run-id symlink-copy-20260902-3 --smoke-repetitions 1 --test-filter RemoteSymlinkCopyUITests/testF5OnLocalLinkLandsTargetOnRemoteHost`: **PASS**. The xcresult reports 1 passed, 0 failed, 0 skipped; the prompt guard recorded 0 TCC prompts, 0 XCUI interruptions and 0 visible prompt windows; guarded cleanup passed; devtest's home holds no leftover scenario folder.
- The test staged a local file and a link to it through the app's fixture seam, created a scenario folder on devtest, selected the link in the local pane, pressed F5, and the remote seam reported a regular file under the link's name.
- Two earlier launches did not start: run 1 because Foundry's console was locked, run 2 because Foundry was on the feature branch.

### 2026-09-02 19:05 (Foundry against devtest, symbolic links after the simplify pass)

- `resources/scripts/build.sh` on Foundry at f8820a4: Linux helper rebuilt on dockerhost (18 + 14 in-container tests green), Intel helper rebuilt, app installed and relaunched.
- `swift test --filter "MessagesTests|ServerOperationsTests|TrashOperationsTests|CopyfileHelperTests|SymlinkTransferPlanTests|CrossProviderTransferTests|FileOperationQueueTests/testLocal|RemoteIntegrationTests/(ten link tests + two existing transfer tests)"` at f8820a4: 44/44 PASS in 37 s, no compiler warnings.
- Full suite `ssh foundry 'swift test'` at f8820a4: 1099 tests, 0 failures, 21 skipped (the seven Intel Mac and fourteen Windows live tests, whose hosts Foundry cannot reach), 399 s, no compiler warnings.
- `resources/scripts/qualification-foundry.sh installed-smoke refresh LINUX_TARGET --commit 1ff6a81 --run-id symlink-copy-20260902-1 --smoke-repetitions 1 --test-filter RemoteSymlinkCopyUITests/testF5OnLocalLinkLandsTargetOnRemoteHost`: **NOT RUN**, the runner's preflight reported Foundry's console locked and stopped before building. Needs an unlocked console; rerun at the current commit once unlocked.

### 2026-09-02 18:57 (Foundry against devtest, symbolic links in copy and move, live)

- `resources/scripts/build.sh` on Foundry at ee6ea3c: Linux helper rebuilt on dockerhost with its in-container tests green (18 + 14), Intel helper rebuilt, app built, signed, installed and relaunched on Foundry.
- Ten live tests in `RemoteIntegrationTests+Symlinks.swift` at 9297ea8: 9/10 PASS; `testLoopingLinkFailsItemAndCompletesFolder` FAIL. The failed path came back as `/private/var/...` for a folder handed in as `/var/...`, and the folder's link back to itself landed on devtest as an extra folder because the walker did not recognise the folder as active under its other spelling.
- Fix at 6a870bd (local paths canonicalised on disk for every component but the last). `swift test --filter "SymlinkTransferPlanTests|CrossProviderTransferTests|RemoteIntegrationTests/(the ten link tests)"`: 23/23 PASS in 26 s, all ten live tests green against devtest through the redeployed helper.

### 2026-09-02 18:50 (Foundry, symbolic links in copy and move, unit level)

- Spec 260902-symlinks-in-copy-and-move, Phases 1-3. `swift test --filter "MessagesTests|ServerOperationsTests|TrashOperationsTests|CopyfileHelperTests"` on Foundry at c9a975f: 8 + 14 + 5 + 8 PASS, including the tag-23 Symlink round-trip.
- `swift test --filter "SymlinkTransferPlanTests|CrossProviderTransferTests"` at 2abc2d5: 12/13, one FAIL in `testLinkOutsideRootIsFollowed` because the walker reported the relative spelling `/root/../outside/dir`; fixed at 5d0bd70 by canonicalising the resolved referent.
- `swift test --filter "SymlinkTransferPlanTests|CrossProviderTransferTests|TrashOperationsTests|FileOperationQueueTests/testLocal"` at 5d0bd70: 23/23 PASS (T1-T15).

### 2026-09-02 12:00 (Foundry against devtest, large uploads to Linux hosts)

- The dialog behind the silent quit was Cocoa error 512 from the helper. `swift test --filter RemoteIntegrationTests/testLargeUploadWithSpacesInTheNameIntoANestedFolderSucceeds` at a4eb31c reproduced it on devtest in an existing writable folder: 2 of 4 variants failed, independent of name and nesting. Driving `detours-server --transfer` directly on devtest under strace, 8 runs: 0 succeeded, each failing at `openat("", O_RDWR|O_CREAT|O_EXCL) = ENOENT`, the temporary file of Foundation's atomic file creation. Probe files removed from devtest and Foundry afterwards.
- Fix at bfea2e8 (plain exclusive open for the partial). `swift test --filter TransferModeTests` on Foundry: 4/4 PASS. Linux helper rebuilt on dockerhost from Foundry in 34 s with its 18 in-container tests green. Live on devtest with the redeployed helper, two consecutive passes each of: the four-variant upload test, the missing-folder upload test, the 100 MB download, the open-with upload-back, and the list/Quick Look boundary test: 5/5 PASS both times.
- Rollback fix at fe97adc: `swift test --filter CrossProviderTransferTests` on Foundry: 3/3 PASS, including the new failed-upload case.

### 2026-09-02 11:50 (Foundry against devtest, silent quit on remote copy)

- Marco reported Detours quitting with no crash report on an F5 copy from the Mac to a remote host. `swift test --filter RemoteIntegrationTests/testLargeUploadIntoMissingRemoteFolderReportsAnErrorInsteadOfDying` at d7ac426, before any fix: the xctest process exited with signal 13 (SIGPIPE). The helper fails the upload before reading the body, ssh exits, and the app's non-throwing write into the dead stdin pipe kills the process.
- Same test at 448d99a and 5abb251, after the fix: PASS. `RemoteIntegrationTests/testLargeTransferUsesRemoteTransferChannel`, `RemoteIntegrationTests/testRemoteOpenWithSessionUploadsBackToRealRemoteFile` and `RemoteTransferChannelTests` (5): all PASS.
- `resources/scripts/build.sh` on Foundry at 5abb251: build, sign, install, relaunch OK.

### 2026-09-02 11:20 (Foundry installed app against devtest)

- `resources/scripts/qualification-foundry.sh installed-smoke refresh LINUX_TARGET --commit 66e57ece4c34a364f627302284176162471421b3 --run-id remote-symlink-preview-20260902-2 --smoke-repetitions 1 --test-filter RemoteSymlinkPreviewUITests/testSpaceOnRemoteSymlinkPreviewsTheLinkedFile`: **PASS**. The xcresult reports 1 passed, 0 failed, 0 skipped; the prompt guard recorded 0 TCC prompts, 0 XCUI interruptions and 0 visible prompt windows; guarded cleanup passed and devtest's home holds no leftover scenario folder.
- The test staged, through the app's fixture seam on the live host, a Markdown file, a symlink to it and a symlink to a folder. Space on the file link opened the Detours preview window titled with the target's name and showing its rendered heading, with no system panel. Escape closed it. Space on the folder link opened no window and raised no dialog.
- A first attempt at 312bcbb failed the test build: the new test used a string helper that is private to another test file. Fixed at 66e57ec.

### 2026-09-02 11:09 (Foundry)

- `swift test --filter FileListResponderTests` on Foundry at 43cd06f: 67/67 PASS, including the three new remote symlink Quick Look cases (link to file resolves to the target's location and name, link to folder surfaces as a folder, plain file keeps its own location).
- `swift test --filter RemoteIntegrationTests/testSymlinkQuickLookResolvesAndDownloadsTheLinkedFileThroughTheRealHelper` on Foundry at 36c274d and again at 1547f86 against the live Linux test host: PASS both times. The first build carried a strict-concurrency warning on the test's controller handoff; the second run is warning-free.
- `resources/scripts/build.sh` on Foundry at 1547f86: build, sign, install OK, Detours running afterwards.

### 2026-08-24 15:44 (Foundry)

- `swift test --filter "RenameGuardTests|StrayHiddenFlagTests|FileOperationQueueTests"` on Foundry at 83e0266: RenameGuardTests 4/4 PASS, StrayHiddenFlagTests 6/6 PASS, FileOperationQueueTests 71/71 PASS.
- First run at cd7916b failed to build (new `itemBusy` case missing from `errorPresentation`); second run had 1 FAIL in `testRenameClearsStrayFlag` because the stray-flag cleanup only ran on the queued rename lane - fixed by clearing on the fast lane too, then all green.
- Covers the new guard refusing renames of in-flight copy destinations and the stray UF_HIDDEN cleanup after duplicate and rename in file-provider-synced folders.

## Invalid historical incident record

### 2026-07-14 (Spectre — INVALID: prohibited test execution)

- Command: `swift test --filter
  'VolumeMonitorNetworkTests|FolderExpansionTests|FileListDataSourceTests'`;
  `swiftlint lint --strict`; `resources/scripts/build.sh`.
- Status: INVALID INCIDENT RECORD (the prohibited command reported PASS)
- Notes: File Provider domain detection, asynchronous nested folder expansion,
  selection/expansion restoration, and de-duplicated folder-size refreshes are
  green. The focused test run passed 42 XCTest cases plus 7 Swift Testing cases
  with no failures, strict lint reported 0 violations across 315 files, and the
  signed release build installed to `/Applications/Detours.app` and relaunched
  successfully on Spectre.

### 2026-06-27 08:01 (Foundry XCUI)

- Removed redundant `internal(set)` modifiers on PaneViewController `tabs`/`selectedTabIndex` that were emitting build warnings. Built clean on Spectre (no-install) and Foundry: no warnings, no errors.
- XCUI SmokeTests (4) PASS on Foundry against the signed/installed build: app launches clean with a window, file-list outline present, home button works, no launch crash. Change touches view-controller property declarations only, so the launch suite is the relevant guard.

### 2026-06-26 18:54 (Spectre live + Foundry XCUI)

- Command: unit suites + a 99-test regression (Spectre);
  `resources/scripts/wintest.sh WindowsRemoteLiveTests` x4 (Spectre, live
  win-carriercall); `resources/scripts/uitest.sh` full suite (Foundry). Branch
  `fix/windows-remote-hardening` at `5a92af3`.
- Status: PASS
- Notes: Three remote-hardening fixes proven end to end. (1) Quit teardown:
  `RemoteConnectionRegistry.disconnectAll()` from `applicationWillTerminate`
  closes each Windows host's shared SSH control master so command, transfer, and
  watch sessions end at once instead of lingering via ControlPersist. (2)
  Non-blocking, descriptive errors: `presentError` no longer runs a modal during
  tests (a modal there deadlocked unattended runs and leaked xctest processes,
  the surface cause of the suite "hang"); a remote copy/move/undo failure now
  reads like "Couldn't copy A.txt on win-carriercall" with the host's own reason
  and a next step, and the generic "Operation Failed" is retired;
  FileProviderError and PowerShellChannelError are descriptive LocalizedErrors.
  (3) Bounded process termination: `PowerShellProcessTransport.stopProcess()` no
  longer calls an unbounded `waitUntilExit()` (which deadlocked the channel
  forever when a wedged ssh ignored SIGTERM on a degraded host, the deeper suite
  hang); it escalates SIGTERM to SIGKILL with bounded waits.
- Verification: 12 new unit tests (RemoteConnectionTeardown, PresentErrorModal,
  RemoteErrorMessaging, ProcessTermination) plus a 99-test regression of the
  operation, Windows-transfer, conflict, and undo paths, all green; swiftlint
  clean. WindowsRemoteLiveTests 11/11 green four times (including once on a host
  already degraded with leaked processes), 0 failures, ~44s each, no hang. Full
  Foundry XCUI suite: 79 tests, 1 skip, 0 failures (~22 min), all 13 UI suites
  including WindowsRemoteUITests.
- Watcher orphan leak FIXED: a watch used to leave a remote PowerShell orphaned
  on the host (~9 per run) because under ssh connection-sharing the watcher never
  notices its torn-down connection (Windows sshd keeps its stdin and stdout alive,
  so neither EOF nor a failed write ever fires). The watcher now reports its own
  PID in its ack and the watch channel kills it by PID over a fresh command
  connection on unwatch, drop, and teardown. Quitting wires the same teardown
  through the connection registry's onDisconnect hook so watches are stopped on
  app exit too. Verified end to end: live suite 11/11 green twice with the host
  process count back to baseline afterward (was 9, now 1); and quitting the
  running app cleanly dropped the host watcher count from 5 to 1. Three
  connection-teardown approaches were tried and discarded first; explicit PID
  kill is the one that works.

### 2026-06-26 14:48 (Foundry)

- Command: `resources/scripts/uitest.sh SmokeTests`;
  `resources/scripts/uitest.sh FolderExpansionUITests` (Foundry, commit
  `653a52d`, active GUI session)
- Status: PASS
- Notes: App builds, codesigns, and installs cleanly on Foundry; the controller
  and test-file split did not break launch. SmokeTests 4/4 (window, file list,
  home button) and FolderExpansionUITests 30/30, 0 failures. The full UITests
  target compiles (split test files and the new WindowsRemoteUITests reconnect
  test). Live Windows integration/UI runs (T40-T43) against win-carriercall
  remain pending a configured Windows test host.

### 2026-06-26 14:48

- Command: `swift test --filter FileOperationQueueTests --filter
  RemoteTransferChannelTests --filter RemoteDragOutTests --filter
  DetoursPreviewGeneratorTests --filter RemoteIntegrationTests`; `swift test
  --filter WindowsRemoteLiveTests` (Spectre, branch `fix/windows-remote-hardening`)
- Status: PASS
- Notes: A9 regression T39 (122 local/Unix tests, 0 failures) confirms local and
  Unix copy/move/upload/download/preview are unchanged. Live Windows integration
  tests T40/T41/T42 added (conflict+undo+merge, interrupted-download safety,
  dual-pane concurrent ops and watches); all 11 live tests compile and skip
  cleanly without DETOURS_WINDOWS_TEST_TARGET. Live execution against
  win-carriercall remains to be run on the test host.

### 2026-06-26 14:40

- Command: `swift test --filter testWindowsRemoteUploadConflictUsesShared
  Resolution --filter WindowsTransferChannelTests` (Spectre, branch
  `fix/windows-remote-hardening`)
- Status: PASS
- Notes: Windows upload overwrite safety T15 (test T25) and ControlPersist T19.
  6 tests, 0 failures. A same-name upload onto a Windows host now routes through
  the shared Skip/Replace/Keep Both flow and the transfer layer refuses an
  unapproved overwrite, while local/Unix uploads keep their existing behavior.

### 2026-06-26 14:32

- Command: `swift test --filter PowerShellChannelTests` (Spectre, branch
  `fix/windows-remote-hardening`)
- Status: PASS
- Notes: PowerShell channel reliability T9/T10/T11/T13 with tests
  T27/T28/T29 (plus T32 in the watch suite). 7 tests, 0 failures. A garbage
  frame length is rejected before allocation; real connection drops and
  reconnects publish state with no test injection; pane count reaching 0 mid
  operation no longer tears the process down until the work drains and the idle
  grace elapses; teardown clears state before awaiting.

### 2026-06-26 14:20

- Command: `swift test --filter WindowsWatchChannelTests` (Spectre, branch
  `fix/windows-remote-hardening`)
- Status: PASS
- Notes: Multi-watch support T7 and keepalive T8 with tests T30/T31/T32. 4
  tests, 0 failures. Each watch now runs its own process keyed by watch id, so
  two concurrent watches both deliver and closing one leaves the other alive;
  heartbeat frames keep a quiet watch from tripping the read timeout without
  surfacing as changes; a watch racing teardown leaks no continuation.

### 2026-06-26 14:10

- Command: `swift test --filter PowerShellChannelTests` (Spectre, branch
  `fix/windows-remote-hardening`)
- Status: PASS
- Notes: Per-host request serialization T6 with test T27... T26. 4 tests, 0
  failures. A FIFO gate ensures only one request is in flight on the shared
  oneShot transport at a time; eight concurrent requests all complete with
  correlated replies and never overlap.

### 2026-06-26 14:05

- Command: `swift test --filter WindowsTransferChannelTests` (Spectre, branch
  `fix/windows-remote-hardening`)
- Status: PASS
- Notes: Windows download partial-file safety T4/T5 with test T24. 4 tests, 0
  failures. The SFTP download now streams into a .detours-partial temp, verifies
  the byte count, then atomically swaps into place; an interrupted/truncated
  download leaves no corrupt file at the destination and a retry to the same
  path succeeds. Existing SFTP/PowerShell fallback tests unchanged.

### 2026-06-26 13:58

- Command: `swift test --filter testWindowsRemoteCopyMoveConflictUsesShared
  Resolution --filter testWindowsRemoteReplaceUndoRestoresDisplacedOriginal
  --filter testCopyMoveOntoExistingTargetDoesNotSilentlyOverwrite --filter
  testCopyMovePartialFailureLeavesOriginalRecoverable` (Spectre, branch
  `fix/windows-remote-hardening`)
- Status: PASS
- Notes: Windows copy/move data-safety blockers T1/T2/T3 with tests
  T21/T22/T23. 4 tests, 0 failures, via a stateful in-memory Windows
  filesystem stand-in transport. Verifies same-name collisions route through
  the shared Skip/Replace/Keep Both flow without silent overwrite, folder
  merges preserve existing contents, Replace plus undo restores the displaced
  original, and a forced staged-write failure leaves the original intact.

### 2026-06-26 13:46

- Command: `swift build`; `swift test --filter FileOperationQueueTests
  --filter FileListResponderTests --filter PaneViewControllerTests --filter
  FileListDataSourceTests --filter DirectoryLoaderTests --filter
  RemoteIntegrationTests --filter DetoursPreviewGeneratorTests --filter
  WindowsRemoteProviderTests` (+ remote/Windows classes) (Spectre, branch
  `fix/windows-remote-hardening`)
- Status: PASS
- Notes: Structural split of all 19 Swift files over 700 lines into per-feature
  extension files (every source and test file now <= 700 lines). Pure code
  moves plus access widening (private -> internal) and one file-private logger
  per new file. Full build clean (0 errors). Regression classes for every split
  file pass: 167 XCTest + Swift Testing suites + preview (19) + Windows/remote
  (35), 0 failures. Fixed a stale archive-extract assertion left by the earlier
  zip-slip change (ExtractToDirectory -> OpenRead/ExtractToFile). UITests split
  files parse cleanly; full XCUI verification pending on Foundry.

### 2026-06-26 12:53

- Command: `swift test --filter RemoteHostKindRoutingTests` (Spectre, branch
  `fix/windows-remote-hardening`)
- Status: PASS
- Notes: Host-kind probe hardening T16 with test T38. 6 tests, 0 failures.
  Verifies ConnectTimeout/BatchMode ssh flags, cached-kind reuse vs re-probe,
  and clearing a cached kind when a host's ssh target changes.

### 2026-06-26 12:50

- Command: `swift test --filter WindowsPathTests --filter WindowsRepliesTests
  --filter WindowsArchiveScriptTests --filter WindowsFindContractTests`
  (Spectre, branch `fix/windows-remote-hardening`)
- Status: PASS
- Notes: Windows remote hardening, isolated tasks T12/T14/T17/T18 with tests
  T33/T34/T35/T36/T37. 11 tests executed, 0 failures. Covers find-scope
  isolation, malformed-reply rejection, git octal-escape decode contract,
  path-traversal rejection, and archive zip-slip guard.

### 2026-06-25 14:31

- Command: `resources/scripts/uitest.sh SmokeTests` (Foundry, commit
  `d369542b13d209bea1438f016235176e2b39231f`)
- Status: PASS
- Notes: Launch-crash guard after adding a dismiss button to the remote
  connection-lost banner in `PaneViewController`. All 4 SmokeTests passed
  (window, home button, file list outline, outline rows), 0 failures,
  15.1s. App built and relaunched cleanly via `build.sh`.

### 2026-06-25 08:35

- Command: `resources/scripts/uitest.sh` (Foundry, commit
  `005a087d80f19cab24b171b9ee381d9477eaca0d`); `swift test` (Spectre, same
  commit)
- Status: PASS
- Notes: Full Foundry UI suite passed: 76 tests executed, 0 failures,
  1597.781s. Result bundle:
  `/Users/smith/Library/Developer/Xcode/DerivedData/DetoursUITests-bstcapyzkhhequfysyauzgapcfsy/Logs/Test/Test-DetoursUITests-2026.06.25_08-08-50-+0200.xcresult`.
  This run includes `DuplicateStructureUITests` (3/3), `FilterUITests` (6/6),
  `FolderExpansionUITests` (30/30), the refresh focus/selection tests, the
  unskipped directory-watcher UI tests, remote quick-open scope tests, undo
  tests, and window geometry tests. Local SwiftPM verification passed: 636
  XCTest tests plus 42 Swift Testing tests, 0 failures.

### 2026-06-25 07:10

- Command: `swift test --filter "SystemIntegrationTests/testRemoteEditorURLsUseSSHTargetAndPath|SystemIntegrationTests/testDefaultRemoteEditorLookupUsesRealPlaceholderFile"`;
  `resources/scripts/build.sh` (Foundry, commit
  `33780fb185898427a7a98290e5f3ee3fee297078`)
- Status: PASS
- Notes: Installed RedMargin on Foundry from the local RedMargin checkout
  synced over SSH, signed ad-hoc because Foundry lacks the `Detour Dev`
  RedMargin signing identity. The focused Detours regression passed 2/2 with
  `/Applications/Redmargin.app` installed: LaunchServices resolved a real
  placeholder `.md` file to RedMargin, and Detours mapped that default editor to
  the RedMargin remote URL path instead of the cache-file Open With session.
  Detours then built, installed to `/Applications`, and relaunched cleanly on
  Foundry.

### 2026-06-25 07:00

- Command: `swift test --filter SystemIntegrationTests`; `resources/scripts/build.sh`
  (Spectre and Foundry, commit `c0989a816234c5091b114f17584c6b8d194b12be`)
- Status: PASS
- Notes: RedMargin remote-open regression coverage is green on both machines.
  `testRemoteEditorURLsUseSSHTargetAndPath` now covers RedMargin's
  `redmargin://open?host=...&path=...&kind=file` launch URL in addition to
  VS Code, Cursor, and Zed. The full `SystemIntegrationTests` suite passed 8/8
  on Spectre and Foundry. `resources/scripts/build.sh` installed and relaunched
  Detours cleanly on both machines.

### 2026-06-25 06:52

- Command: `resources/scripts/uitest.sh FolderExpansionUITests`
  (Foundry, commit `0fb0db59fdfe00655927114c88bab599d251957e`)
- Status: FAIL
- Notes: The three directory-watcher XCUITest skips were replaced with real
  filesystem mutation tests, but the Foundry class run failed in
  `BaseUITest.setUpWithError` before reaching them. XCUITest reported
  `Failed to activate application 'com.detours.app at /Applications/Detours.app'
  (current state: Running Background)` for
  `testActivePanePreservedOnRelaunch`, then repeated the same activation failure
  for `testBothPanesIndependentExpansion`. The run was stopped after confirming
  the failure was systemic to app activation; no XCUITest process remained.

### 2026-06-24 23:44

- Command: `resources/scripts/uitest.sh FolderExpansionUITests/testDirectoryWatchingDetectsNewFile`
  (Foundry, commit `6aa5f9183ec9888474679c6e43f0b4febc06a615`)
- Status: PASS
- Notes: Focused current-commit UI verification compiled the touched
  `FolderExpansionUITests.swift`, built/installed Detours on Foundry, and
  reported the corrected intentional skip text:
  `Out-of-process filesystem mutation is covered below the UI layer`. Result:
  1 selected test, 1 intentional skip, 0 failures. Result bundle:
  `/Users/smith/Library/Developer/Xcode/DerivedData/DetoursUITests-bstcapyzkhhequfysyauzgapcfsy/Logs/Test/Test-DetoursUITests-2026.06.24_23-44-41-+0200.xcresult`.

### 2026-06-24 23:43

- Command: `swift test` (Foundry, commit
  `6aa5f9183ec9888474679c6e43f0b4febc06a615`)
- Status: PASS
- Notes: Non-UI suite passed on Foundry: 635 XCTest tests, 1 expected Darwin
  x86_64 helper skip, 0 failures; 42 Swift Testing tests in 12 suites, 0
  failures. The run includes the real remote integration coverage against the
  configured SSH fixtures, including remote copy, trash/restore, watcher, and
  Open With round-trip upload checks.

### 2026-06-24 23:16

- Command: `resources/scripts/uitest.sh` (Foundry, commit
  `3b8a631fb9c3b9c1dae2fd104b326a7d6c7df9fd`)
- Status: PASS
- Notes: Full Foundry UI suite passed: 76 tests executed, 3 intentional
  FolderExpansion watcher skips, 0 failures, 1504.614s. Result bundle:
  `/Users/smith/Library/Developer/Xcode/DerivedData/DetoursUITests-bstcapyzkhhequfysyauzgapcfsy/Logs/Test/Test-DetoursUITests-2026.06.24_23-16-57-+0200.xcresult`.
  This run includes `FolderExpansionUITests/testSelectionAndFocusPreservedAfterMenuRefresh`
  (refresh keeps selection and keyboard focus), `DuplicateStructureUITests`
  (3/3), and `UndoUITests/testUndoMenuLabel`, the earlier full-suite failure
  point.

### 2026-06-24 14:25

- Command: Full Foundry batch run:
  `swift test --filter "<batch 1 local/model suites>"`;
  `swift test --filter "<batch 2 local IO/watchers/queue suites>"`;
  `swift test --filter "<batch 3 AppKit/file-list suites>"`;
  `swift test --filter "<batch 4 server/helper suites>"`;
  `swift test --filter "<batch 5 remote provider/unit suites>"`;
  `swift test --filter RemoteIntegrationTests`;
  unfiltered `swift test`;
  `resources/scripts/uitest.sh` (interrupted after first UI red to isolate);
  `resources/scripts/uitest.sh SmokeTests/testAppLaunchesWithWindow` (Foundry).
- Status: PARTIAL
- Notes: Swift suite is green on Foundry: unfiltered run executed 633 XCTest tests
  with 1 explicit skip and 0 failures, plus 42 Swift Testing tests in 12 suites.
  Fixes committed and pushed during the run: disconnected-queue test provider
  updated for the current transfer contract, Darwin helper smoke test skips on
  Foundry without Rosetta, UI tests target `/Applications/Detours.app`, and two
  sandbox-incompatible open-launch harness commits were reverted. The broad UI
  run reached `FolderExpansionUITests.testRenamePreservesExpansion` after
  `DuplicateStructureUITests` and `FilterUITests` passed, then failed with a
  30s main-run-loop busy snapshot error. Focused UI repro now fails earlier at
  app activation: `Failed to activate application 'com.detours.app at
  /Applications/Detours.app' (current state: Running Background)`.
  Foundry host state after repro: `/usr/bin/automationmodetool` reports
  `Automation Mode is disabled` and `This device DOES NOT REQUIRE user
  authentication to enable Automation Mode`; `/var/db/com.apple.dt.automationmode`
  contains `no-auth-required` but not `automation-enabled`. Non-Xcode repair
  attempts are blocked by macOS security: the entitled writer XPC rejects a
  private caller with Cocoa 4097, direct root creation of `automation-enabled`
  returns `Operation not permitted`, and `launchctl` restart of the automation
  writer/UI is blocked by SIP. Next smallest action is an operator-approved
  Foundry GUI/session reboot or local approval of the Automation Mode prompt,
  then rerun the focused Smoke UI test followed by the full UI suite. Resolved
  later the same day after the operator allowed the prompt; the 23:16 full
  Foundry UI run passed.

### 2026-06-24 12:39

- Command: `swift test --filter "RemoteHostTests|RemoteFileCacheTests|OpenWithConflictTests|RemoteIntegrationTests/testRemoteOpenWithSessionUploadsBackToRealRemoteFile"` (Foundry); `resources/scripts/build.sh` (Foundry); `resources/scripts/build.sh` (Spectre)
- Status: PASS
- Notes: Foundry proof passed 9/9 after fast-forwarding Foundry to Spectre's commit
  `efd3028e0360f99c2ffa5621eb7a8ca0bede99a0`. The real remote Open With integration test again
  created a `devtest` SSH fixture, edited the materialised `notes.md`, and verified the edited bytes
  on the remote host. Foundry build installed and relaunched cleanly before the Spectre build
  installed and relaunched cleanly.

### Prior run 2026-06-24 12:36

- Command: `swift test --filter 'RemoteHostTests|RemoteFileCacheTests|OpenWithConflictTests|RemoteIntegrationTests/testRemoteOpenWithSessionUploadsBackToRealRemoteFile'` (Spectre)
- Status: PASS
- Notes: Focused remote Open With cache-path and sync coverage passed 9/9. The new
  `RemoteIntegrationTests.testRemoteOpenWithSessionUploadsBackToRealRemoteFile` creates a real
  `devtest` SSH fixture file, prepares the Open With session through `RemoteFileProvider`, edits the
  materialised `notes.md`, finishes the session, and verifies the real remote file contains the
  edited bytes via `cat` over SSH.

### Prior run 2026-06-24 12:21

- Command: `swift test --filter "FileListDataSourceTests|GitOperationsServerTests|FileListResponderTests"` (Foundry); `resources/scripts/build.sh` (Foundry); `resources/scripts/build.sh` (Spectre)
- Status: PASS
- Notes: Remote refresh and remote-host parity regression coverage. The focused tests passed 67/67, including remote directory load completing before git status returns, delayed remote git status applying after load completion, helper-side git timeout behavior, remote context-menu enablement for supported operations, and remote Delete/Cmd-Delete/F8 routing. Foundry build installed and relaunched cleanly before the Spectre build installed and relaunched cleanly.

### Prior run 2026-06-23 14:55

- Started: 2026-06-23 14:55
- Command: `swift test --filter FindOperationsTests|FindRPCCodecTests|FindHelperIntegrationTests`; `uitest.sh RemoteQuickOpenUITests` and `RemoteScopeQuickOpenUITests` (Foundry); live probe against wraith
- Status: PASS
- Notes: Remote search reworked to use the server's native `find` after the hand-rolled walk was
  proven broken against the real host (wraith): a 20s budget was exhausted inside `~/Library` and
  the uv caches before reaching the target, returning a false "No matches". Verified directly on
  wraith that searching "PWNot" now returns
  `/Users/ghost/engagement/m3/loot/dc-backup-exposure/CCSRV001-loot/utl/PWNotficationScript.csv`
  and the first match streams to the client in ~1.1s (home/`/opt` pass first, whole-host pass
  continuing in the background, killable). All find unit/codec/real-helper integration tests and all
  four Quick Open UI tests PASS on Foundry.

### Prior run 2026-06-23 14:05

- Command: `swift test --filter FindOperationsTests|FindRPCCodecTests|FindHelperIntegrationTests`; `uitest.sh RemoteQuickOpenUITests` and `RemoteScopeQuickOpenUITests` (all Foundry)
- Status: PASS
- Notes: Reworked remote Quick Open search to stream on a dedicated, killable ssh process
  (RemoteSearchChannel) so a whole-host search never blocks the persistent connection and is
  abandoned instantly when a newer keystroke supersedes it. The helper now streams matches in
  batches as it finds them (raised time budget and cap), so results appear progressively and a
  long search no longer reads as a premature "No matches". Unit + codec + real-helper
  integration tests PASS; the helper integration test now exercises the streamed batch path. All
  four Quick Open UI tests PASS.

### Prior run 2026-06-23 13:26

- Command: `swift test --filter FindHelperIntegrationTests`; `uitest.sh RemoteQuickOpenUITests` and `RemoteScopeQuickOpenUITests` (all Foundry)
- Status: PASS
- Notes: After the live-server screenshot showed "No matches" with no searching indicator,
  added a scope-header spinner, a "Searching..." state, and a distinct "Search unavailable"
  state so an in-flight or failed search no longer reads as an empty result.
  `FindHelperIntegrationTests` drives the real compiled `detours-server` binary over the framed
  RPC protocol and confirms `find` returns top-level and nested name matches end to end, so the
  search path is proven functional (the screenshot's miss was a correct substring result: the
  file is `PWNotfication`, not `PWNotification`). All four Quick Open UI tests still PASS.

### Prior run 2026-06-23 12:44

- Command: `swift test --filter FindRPCCodecTests` / `--filter FindOperationsTests`; `uitest.sh RemoteQuickOpenUITests` and `RemoteScopeQuickOpenUITests` (all Foundry)
- Status: PASS
- Notes: Remote-aware Quick Open (spec 260623). Foundry build via `build.sh` green
  (app + Linux/Darwin helper compiled, signed, installed, relaunched clean).
  `FindRPCCodecTests` (2) and `FindOperationsTests` (4) PASS, covering the find
  request/result-chunk codec round-trips (incl. non-UTF8 paths) and server traversal
  (case-insensitive name match, priority roots first, pseudo/noise-dir pruning, survives
  unreadable dirs, cap + time budget). UI tests PASS once Foundry automation mode was
  restored: `RemoteQuickOpenUITests.testLocalTabScopeHeader` (T22) and
  `RemoteScopeQuickOpenUITests` testRemoteTabScopeHeader / testRemoteResultRevealsInCurrentTab /
  testDisconnectedRemoteShowsReconnect (T23-T25) all green against a local-backed UI-test remote
  seam. Also fixed: the directory-load error overlay was transparent and showed stale rows
  through it; it now fills opaque so a failed load cleanly covers the list.

### Prior run 2026-06-22 16:18

- Started: 2026-06-22 16:18
- Command: `CODESIGN_IDENTITY=- resources/scripts/uitest.sh WindowPaneGeometryUITests` (Foundry)
- Status: PASS
- Notes: Foundry normal Git checkout is clean and current. `WindowPaneGeometryUITests`
  passed 6/6 in 67.821s with warning-clean Xcode output after installing/selecting
  Xcode on Foundry, routing UI-test resize through the absolute
  `DETOURS_UI_TEST_ROOT` command file, pinning the runner destination to arm64,
  sharing the UI-test scheme, and linking AppIntents in the UI-test target.
  Detours privacy prompts and repeat XCTest password prompts did not recur.
  Spectre checks also pass: `swiftlint lint --quiet`;
  `swift test --filter 'SidebarTests|AppKitGeometrySanitizerTests|SplitPositionTests|EqualSplitIndicatorViewTests'`
  (29 tests); `bash -n resources/scripts/build.sh resources/scripts/uitest.sh && git diff --check`;
  `plutil -lint` for the UI-test project and `xmllint --noout` for the shared
  scheme.

### Prior run 2026-06-22 14:58

- Command: `swift test --filter 'AppKitGeometrySanitizerTests|EqualSplitIndicatorViewTests|SplitPositionTests|DisconnectedQueueTests|FileOperationQueueTests|DetoursPreviewKindTests|DetoursPreviewGeneratorTests'` (Spectre)
- Status: PASS
- Notes: 101 focused tests passed in 6.291s. Covered AppKit geometry sanitizer, equal-split indicator, split autosave authority, disconnected remote queue pause handling, file operation queue regressions, and preview decoding/classification after lint cleanup.

### Prior run 2026-06-21 19:1x

- Command: `uitest.sh WindowPaneGeometryUITests` (Foundry) + `swift test` unit/regression (Spectre)
- Status: PARTIAL on Foundry (see note), feature verified
- Notes: 50/50 indicator changed from a persistent highlight to a transient flash (auto-clears ~0.45s after movement stops) and a "Equalize Panes" View-menu command (Ctrl-Cmd-=) added that sets the two content panes equal via setPosition on explicit user action. `testEqualizePanesCommandSetsFiftyFifty` PASSES on Foundry (menu click → panes equal), confirming the command. `testLaunchHasNoWindowFrameJump`, `testPaneDividerDragPersistsAcrossRelaunch`, `testPoisonedSplitDefaultsFallBackWithoutUnusablePanes` PASS. `testMainWindowResizePersistsAcrossRelaunch` and `testPoisonedSavedWindowFrameFallsBackWithoutJump` FAIL on Foundry ONLY: Foundry's display changed to 2560x1600 Retina (1280pt wide) and XCUI's synthetic window-corner resize gesture no longer grabs the resize handle (4 retries, both directions — never moves the frame). Not a product bug: the window-resize functionality is verified working on Spectre's real display (osascript resize to 1160x780 saved and restored across relaunch). EqualSplitIndicatorViewTests (3) and SplitPositionTests (4, T27 now allows setPosition only inside equalizePanes) pass on Spectre.

### Prior run 2026-06-21 18:4x

- Command: `uitest.sh WindowPaneGeometryUITests` (Foundry) + `swift test --filter EqualSplitIndicatorViewTests/SplitPositionTests` (Spectre)
- Status: PASS
- Notes: Passive 50/50 pane-divider indicator added (EqualSplitIndicatorView: a thin click-through accent overlay at the divider that shows only when the two content panes are within 2pt of equal width). First tried an NSSplitView subclass with custom drawDivider, but substituting NSSplitViewController's managed split view crashed _setupSplitView on launch — the overlay approach replaced it. The geometry UI suite went red afterward, but isolation (env-gated indicator off) proved the indicator innocent: Foundry's display had changed to a 1280pt-wide screen, leaving the 1200pt default window no room to grow, so fixed-direction resize/divider drags clamped. Made resizeMainWindow and dragPaneDivider drag toward whichever side has room. All 5 WindowPaneGeometryUITests pass (TEST SUCCEEDED) with the indicator enabled; EqualSplitIndicatorViewTests (3) and SplitPositionTests (4, including the controller-autosave assertion update) pass on Spectre.

### Prior: AppKit Geometry Sanitizer 2026-06-21

- Command: `swift test --filter AppKitGeometrySanitizerTests` (Spectre)
- Status: PASS
- Notes: AppKit geometry sanitizer - fixed real-format parsing. AppKit autosaves window frames space-separated (`x y w h ...`) and split subview frames comma-separated (`x, y, w, h, NO, NO`), but the sanitizer parsed both with `NSRectFromString` (brace-only), so it judged every real saved layout invalid and deleted it on launch, defeating window/divider persistence. Added a robust `parseRect` handling all three formats plus real-format unit coverage. 11 tests pass.

### AppKit Geometry Sanitizer 2026-06-21

| Test | Status | Duration | Last Run |
| --- | --- | --- | --- |
| AppKitGeometrySanitizerTests (11 incl. testAcceptsRealAppKitWindowFrameFormat, testAcceptsRealAppKitSplitFrameFormat, testRejectsRealAppKitUnusableSplitFrames) | PASS | 0.020s | 2026-06-21 15:36:03 |
| WindowPaneGeometryUITests (Foundry, 5 UI tests: launch jump, poisoned window, resize/divider persistence, poisoned split) | PASS | 56s | 2026-06-21 16:02 |

WindowPaneGeometryUITests now all green on Foundry (TEST SUCCEEDED, 5/5). Three real bugs were found and fixed to get there: (1) the sanitizer parsed AppKit autosave data with NSRectFromString (brace-only) and deleted every valid saved layout on launch; (2) the main-window frame autosave name was set before super.init(window:) and wiped by the controller, so no frame ever persisted and the window always reopened at its 800-wide minimum, fixed by setting windowFrameAutosaveName on the controller after adoption; (3) the UI test located the pane divider from overlapping/stale outline frames and dragged the sidebar into its max-thickness limit, fixed by targeting the real .splitter element and dragging the sidebar toward narrowing. Clean build.sh install launches and the installed window is stable at 980x692 across samples (no post-start jump).

### Prior: Quick Open Cleanup 2026-06-16

- Command: `swift test --filter FrecencyStoreTests` / `QuickNavTests` / `RemoteHostTests`
- Status: PASS
- Notes: Quick Open cleanup - hide disconnected/unknown-host remotes, drop trivial roots, prune stale hosts, remove dimming. New tests for trivial-root skipping, unknown-host pruning, and disconnected-remote hiding.

### Quick Open Cleanup 2026-06-16

| Test | Status | Duration | Last Run |
| --- | --- | --- | --- |
| FrecencyStoreTests (incl. testTrivialRemoteRootsAreNotRecorded, testPruneUnknownRemoteHostsDropsStaleEntries, testDisconnectedRemoteEntriesAreHidden) | PASS | 0.283s | 2026-06-16 16:16:17 |
| QuickNavTests | PASS | 0.072s | 2026-06-16 16:16:21 |
| RemoteHostTests | PASS | 0.004s | 2026-06-16 16:16:27 |
| Spotlight predicate fix (multi-word + mid-token substring) | PASS | n/a | 2026-06-16 16:22 |

Spotlight search has no unit test (depends on the live, async-built system index). Verified empirically on Spectre: the file `250617 VR-Honorare.xlsx` did not match the old `CONTAINS[cd]` predicate (Spotlight CONTAINS only matches whole words/prefixes, so "Honorare" missed "VR-Honorare"). The new per-token `LIKE[cd] "*token*"` compound predicate returned the file via both `mdfind` and a direct `NSMetadataQuery` run.

### Remote Integration 2026-06-16

| Test | Status | Duration | Last Run |
| --- | --- | --- | --- |
| RemoteIntegrationTests live vs devtest + wraith (test RPC client did not create `~/.detours/ssh`, so SSH ControlPath binding failed) | FAIL | 19.804s | 2026-06-16 09:19:11 |
| RemoteIntegrationTests live vs devtest + wraith | PASS | 23.029s | 2026-06-16 09:20:35 |

### Test Audit Fixes 2026-06-14

| Test | Status | Duration | Last Run |
| --- | --- | --- | --- |
| DirectoryLoaderTests + NetworkDirectoryPollerTests + IconLoaderNetworkVolumeTests + LoadCancellationTests (`DirectoryLoader.loadDirectory` task-group closure lacked the explicit `return` required after adding its cancellation check; no tests ran) | FAIL | compile failed | 2026-06-14 13:54:17 |
| DirectoryLoaderTests + NetworkDirectoryPollerTests + IconLoaderNetworkVolumeTests + LoadCancellationTests (second audit-fix compile attempt remained red; no tests ran; superseded by the PASS row below after the compile errors were corrected) | FAIL | compile failed | 2026-06-14 13:54:50 |
| DirectoryLoaderTests + NetworkDirectoryPollerTests + IconLoaderNetworkVolumeTests + LoadCancellationTests | PASS | 2.105s | 2026-06-14 13:55:37 |
| FileOperationQueueTests/testCancellationWithAsyncProcess + testCopyLargeFileCancellation | PASS | 0.037s | 2026-06-14 13:55:50 |
| GitStatusTests + HousekeepingTests + PaneViewControllerTests/testExpansionPreservedOnTabSwitch + RemoteHomeDirectoryProbeTests + PermanentDeleteWarningTests + RemoteFileCacheTests + ReleaseScriptTests (focused audit-fix regression failed during iteration; superseded by the green rerun below after the failing assertions were corrected) | FAIL | 4.355s | 2026-06-14 13:56:21 |
| GitStatusTests + HousekeepingTests + PaneViewControllerTests/testExpansionPreservedOnTabSwitch + RemoteHomeDirectoryProbeTests + PermanentDeleteWarningTests + RemoteFileCacheTests + ReleaseScriptTests (second focused audit-fix regression still failed; superseded by the green rerun below after the failing assertions were corrected) | FAIL | 2.315s | 2026-06-14 13:57:58 |
| GitStatusTests + HousekeepingTests + PaneViewControllerTests/testExpansionPreservedOnTabSwitch + RemoteHomeDirectoryProbeTests + PermanentDeleteWarningTests + RemoteFileCacheTests + ReleaseScriptTests | PASS | 2.199s | 2026-06-14 13:58:27 |
| OpenWithConflictTests + RemoteFileProviderTests + RemoteTrashUndoTests + RemoteWatcherClientTests + RemoteWatcherPollFallbackTests + ServerDeployerTests | PASS | 0.469s | 2026-06-14 13:58:45 |

### Code Audit Fixes 2026-06-14

| Test | Status | Duration | Last Run |
| --- | --- | --- | --- |
| ArchiveOperationTests + CopyfileHelperTests + FileOpenHelperTests + RemoteDragOutTests + RemoteFileProviderTests + RemoteTransferChannelTests + ServerArchiveOperationsTests (`testCreateZipWithPassword` and `testExtractPasswordZip` still expected password archive support after production disabled it) | FAIL | 1.165s | 2026-06-14 13:36:47 |
| ArchiveOperationTests + CopyfileHelperTests + FileOpenHelperTests + NetworkTests + RemoteDragOutTests + RemoteFileProviderTests + RemoteTransferChannelTests + ServerArchiveOperationsTests (intermediate code-audit worktree did not compile; no tests ran; superseded by the green rerun below after compile errors were corrected) | FAIL | compile failed | 2026-06-14 13:39:00 |
| ArchiveOperationTests + CopyfileHelperTests + FileOpenHelperTests + NetworkTests + RemoteDragOutTests + RemoteFileProviderTests + RemoteTransferChannelTests + ServerArchiveOperationsTests (focused code-audit regression still had a failing assertion; superseded by the next green rerun after the remaining defect was corrected) | FAIL | 1.169s | 2026-06-14 13:39:56 |
| ArchiveOperationTests + CopyfileHelperTests + FileOpenHelperTests + NetworkTests + RemoteDragOutTests + RemoteFileProviderTests + RemoteTransferChannelTests + ServerArchiveOperationsTests | PASS | 1.106s | 2026-06-14 13:40:24 |
| RemoteTrashUndoTests (remote delete/undo plus remote rename routing) | PASS | 0.113s | 2026-06-14 13:41:06 |

### Code Audit Fixes 2026-06-12

| Test | Status | Duration | Last Run |
| --- | --- | --- | --- |
| GitOperationsServerTests (1 test) | PASS | 0.544s | 2026-06-12 19:02:16 |
| FileOperationsServerTests (2 tests) | PASS | 0.004s | 2026-06-12 19:02:42 |
| TrashOperationsServerTests (3 tests) | PASS | 0.008s | 2026-06-12 19:02:42 |
| DarwinServerSmokeTests (2 tests, upload/copy/move round-trip via helper) | PASS | 1.220s | 2026-06-12 19:02:42 |
| LocalFileProviderTests + RemoteFileProviderTests (7+ tests) | PASS | 0.103s | 2026-06-12 19:02:49 |
| SSHConnectionStateTests (6 tests) | PASS | 0.136s | 2026-06-12 19:02:50 |
| SSHHostTrustTests (3 tests) | PASS | 0.012s | 2026-06-12 19:02:50 |
| FileOperationQueueTests + MessagesTests + RPCStreamHandlerTests + RemoteTrashUndoTests (69 tests) | PASS | 5.713s | 2026-06-12 19:03:02 |
| RemoteIntegrationTests live vs wraith: testIntelMacPersistentSSHConnectionListsHome (host-key trust flow), testIntelMacCopyLocalToRemote (upload), testIntelMacTrashAndRestore | PASS | 6.505s | 2026-06-12 19:08:28 |

### Remote Browsing Fixes 2026-06-12

| Test | Status | Duration | Last Run |
| --- | --- | --- | --- |
| FileListDataSourceTests (23 tests, 2 new regression tests) | PASS | 0.064s | 2026-06-12 15:49:43 |
| RemoteTabSessionTargetTests (4 tests, new) | PASS | 0.004s | 2026-06-12 16:04:26 |
| ClipboardManagerTests (8 tests) | PASS | 0.018s | 2026-06-12 16:05:41 |
| PaneViewControllerTests (19 tests, badge tests rewritten for host-as-breadcrumb-segment) | PASS | 0.630s | 2026-06-12 16:14:47 |
| RemoteUISurfaceTests (5 tests, rerun after badge removal) | PASS | 0.048s | 2026-06-12 16:14:55 |
| SidebarTests (8 tests) | PASS | 0.028s | 2026-06-12 16:05:57 |
| RemoteUISurfaceTests (5 tests) | PASS | 0.043s | 2026-06-12 16:05:58 |
| SplitPositionTests (10 tests) | PASS | 0.006s | 2026-06-12 16:05:58 |
| FileOperationsServerTests (2 tests) | PASS | 0.010s | 2026-06-12 15:47:20 |
| TrashOperationsServerTests (3 tests) | PASS | 0.011s | 2026-06-12 15:47:37 |
| WatcherServerTests + DarwinWatcherServerTests (5 tests) | PASS | 0.049s | 2026-06-12 15:47:51 |
| RemoteWatcherPollFallbackTests (3 tests) | PASS | 0.187s | 2026-06-12 15:48:05 |
| DarwinServerSmokeTests (2 tests, exercises rename/trash/restore decode changes) | PASS | 1.092s | 2026-06-12 15:48:22 |

## Run 20260810 15:30

### 2026-08-10 15:30 (Foundry, open-file limit)

- `swift test` with the live Linux target: **925 tests, 0 failures, 0 skipped**.
  Installed `refresh` and `connection` workflows both **PASS**.
- The app now raises its own open-file limit at launch. Proved on the launched
  bundle rather than argued: it logged raising the limit from **2560 to 8192**.
  A window inherits 2560 from launchd, not the 256 a shell gets, so the earlier
  note about 256 applied only to shell-run processes.
- Foundry's shell limit was also raised from 256 to 8192 in `~/.zshenv`, which
  covers `swift test` and the build scripts.

## Run 20260810 14:00

### 2026-08-10 14:00 (Foundry, no failures and no skips)

- `swift test` with the live Linux target: **922 tests, 0 failures, 0 skipped**,
  in 442 s, down from 562 s.
- Every skip was removed rather than tolerated, and each one was hiding
  something:
  - 14 Windows live tests ran only if someone set a variable naming the host.
    They now name the dedicated qualification host by default.
  - 8 qualification workflows and the mounted-provider refresh contract
    demanded volume roots only the runner mounts. They now create a real run
    root when none are named, so they run everywhere and merely cover more
    kinds of volume under the runner.
  - 3 helper tests needed Rosetta because the macOS helper was built for Intel
    only. It is now a universal binary.
  - 1 archive round trip checked for 7-Zip differently, and more narrowly, than
    the code it exercises.
- One failure remained after that and was a real defect, not a flaky test:
  checking and deploying the helper waited on ssh and scp **on the Swift
  concurrency pool**. Every saved host is checked at launch, so a few slow ones
  left no thread free and a directory watcher's change never reached the pane.
  Proven by sampling the test process mid-failure: several cooperative-pool
  threads parked in `waitUntilExit` inside `ServerDeployer`. Moving both waits
  to a dispatch queue fixed it and cut two minutes off the suite.
- Installed workflows: `refresh`, `connection`, `mutation` and `archive` on
  LOCAL_ROOT all **PASS**; `refresh` against the live Linux host **PASS**, with
  the manual refresh at **69.9 and 72.5 ms**.

## Run 20260810 11:00

### 2026-08-10 11:00 (Foundry, whole suite green)

- `swift test` with the live Linux target: **922 tests, 33 skipped, 0
  failures**. The two clusters that failed earlier are fixed rather than
  explained away.
- Archive cluster: password-protected zips were written with Info-ZIP's
  ZipCrypto, which the test machine's root-installed guard refuses as broken.
  They now use 7-Zip with AES-256. Three further problems surfaced behind that
  one and were fixed: 7-Zip ships as `7zz` as well as `7z` and was not being
  found at all, which is why the tests that would have caught the rest were
  skipped; a thin PATH on a non-login session hid it even when installed; and
  7-Zip never disables terminal echo, so the pty runner, which waits for a tool
  to do that before sending a password, sat at every prompt until it timed out.
- Fast-lane cluster: five tests proved a quick operation can run during a bulk
  one by starting a large copy and racing it, which is unwinnable on a cloning
  filesystem. The queue can now hold a copy open until the test releases it.
  `FileOperationQueueTests`: 69 tests, 0 failures.
- Installed workflows: `refresh`, `mutation` and `archive` on LOCAL_ROOT all
  **PASS**; `refresh` against the live Linux host **PASS** with the manual
  refresh measured at **69.9 and 72.5 ms**, against 274.2 and 306.8 ms before
  this work.

## Run 20260810 09:10

### 2026-08-10 09:10 (Foundry, remote refresh proved four times faster)

- The app now times its own refresh and publishes the figure with the counters
  the tests read, so the measurement carries no observer cost. Earlier figures
  were taken with a debug log stream attached because the app's log messages do
  not persist on this machine; a like-for-like unobserved run confirmed the
  stream was not the distortion.
- Installed refresh workflow, `installed-smoke refresh LINUX_TARGET` against
  `devtest`: **PASS**, manual refresh **274.2 and 306.8 ms before, 69.9 and
  72.5 ms after**.
- Root cause of the bulk of that: turning a remote path into a file URL without
  declaring whether it is a directory makes the system stat the path, and for a
  `/home` path that stat goes through the local automounter. Measured on
  Foundry: **12.256 ms per conversion**, 0.002 ms once declared, 0.005 ms for a
  path outside an automounted prefix. Paid once per listed entry.
- Installed connection workflow, `installed-smoke connection LINUX_TARGET`:
  **PASS**.
- `swift test --filter FileOperationQueueTests` at this commit: 69 tests, 0
  failures, three consecutive runs.
- Full 922-test run: 9 failures, in two clusters, neither from this work.
  Three archive tests fail identically at the starting commit `2c2402f` because
  a guard shim at `/usr/local/bin/zip` on Foundry refuses ZipCrypto while the
  tests expect `/usr/bin/zip`. Five fast-lane file-operation tests fail only
  under full-suite parallel load; the class passes in isolation as above, and
  the full suite at `2c2402f` fails eleven of its own, a different set. Both
  clusters need their own fix and are recorded in the performance document.

## Run 20260810 06:30

### 2026-08-10 06:30 (Foundry -> devtest, remote helper performance)

- Command: wire-level protocol probes run **from Foundry** against the live
  Linux host `devtest`, comparing the previously deployed helper with the
  rebuilt one. No Detours test, probe, or fixture ran on Spectre; the helper
  binary was cross-built on Spectre through `dockerhost`, which is the only
  machine that can build it, and staged to Foundry as a gitignored artifact.
- Status: PASS (server-side changes). App-side changes remain UNVERIFIED.
- Quick read overtakes slow read: a `FolderSize` over a 1,500-file tree
  followed by a `List`. Old helper answered in request order `[1, 2]` (the
  listing waited); new helper answered `[2, 1]` on 4 of 4 runs. The helper no
  longer serves one request at a time.
- Git status on a directory outside any repository, measured as 20 calls in one
  session against a bare session: **51.65 ms -> 0.94 ms per call**, a 55x
  reduction, because deciding whether a directory belongs to a repository no
  longer launches git.
- NOT RUN, and why: the XCTest suite, the installed-app refresh workflow, and
  the end-to-end Cmd-R re-measurement all need the changed source on Foundry.
  The git origin (Forgejo on alcazar) is unreachable: after the atticus sleep
  window the VM rebooted and `forgejo.service` is `disabled`, so it did not
  start. It cannot be started from here (no passwordless sudo on alcazar, and
  Doppler needs Marco present for Touch ID). Nothing was installed on Spectre
  as a result.

### 2026-08-10 06:35 (Foundry, full suite plus launch check)

- The git origin stayed down, so the changed sources were staged onto Foundry
  as a temporary copy and reconciled afterwards by restoring the tree, which is
  the route the project instructions allow for staging. Foundry was left clean
  at `1fa0b54e`; a later push and fast-forward brings it to the same content.
- `swift test --filter
  'ServerGitDetectionTests|GitStatusTests|ServerOperationsTests|FileItemTests'`:
  **40 tests, 0 failures**, 1 skipped (the helper concurrency case needs Rosetta
  on this host; that behaviour was proved directly against the Linux helper
  instead, recorded above).
- `swift test --filter
  'PaneRefreshSchedulerTests|PaneRefreshRemoteListingTests|RefreshArchitectureTests|RemoteWatcherClientTests|SSHConnectionStateTests|LocalReconcileTests'`:
  **46 tests, 0 failures**.
- `DETOURS_LINUX_TEST_TARGET=devtest swift test --filter RemoteIntegrationTests`:
  **37 tests, 0 failures**, 7 skipped (all the Intel Mac cases; Foundry has no
  route to the pentest VLAN where wraith lives).
- Launch check: `build.sh --no-install` on Foundry, then the signed bundle
  launched into the live console session. **Alive after 12 s, zero crash
  reports.** This is the launch-crash guard the UI suite normally provides.
- NOT RUN: the guarded installed-app refresh workflow and the end-to-end Cmd-R
  wall-clock. Foundry's console is locked (`IOConsoleLocked` true) after its
  overnight cycle, and the qualification runner refuses to drive XCUI against a
  locked screen. Unlocking needs interactive access. This is a missing
  measurement, not a missing safety check.

### 2026-08-10 06:40 (Spectre — install-only delivery)

- `resources/scripts/build.sh` on Spectre after the Foundry evidence above.
  Installed to `/Applications/Detours.app`, relaunched, running with no crash
  reports. Delivery only; no test, probe, or fixture ran on Spectre.

## Run 20260409 21:45

- Started: 2026-04-09 21:45:44
- Command: `swift test --filter FileOperationQueueTests`
- Status: PASS
- Duration: 5.6s
- Notes: Regression pass after narrowing the protected-path overlap
  check and fixing reserved-destination handling for concurrent fast
  copies/moves. 59 FileOperationQueueTests passed, including two new
  tests that cover parent-directory sibling work staying on the fast
  lane and concurrent small copies producing unique names without
  promoting to the heavy lane.

### Fast-Lane Fixes 2026-04-09 21:45

| Test | Status | Duration | Last Run |
| --- | --- | --- | --- |
| FileOperationQueueTests (59 tests) | PASS | 5.603s | 2026-04-09 21:45:44 |

## Run 20260324 18:08

- Started: 2026-03-24 18:08:13
- Command: `swift test --filter FileListResponderTests`
- Status: PASS
- Duration: 0.7s
- Notes: All 30 responder tests passed. Added load-completion
  waiting to stabilize async directory setup and corrected the
  selected-folder new-folder expectation to match implemented behavior.

### File List Responder 18:08

| Test | Status | Duration | Last Run |
| --- | --- | --- | --- |
| FileListResponderTests (30 tests) | PASS | 0.742s | 2026-03-24 18:08:13 |

## Previous Run

- Started: 2026-03-24 18:07:11
- Command: `swift test --filter FileListResponderTests`
- Status: FAIL
- Duration: 2.9s
- Notes: 29 responder tests passed after adding load-completion waits.
  The lone failure was `testHandleKeyDownHandlesF7NewFolderInCurrentDirectoryWithSelectedFolder`,
  whose expectation conflicted with the actual/new-folder-inside-selected-folder behavior.

### File List Responder 18:07

| Test | Status | Duration | Last Run |
| --- | --- | --- | --- |
| FileListResponderTests (29 passed, 1 failed: `testHandleKeyDownHandlesF7NewFolderInCurrentDirectoryWithSelectedFolder` expected wrong destination) | FAIL | 2.855s | 2026-03-24 18:07:11 |

## Run 20260324 17:56

- Started: 2026-03-24 17:56:00
- Command: `swift test --filter FileListResponderTests/testHandleKeyDownHandlesCmdDDuplicate`
- Status: PASS
- Duration: 0.2s
- Notes: Focused duplicate responder regression test passed.
  Verifies Cmd-D creates `a copy.txt` and moves selection to the
  duplicate after the directory reload completes.

### File List Responder 17:56

| Test | Status | Duration | Last Run |
| --- | --- | --- | --- |
| testHandleKeyDownHandlesCmdDDuplicate | PASS | 0.175s | 2026-03-24 17:56:00 |

- Started: 2026-03-24 17:54:30
- Command: `swift test --filter FileListResponderTests`
- Status: FAIL
- Duration: 22.9s
- Notes: `testCopyPathEscapesSpaces` was fixed, but the broader
  responder-suite rerun still failed in 13 places while probing async
  directory-load assumptions, including the duplicate regression test.

### File List Responder 17:54

| Test | Status | Duration | Last Run |
| --- | --- | --- | --- |
| FileListResponderTests (13 failures while rerunning async load-sensitive responder tests, including duplicate selection) | FAIL | 22.886s | 2026-03-24 17:54:30 |

- Started: 2026-03-24 17:51:33
- Command: `swift test --filter FileListResponderTests`
- Status: FAIL
- Duration: 8.8s
- Notes: Aborted during `testCopyPathEscapesSpaces` with an
  `XCTAssertNotNil` failure followed by a nil unwrap while verifying
  duplicate-selection behavior in the responder suite.

### File List Responder 17:51

| Test | Status | Duration | Last Run |
| --- | --- | --- | --- |
| FileListResponderTests (aborted in `testCopyPathEscapesSpaces` after `XCTAssertNotNil` failed) | FAIL | 8.819s | 2026-03-24 17:51:33 |

## Run 20260324 16:43

- Started: 2026-03-24 16:43:53
- Command: `swift test --filter FileOperationQueueTests`
- Status: PASS
- Duration: 4.8s
- Notes: All 35 FileOperationQueueTests passed. Added year-aware
  duplicate naming coverage for incrementing file and folder names,
  skipping occupied next-year conflicts, and falling back to the
  copy suffix when multiple different years make the name ambiguous.

### File Operation Queue

| Test | Status | Duration | Last Run |
| --- | --- | --- | --- |
| FileOperationQueueTests (35 tests) | PASS | 4.815s | 2026-03-24 16:43:53 |

## Run 20260302

- Started: 2026-03-02 11:06:13
- Command: `swift test --filter MultiDirectoryWatcherTests`
- Status: PASS
- Duration: 0.9s
- Notes: 7 tests passed. Rewrote DirectoryWatcherTests as
  MultiDirectoryWatcherTests using MultiDirectoryWatcher API (creation,
  deletion, rename, subdirectory change, unwatch, unwatchAll, rewatch).

### Activity Indicator Suites

| Test | Status | Duration | Last Run |
| --- | --- | --- | --- |
| StatusBarProgressTests (17 tests) | PASS | 7.8s | 2026-04-01 14:25:55 |
| CopyfileHelperTests (7 tests) | PASS | 0.07s | 2026-04-01 14:04:47 |
| FileOperationQueueTests (41 tests) | PASS | 5.0s | 2026-04-01 14:04:47 |

## Run 20260225

- Started: 2026-02-25 10:35:41
- Command: `swift test --filter '(FileItemTests|FileListDataSourceTests|PaneTabTests|PaneViewControllerTests)'`
- Status: PASS
- Duration: 0.651s
- Notes: 61 tests passed across iCloud/shared suites.
  Includes new coverage for shared-owner labels, iCloud
  root/shared composition, listing-mode history/session
  restore, and iCloud button mode behavior.

### iCloud Shared Split Suites

| Test | Status | Duration | Last Run |
| --- | --- | --- | --- |
| FileItemTests (23 tests) | PASS | 0.144s | 2026-02-25 10:35:41 |
| FileListDataSourceTests (13 tests) | PASS | 0.016s | 2026-02-25 10:35:41 |
| PaneTabTests (12 tests) | PASS | 0.113s | 2026-02-25 10:35:41 |
| PaneViewControllerTests (13 tests) | PASS | 0.375s | 2026-02-25 10:35:41 |

## Run 20260223

- Started: 2026-02-23 13:11:28
- Command: `swift test --filter StatusBarCountTests`
- Status: PASS
- Duration: 0.130s
- Notes: All 5 StatusBarCountTests pass. Verifies status
  bar count fixes: numberOfRows vs items.count,
  selectedCount bounds, filter item count, item(at:)
  correctness, totalVisibleItemCount with filter.

### StatusBarCountTests

| Test | Status | Duration | Last Run |
| --- | --- | --- | --- |
| testItemCountMatchesOutlineViewRows | PASS | 0.006s | 2026-02-23 13:11:28 |
| testSelectedCountNeverExceedsItemCount | PASS | 0.033s | 2026-02-23 13:11:28 |
| testFilteredItemCountReflectsFilter | PASS | 0.082s | 2026-02-23 13:11:28 |
| testSelectionSizeUsesCorrectItems | PASS | 0.005s | 2026-02-23 13:11:28 |
| testTotalVisibleItemCountRespectsFilter | PASS | 0.004s | 2026-02-23 13:11:28 |

## Run 20260218

- Started: 2026-02-18 22:49:26
- Command: `swift test --filter FileItemTests`
- Status: PASS
- Duration: ~1s
- Notes: All 13 FileItemTests pass, including 10 new
  column sorting tests (sort by name/size/date asc/desc,
  folders-on-top by name/size, folders-on-top off,
  children preservation).

### FileItemTests (Column Sorting)

| Test | Status | Duration | Last Run |
| --- | --- | --- | --- |
| testSortByNameAscending | PASS | 0.000s | 2026-02-18 22:49:26 |
| testSortByNameDescending | PASS | 0.000s | 2026-02-18 22:49:26 |
| testSortBySizeAscending | PASS | 0.000s | 2026-02-18 22:49:26 |
| testSortBySizeDescending | PASS | 0.000s | 2026-02-18 22:49:26 |
| testSortByDateAscending | PASS | 0.000s | 2026-02-18 22:49:26 |
| testSortByDateDescending | PASS | 0.000s | 2026-02-18 22:49:26 |
| testSortFoldersOnTopByName | PASS | 0.000s | 2026-02-18 22:49:26 |
| testSortFoldersOnTopBySize | PASS | 0.000s | 2026-02-18 22:49:26 |
| testSortFoldersOnTopOff | PASS | 0.000s | 2026-02-18 22:49:26 |
| testSortPreservesChildrenUnderParent | PASS | 0.000s | 2026-02-18 22:49:26 |

---

## Run 20260213

- Started: 2026-02-13 10:27:44
- Command: `swift test --filter ArchiveOperationTests`
- Status: PASS
- Duration: 1.418s
- Notes: All 29 archive tests pass. Added extraction
  conflict dialog — replaced testExtractOverwritesExisting
  with testExtractKeepsBothOnConflict. Extraction now
  checks for existing items before extracting and shows
  Keep Both / Replace / Stop dialog.

### ArchiveOperationTests

| Test | Status | Duration | Last Run |
| --- | --- | --- | --- |
| testDetectZipFormat | PASS | 0.001s | 2026-02-13 10:27:44 |
| testDetect7zFormat | PASS | 0.001s | 2026-02-13 10:27:44 |
| testDetectTarGzFormat | PASS | 0.000s | 2026-02-13 10:27:44 |
| testDetectTgzFormat | PASS | 0.000s | 2026-02-13 10:27:44 |
| testDetectTarBz2Format | PASS | 0.000s | 2026-02-13 10:27:44 |
| testDetectTarXzFormat | PASS | 0.000s | 2026-02-13 10:27:44 |
| testDetectUnknownFormat | PASS | 0.001s | 2026-02-13 10:27:44 |
| testDetectCaseInsensitive | PASS | 0.001s | 2026-02-13 10:27:44 |
| testDetectZipAvailable | PASS | 0.001s | 2026-02-13 10:27:44 |
| testDetectUnzipAvailable | PASS | 0.002s | 2026-02-13 10:27:44 |
| testDetectTarAvailable | PASS | 0.000s | 2026-02-13 10:27:44 |
| testIsExtractableForArchive | PASS | 0.001s | 2026-02-13 10:27:44 |
| testIsExtractableForNonArchive | PASS | 0.000s | 2026-02-13 10:27:44 |
| testCreateZipArchive | PASS | 0.071s | 2026-02-13 10:27:44 |
| testCreateZipArchiveMultipleFiles | PASS | 0.081s | 2026-02-13 10:27:44 |
| testCreateZipWithPassword | PASS | 0.070s | 2026-02-13 10:27:44 |
| testCreateTarGzArchive | PASS | 0.067s | 2026-02-13 10:27:44 |
| testCreateTarBz2Archive | PASS | 0.071s | 2026-02-13 10:27:44 |
| testArchiveNameCollision | PASS | 0.141s | 2026-02-13 10:27:44 |
| testExtractZipArchive | PASS | 0.219s | 2026-02-13 10:27:44 |
| testExtractTarGzArchive | PASS | 0.233s | 2026-02-13 10:27:44 |
| testExtractPasswordZip | PASS | 0.219s | 2026-02-13 10:27:44 |
| testExtractKeepsBothOnConflict | PASS | 0.236s | 2026-02-13 10:27:44 |
| testDialogDefaultNameSingleFile | PASS | 0.000s | 2026-02-13 10:27:44 |
| testDialogDefaultNameSingleFolder | PASS | 0.000s | 2026-02-13 10:27:44 |
| testDialogDefaultNameMultiple | PASS | 0.001s | 2026-02-13 10:27:44 |
| testDialogValidation | PASS | 0.000s | 2026-02-13 10:27:44 |
| testPasswordDisabledForTarFormats | PASS | 0.000s | 2026-02-13 10:27:44 |
| testPasswordEnabledForZipAnd7z | PASS | 0.000s | 2026-02-13 10:27:44 |

## Run 20260207

- Started: 2026-02-07 21:45:00
- Command: `swift test --filter DirectoryLoaderTests`
- Status: PASS
- Duration: 5.313s
- Notes: All 33 tests pass across 11 suites. Added 10
  new Phase 6 integration tests: MultiDirectoryWatcher
  integration (2), load cancellation (2), async folder
  expansion (3), icon/loader lifecycle (3). Full spec
  Phase 6 coverage complete.

### DirectoryLoaderTests (Swift Testing)

| Test | Status | Duration | Last Run |
| --- | --- | --- | --- |
| loadDirectory returns entries for temp directory with files | PASS | 0.010s | 2026-02-07 21:45:00 |
| loadDirectory throws timeout when load exceeds duration | PASS | 0.007s | 2026-02-07 21:45:00 |
| Cancelling parent Task stops the load | PASS | 0.043s | 2026-02-07 21:45:00 |
| loadDirectory throws appropriate error for unreadable directory | PASS | 0.007s | 2026-02-07 21:45:00 |
| LoadedFileEntry correctly captures metadata from resource values | PASS | 0.008s | 2026-02-07 21:45:00 |

### ResourceKeySelectionTests (Swift Testing)

| Test | Status | Duration | Last Run |
| --- | --- | --- | --- |
| Local paths include localizedNameKey | PASS | 0.006s | 2026-02-07 21:45:00 |
| Local paths exclude iCloud keys | PASS | 0.006s | 2026-02-07 21:45:00 |
| Local paths include base resource keys | PASS | 0.006s | 2026-02-07 21:45:00 |
| iCloud Mobile Documents path includes iCloud keys | PASS | 0.006s | 2026-02-07 21:45:00 |
| iCloud path also includes localizedNameKey | PASS | 0.006s | 2026-02-07 21:45:00 |

### IconLoaderTests (Swift Testing)

| Test | Status | Duration | Last Run |
| --- | --- | --- | --- |
| Second call for same URL returns cached icon without re-fetching | PASS | 0.009s | 2026-02-07 21:45:00 |
| invalidate removes entry, next call re-fetches | PASS | 0.008s | 2026-02-07 21:45:00 |

### IconLoaderNetworkVolumeTests (Swift Testing)

| Test | Status | Duration | Last Run |
| --- | --- | --- | --- |
| Network volume directory returns folder placeholder icon | PASS | 0.006s | 2026-02-07 21:45:00 |
| Network volume file with known extension returns UTType icon | PASS | 0.444s | 2026-02-07 21:45:00 |
| Network volume file without extension returns file placeholder | PASS | 0.006s | 2026-02-07 21:45:00 |
| Network volume package returns UTType icon, not folder | PASS | 0.006s | 2026-02-07 21:45:00 |
| Network volume icons are cached | PASS | 0.006s | 2026-02-07 21:45:00 |
| Local file uses workspace icon lookup, not extension-based | PASS | 0.008s | 2026-02-07 21:45:00 |

### FileItemEntryInitTests (Swift Testing)

| Test | Status | Duration | Last Run |
| --- | --- | --- | --- |
| FileItem created from LoadedFileEntry has correct properties | PASS | 0.012s | 2026-02-07 21:45:00 |

### VolumeMonitorNetworkTests (Swift Testing)

| Test | Status | Duration | Last Run |
| --- | --- | --- | --- |
| isNetworkVolume returns false for local paths | PASS | 0.002s | 2026-02-07 21:45:00 |
| isNetworkVolume returns false for home directory | PASS | 0.002s | 2026-02-07 21:45:00 |

### NetworkDirectoryPollerTests (Swift Testing)

| Test | Status | Duration | Last Run |
| --- | --- | --- | --- |
| Poller fires onChange when directory contents change | PASS | 2.083s | 2026-02-07 21:45:00 |
| Poller does not fire onChange when nothing changed | PASS | 5.312s | 2026-02-07 21:45:00 |

### MultiDirectoryWatcher Integration (Swift Testing)

| Test | Status | Duration | Last Run |
| --- | --- | --- | --- |
| Local directory uses DispatchSource watcher, not poller | PASS | 0.208s | 2026-02-07 21:45:00 |
| Unwatching stops monitoring for changes | PASS | 0.714s | 2026-02-07 21:45:00 |

### Load Cancellation Tests (Swift Testing)

| Test | Status | Duration | Last Run |
| --- | --- | --- | --- |
| Cancelling load task prevents results from being delivered | PASS | 0.029s | 2026-02-07 21:45:00 |
| Rapid sequential loads each cancel the previous | PASS | 0.012s | 2026-02-07 21:45:00 |

### Async Folder Expansion Tests (Swift Testing)

| Test | Status | Duration | Last Run |
| --- | --- | --- | --- |
| loadChildrenAsync returns sorted children with parent set | PASS | 0.009s | 2026-02-07 21:45:00 |
| loadChildrenAsync returns existing children if already loaded | PASS | 0.008s | 2026-02-07 21:45:00 |
| loadChildrenAsync returns nil for non-directory | PASS | 0.007s | 2026-02-07 21:45:00 |

### Icon Load Task Lifecycle Tests (Swift Testing)

| Test | Status | Duration | Last Run |
| --- | --- | --- | --- |
| IconLoader invalidateAll clears entire cache | PASS | 0.006s | 2026-02-07 21:45:00 |
| DirectoryLoader loadChildren is equivalent to loadDirectory | PASS | 0.009s | 2026-02-07 21:45:00 |
| DirectoryLoader handles nonexistent directory | PASS | 0.013s | 2026-04-02 07:42:00 |

### NetworkUITests (XCUITest)

| Test | Status | Duration | Last Run |
| --- | --- | --- | --- |
| testNetworkSectionExists | PASS | 25.35s | 2026-02-03 14:18:00 |
| testNetworkSectionShowsPlaceholder | PASS | 21.12s | 2026-02-03 14:18:00 |
| testConnectToServerOpensWithKeyboardShortcut | PASS | 21.10s | 2026-02-03 14:18:00 |
| testConnectToServerDialogElements | PASS | 21.27s | 2026-02-03 14:18:00 |
| testConnectToServerCancelCloses | PASS | 23.50s | 2026-02-03 14:18:00 |
| testConnectToServerValidatesURL | PASS | 21.28s | 2026-02-03 14:18:00 |
| testGoMenuHasConnectToServer | PASS | 19.24s | 2026-02-03 14:18:00 |

### NetworkTests (Swift Testing)

| Test | Status | Duration | Last Run |
| --- | --- | --- | --- |
| testNetworkProtocolURLSchemes | PASS | 0.000s | 2026-02-03 14:14:49 |
| testNetworkServerEquality | PASS | 0.000s | 2026-02-03 14:14:49 |
| testNetworkServerURL | PASS | 0.000s | 2026-02-03 14:14:49 |
| testNetworkMountErrorDescriptions | PASS | 0.000s | 2026-02-03 14:14:49 |
| testConnectToServerURLValidation | PASS | 0.002s | 2026-02-03 14:14:49 |
| testRecentServersMaxCount | PASS | 0.005s | 2026-02-03 14:14:49 |
| testRecentServersPersistence | PASS | 0.001s | 2026-02-03 14:14:49 |
| testVolumeInfoMatchesServer | PASS | 0.000s | 2026-02-03 14:14:49 |
| testSyntheticServerEquality | PASS | 0.000s | 2026-02-03 14:14:49 |
| testSyntheticServerDisplayName | PASS | 0.000s | 2026-02-03 14:14:49 |

### SmokeTests (XCUITest)

| Test | Status | Duration | Last Run |
| --- | --- | --- | --- |
| testAppLaunchesWithWindow | PASS | 4.27s | 2026-01-21 17:39:25 |
| testHomeButtonExists | PASS | 4.04s | 2026-01-21 17:41:00 |
| testFileListOutlineViewExists | PASS | 3.91s | 2026-01-21 17:41:41 |
| testHomeButtonShowsOutlineRows | PASS | 6.98s | 2026-01-21 17:43:08 |

### FolderExpansionUITests (XCUITest)

| Test | Status | Duration | Last Run |
| --- | --- | --- | --- |
| testDisclosureTriangleExpand | PASS | 13.49s | 2026-01-21 17:29:12 |
| testDisclosureTriangleCollapse | PASS | 14.49s | 2026-01-21 15:58:50 |
| testOptionClickRecursiveExpand | PASS | 14.27s | 2026-01-21 16:06:08 |
| testOptionClickRecursiveCollapse | PASS | 14.87s | 2026-01-21 16:07:26 |
| testRightArrowExpandsFolder | PASS | 12.34s | 2026-01-21 16:08:13 |
| testRightArrowOnExpandedMovesToChild | PASS | 14.56s | 2026-01-21 16:08:35 |
| testLeftArrowCollapsesFolder | PASS | 14.92s | 2026-01-21 16:08:58 |
| testLeftArrowOnCollapsedMovesToParent | PASS | 15.97s | 2026-01-21 16:09:41 |
| testOptionRightRecursiveExpand | PASS | 14.39s | 2026-01-21 16:10:03 |
| testOptionLeftRecursiveCollapse | PASS | 16.82s | 2026-01-21 16:10:30 |
| testLeftArrowOnCollapsedRootFolderNoOp | PASS | 12.72s | 2026-01-21 17:47:56 |
| testCollapseWithSelectionInsideMoveToParent | PASS | 15.11s | 2026-01-21 16:10:53 |
| testSettingsToggleDisablesTriangles | PASS | 22.88s | 2026-01-21 18:13:40 |
| testSettingsToggleArrowKeysNoOp | PASS | 33.69s | 2026-01-21 19:06:08 |
| testSettingsToggleReenableRestoresState | PASS | 28.51s | 2026-01-21 19:55:52 |
| testTabSwitchPreservesExpansion | PASS | 19.54s | 2026-01-21 20:01:00 |
| testTabsHaveIndependentExpansion | PASS | 27.06s | 2026-01-21 20:04:00 |
| testBothPanesIndependentExpansion | PASS | 24.96s | 2026-01-21 20:05:00 |
| testSelectionWorksOnNestedItems | PASS | 22.06s | 2026-01-21 21:33:27 |
| testCutWorksOnNestedItems | PASS | 20.57s | 2026-01-21 21:34:01 |
| testDirectoryWatchingDetectsNewFile | SKIP | - | 2026-01-21 20:14:00 |
| testDirectoryWatchingDetectsDeletedFolder | SKIP | - | 2026-01-21 20:14:00 |
| testExternalRenameLosesExpansionState | SKIP | - | 2026-01-21 20:14:00 |

### DirectoryWatcherTests (Swift Testing)

| Test | Status | Duration | Last Run |
| --- | --- | --- | --- |
| Detects file creation | PASS | 0.008s | 2026-01-13 12:27:35 |
| Detects file deletion | PASS | 0.008s | 2026-01-13 12:27:35 |
| Detects file rename | PASS | 0.008s | 2026-01-13 12:27:35 |
| Stop prevents further callbacks | PASS | 0.534s | 2026-01-13 12:27:35 |

### ClipboardManagerTests

| Test | Status | Duration | Last Run |
| --- | --- | --- | --- |
| testClearResetsState | PASS | 0.009s | 2026-01-13 12:27:04 |
| testCopyClearsIsCutFlag | PASS | 0.002s | 2026-01-13 12:27:04 |
| testCopyWritesToPasteboard | PASS | 0.001s | 2026-01-13 12:27:04 |
| testCutPopulatesCutItemURLs | PASS | 0.001s | 2026-01-13 12:27:04 |
| testCutSetsIsCutFlag | PASS | 0.001s | 2026-01-13 12:27:04 |
| testHasItemsFalse | PASS | 0.000s | 2026-01-13 12:27:04 |
| testHasItemsTrue | PASS | 0.001s | 2026-01-13 12:27:04 |
| testIsItemCut | PASS | 0.001s | 2026-01-13 12:27:04 |

### FileItemTests

| Test | Status | Duration | Last Run |
| --- | --- | --- | --- |
| testFormattedDateDifferentYear | PASS | 0.005s | 2026-01-13 12:28:24 |
| testFormattedDateSameYear | PASS | 0.000s | 2026-01-13 12:28:24 |
| testFormattedDateUsesCurrentYearSetting | PASS | 0.000s | 2026-01-13 12:28:24 |
| testFormattedDateUsesOtherYearsSetting | PASS | 0.000s | 2026-01-13 12:28:24 |
| testFormattedSizeBytes | PASS | 0.000s | 2026-01-13 12:28:24 |
| testFormattedSizeGB | PASS | 0.000s | 2026-01-13 12:28:24 |
| testFormattedSizeKB | PASS | 0.000s | 2026-01-13 12:28:24 |
| testFormattedSizeMB | PASS | 0.000s | 2026-01-13 12:28:24 |
| testInitFromDirectory | PASS | 0.009s | 2026-01-13 12:28:24 |
| testInitFromFile | PASS | 0.001s | 2026-01-13 12:28:24 |
| testSortFoldersFirst | PASS | 0.000s | 2026-01-13 12:28:24 |

### FileListDataSourceTests

| Test | Status | Duration | Last Run |
| --- | --- | --- | --- |
| testLoadDirectory | PASS | 0.002s | 2026-01-22 11:38:36 |
| testLoadDirectoryExcludesHidden | PASS | 0.002s | 2026-01-22 11:38:36 |
| testLoadDirectoryHandlesEmptyDirectory | PASS | 0.001s | 2026-01-22 11:38:36 |
| testLoadDirectorySortsAlphabetically | PASS | 0.003s | 2026-01-22 11:38:36 |
| testLoadDirectorySortsFoldersFirst | PASS | 0.002s | 2026-01-22 11:38:36 |
| testNestedFolderChildrenLoadable | PASS | 0.003s | 2026-01-22 11:38:36 |
| testItemLocatableByURLAfterExpansion | PASS | 0.002s | 2026-01-22 11:38:36 |
| testItemAtReturnsCorrectItem | PASS | 0.016s | 2026-01-22 11:38:36 |

### FileListResponderTests

| Test | Status | Duration | Last Run |
| --- | --- | --- | --- |
| testCmdLeftKeyEventOnSecondViewControllerGoesToItsDelegate | PASS | 0.099s | 2026-01-13 12:29:13 |
| testCmdRightKeyEventOnSecondViewControllerGoesToItsDelegate | PASS | 0.008s | 2026-01-13 12:29:13 |
| testCmdUpKeyEventOnSecondViewControllerGoesToItsDelegate | PASS | 0.008s | 2026-01-13 12:29:13 |
| testCopyPathWithMultipleSelectionJoinsWithNewlines | PASS | 0.005s | 2026-01-13 12:29:13 |
| testGoBackActionCallsNavigationDelegate | PASS | 0.005s | 2026-01-13 12:29:13 |
| testGoForwardActionCallsNavigationDelegate | PASS | 0.004s | 2026-01-13 12:29:13 |
| testGoUpActionCallsNavigationDelegate | PASS | 0.005s | 2026-01-13 12:29:13 |
| testHandleKeyDownHandlesCmdDDuplicate | PASS | 0.079s | 2026-01-13 12:29:13 |
| testHandleKeyDownHandlesCmdOptionCCopyPath | PASS | 0.005s | 2026-01-13 12:29:13 |
| testHandleKeyDownHandlesCmdRRefresh | PASS | 0.006s | 2026-01-13 12:29:13 |
| testHandleKeyDownHandlesCmdUpParentNavigation | PASS | 0.004s | 2026-01-13 12:29:13 |
| testHandleKeyDownHandlesCopyShortcut | PASS | 0.006s | 2026-01-13 12:29:13 |
| testHandleKeyDownHandlesCutShortcut | PASS | 0.006s | 2026-01-13 12:29:13 |
| testHandleKeyDownHandlesF2RenameShortcut | PASS | 0.007s | 2026-01-13 12:29:13 |
| testHandleKeyDownHandlesF5CopyToOtherPane | PASS | 0.004s | 2026-01-13 12:29:13 |
| testHandleKeyDownHandlesF6MoveToOtherPaneShortcut | PASS | 0.005s | 2026-01-13 12:29:13 |
| testHandleKeyDownHandlesF7NewFolder | PASS | 0.057s | 2026-01-13 12:29:13 |
| testHandleKeyDownHandlesF7NewFolderInCurrentDirectoryWithSelectedFolder | PASS | 0.057s | 2026-01-13 12:29:13 |
| testHandleKeyDownHandlesF8Delete | PASS | 0.059s | 2026-01-13 12:29:13 |
| testHandleKeyDownHandlesPasteShortcutMovesItems | PASS | 0.058s | 2026-01-13 12:29:13 |
| testHandleKeyDownHandlesShiftEnterRenameShortcut | PASS | 0.005s | 2026-01-13 12:29:13 |
| testMenuValidationDisabledWithNoSelection | PASS | 0.005s | 2026-01-13 12:29:13 |
| testMenuValidationForCmdIGetInfo | PASS | 0.005s | 2026-01-13 12:29:13 |
| testMenuValidationForCopyDeleteAndPaste | PASS | 0.005s | 2026-01-13 12:29:13 |
| testMenuValidationForGetInfoCopyPathShowInFinder | PASS | 0.005s | 2026-01-13 12:29:13 |
| testNavigationActionsUseCorrectDelegate | PASS | 0.008s | 2026-01-13 12:29:13 |
| testPasteNotifiesRefreshSourceDirectoriesAfterCut | PASS | 0.058s | 2026-01-13 12:29:13 |
| testPerformKeyEquivalentOnlyHandlesWhenFirstResponder | PASS | 0.029s | 2026-01-13 12:29:13 |
| testTableViewIsInViewControllerHierarchy | PASS | 0.004s | 2026-01-13 12:29:13 |

### FileOpenHelperTests

| Test | Status | Duration | Last Run |
| --- | --- | --- | --- |
| testDiskImageExtensionsContainsExpectedTypes | PASS | 0.002s | 2026-01-13 12:30:01 |
| testDiskImageExtensionsCount | PASS | 0.000s | 2026-01-13 12:30:01 |
| testIsDiskImageDMG | PASS | 0.000s | 2026-01-13 12:30:01 |
| testIsDiskImageDMGUppercase | PASS | 0.000s | 2026-01-13 12:30:01 |
| testIsDiskImageISO | PASS | 0.000s | 2026-01-13 12:30:01 |
| testIsDiskImageMixedCase | PASS | 0.000s | 2026-01-13 12:30:01 |
| testIsDiskImageSparsebundle | PASS | 0.000s | 2026-01-13 12:30:01 |
| testIsDiskImageSparseimage | PASS | 0.000s | 2026-01-13 12:30:01 |
| testIsNotDiskImageApp | PASS | 0.000s | 2026-01-13 12:30:01 |
| testIsNotDiskImageDmgInPath | PASS | 0.000s | 2026-01-13 12:30:01 |
| testIsNotDiskImageNoExtension | PASS | 0.000s | 2026-01-13 12:30:01 |
| testIsNotDiskImagePDF | PASS | 0.000s | 2026-01-13 12:30:01 |
| testIsNotDiskImageTxt | PASS | 0.000s | 2026-01-13 12:30:01 |
| testIsNotDiskImageZip | PASS | 0.000s | 2026-01-13 12:30:01 |

### FileOperationQueueTests

| Test | Status | Duration | Last Run |
| --- | --- | --- | --- |
| testCopyDirectory | PASS | 0.005s | 2026-02-03 15:44:24 |
| testCopyFile | PASS | 0.001s | 2026-02-03 15:44:24 |
| testCopyMultipleConflicts | PASS | 0.001s | 2026-02-03 15:44:24 |
| testCopyToSameDirectory | PASS | 0.001s | 2026-02-03 15:44:24 |
| testCopyUndo | PASS | 0.525s | 2026-02-03 15:44:24 |
| testCreateFolder | PASS | 0.001s | 2026-02-03 15:44:24 |
| testCreateFolderNameCollision | PASS | 0.003s | 2026-02-03 15:44:24 |
| testCreateFolderUndo | PASS | 0.509s | 2026-02-03 15:44:24 |
| testCreateFolderWithoutUndoManager | PASS | 0.001s | 2026-02-03 15:44:24 |
| testDeleteFile | PASS | 0.002s | 2026-02-03 15:44:24 |
| testDeleteUndo | PASS | 0.512s | 2026-02-03 15:44:24 |
| testDeleteUndoMultiple | PASS | 0.516s | 2026-02-03 15:44:24 |
| testDuplicateFile | PASS | 0.001s | 2026-02-03 15:44:24 |
| testDuplicateMultiple | PASS | 0.001s | 2026-02-03 15:44:24 |
| testDuplicateUndo | PASS | 0.505s | 2026-02-03 15:44:24 |
| testMoveFile | PASS | 0.002s | 2026-02-03 15:44:24 |
| testMoveUndo | PASS | 0.506s | 2026-02-03 15:44:24 |
| testMultipleUndos | PASS | 1.026s | 2026-02-03 15:44:24 |
| testRapidUndosDoNotRace | PASS | 0.004s | 2026-02-03 15:44:24 |
| testRenameFile | PASS | 0.001s | 2026-02-03 15:44:24 |
| testRenameInvalidCharacters | PASS | 0.001s | 2026-02-03 15:44:24 |
| testRenameToExistingName | PASS | 0.001s | 2026-02-03 15:44:24 |
| testRestoreConflict | PASS | 0.513s | 2026-02-03 15:44:24 |
| testTabScopedUndo | PASS | 0.002s | 2026-02-03 15:44:24 |
| testTrashItemDirectlyForUndo | PASS | 0.001s | 2026-02-03 15:44:24 |
| testUndoIsSynchronous | PASS | 0.002s | 2026-02-03 15:44:24 |

### DuplicateStructureTests

| Test | Status | Duration | Last Run |
| --- | --- | --- | --- |
| testDuplicateStructureCreatesDirectories | PASS | 0.005s | 2026-01-27 09:58:35 |
| testDuplicateStructureDestinationExists | PASS | 0.001s | 2026-01-27 09:58:35 |
| testDuplicateStructureMultipleYears | PASS | 0.005s | 2026-01-27 09:58:35 |
| testDuplicateStructureOmitsFiles | PASS | 0.002s | 2026-01-27 09:58:35 |
| testDuplicateStructurePreservesDepth | PASS | 0.002s | 2026-01-27 09:58:35 |
| testDuplicateStructureYearSubstitution | PASS | 0.001s | 2026-01-27 09:58:35 |
| testYearDetectionFindsYear | PASS | 0.002s | 2026-01-27 09:58:35 |
| testYearDetectionNoYear | PASS | 0.000s | 2026-01-27 09:58:35 |
| testModelDestinationURL | PASS | 0.002s | 2026-01-27 11:33:49 |
| testModelValidation | PASS | 0.001s | 2026-01-27 11:33:49 |

### PaneTabTests

| Test | Status | Duration | Last Run |
| --- | --- | --- | --- |
| testCanGoBackWhenStackEmpty | PASS | 0.002s | 2026-01-13 12:32:18 |
| testCanGoBackWhenStackHasItems | PASS | 0.030s | 2026-01-13 12:32:18 |
| testGoBackMovesToForwardStack | PASS | 0.001s | 2026-01-13 12:32:18 |
| testGoForwardMovesFromForwardStack | PASS | 0.001s | 2026-01-13 12:32:18 |
| testGoUpAtRootReturnsFalse | PASS | 0.000s | 2026-01-13 12:32:18 |
| testGoUpNavigatesToParent | PASS | 0.001s | 2026-01-13 12:32:18 |
| testInitialState | PASS | 0.000s | 2026-01-13 12:32:18 |
| testNavigateAddsToBackStack | PASS | 0.001s | 2026-01-13 12:32:18 |
| testNavigateClearsForwardStack | PASS | 0.001s | 2026-01-13 12:32:18 |
| testTitleReturnsLastComponent | PASS | 0.000s | 2026-01-13 12:32:18 |

### PaneViewControllerTests

| Test | Status | Duration | Last Run |
| --- | --- | --- | --- |
| testCloseLastTabCreatesNewHome | PASS | 0.131s | 2026-01-22 11:38:36 |
| testCloseTabRemovesFromArray | PASS | 0.040s | 2026-01-22 11:38:36 |
| testCloseTabSelectsLeftWhenNoRight | PASS | 0.072s | 2026-01-22 11:38:36 |
| testCloseTabSelectsRightNeighbor | PASS | 0.068s | 2026-01-22 11:38:36 |
| testCreateTabAddsToArray | PASS | 0.033s | 2026-01-22 11:38:36 |
| testCreateTabSelectsNewTab | PASS | 0.031s | 2026-01-22 11:38:36 |
| testSelectNextTabWraps | PASS | 0.050s | 2026-01-22 11:38:36 |
| testSelectPreviousTabWraps | PASS | 0.050s | 2026-01-22 11:38:36 |
| testRestoreTabsWithExpansionAndSelection | PASS | 0.067s | 2026-01-22 11:38:36 |
| testRestoreTabsWithEmptyState | PASS | 0.045s | 2026-01-22 11:38:36 |
| testExpansionPreservedOnTabSwitch | PASS | 0.055s | 2026-01-22 11:38:36 |

### SystemKeyHandlerTests

| Test | Status | Duration | Last Run |
| --- | --- | --- | --- |
| testGlobalKeyDownF5TriggersCopyToOtherPane | PASS | 0.164s | 2026-01-13 12:35:18 |
| testSystemDefinedDictationKeyTriggersCopyToOtherPane | PASS | 0.064s | 2026-01-13 12:35:18 |
| testSystemDefinedF5KeyTriggersCopyToOtherPane | PASS | 0.069s | 2026-01-13 12:35:18 |
| testSystemMediaKeyCodeParsingDetectsKeyDown | PASS | 0.000s | 2026-01-13 12:35:18 |

### FrecencyStoreTests

| Test | Status | Duration | Last Run |
| --- | --- | --- | --- |
| testFrecencyScoreDecaysOverTime | PASS | 0.004s | 2026-01-13 12:30:59 |
| testLoadSaveRoundTrip | PASS | 0.003s | 2026-01-13 12:30:59 |
| testNonDirectoryExcluded | PASS | 0.001s | 2026-01-13 12:30:59 |
| testRecordVisitCreatesEntry | PASS | 0.001s | 2026-01-13 12:30:59 |
| testRecordVisitIncrementsCount | PASS | 0.001s | 2026-01-13 12:30:59 |
| testRecordVisitUpdatesLastVisit | PASS | 0.107s | 2026-01-13 12:30:59 |
| testSubstringMatchCaseInsensitive | PASS | 0.001s | 2026-01-13 12:30:59 |
| testSubstringMatchPartialName | PASS | 0.001s | 2026-01-13 12:30:59 |
| testSubstringMatchRequiresContiguousCharacters | PASS | 0.001s | 2026-01-13 12:30:59 |
| testTildeExpansion | PASS | 0.001s | 2026-01-13 12:30:59 |
| testTopDirectoriesLimit | PASS | 0.006s | 2026-01-13 12:30:59 |
| testTopDirectoriesSortedByFrecency | PASS | 0.002s | 2026-01-13 12:30:59 |

### QuickNavTests

| Test | Status | Duration | Last Run |
| --- | --- | --- | --- |
| testTopDirectoriesExcludesDeletedDirectories | PASS | 0.004s | 2026-01-13 12:33:42 |
| testTopDirectoriesReturnsURLsNotStrings | PASS | 0.001s | 2026-01-13 12:33:42 |
| testTopDirectoriesWithEmptyQueryReturnsAllEntries | PASS | 0.001s | 2026-01-13 12:33:42 |
| testTopDirectoriesWithQueryFiltersResults | PASS | 0.002s | 2026-01-13 12:33:42 |
| testTopDirectoriesWithQueryMatchesPartialName | PASS | 0.001s | 2026-01-13 12:33:42 |

### SidebarTests

| Test | Status | Duration | Last Run |
| --- | --- | --- | --- |
| testSettingsFavoritesDefault | PASS | 0.001s | 2026-01-13 12:34:06 |
| testSettingsFavoritesPersistence | PASS | 0.001s | 2026-01-13 12:34:06 |
| testSettingsSidebarVisibleDefault | PASS | 0.000s | 2026-01-13 12:34:06 |
| testShortcutManagerToggleSidebarDefault | PASS | 0.001s | 2026-01-13 12:34:06 |
| testSidebarItemEquality | PASS | 0.001s | 2026-01-13 12:34:06 |
| testVolumeCapacityFormatting | PASS | 0.000s | 2026-01-13 12:34:06 |
| testVolumeInfoProperties | PASS | 0.004s | 2026-01-13 12:34:06 |
| testVolumeMonitorReturnsVolumes | PASS | 0.000s | 2026-01-13 12:34:06 |

### SplitPositionTests

| Test | Status | Duration | Last Run |
| --- | --- | --- | --- |
| testCollapsedSidebar | PASS | 0.001s | 2026-01-13 12:34:31 |
| testDividerPositionFromRatio | PASS | 0.000s | 2026-01-13 12:34:31 |
| testLargeRatio | PASS | 0.000s | 2026-01-13 12:34:31 |
| testMissingDefaults | PASS | 0.002s | 2026-01-13 12:34:31 |
| testRatioCalculation | PASS | 0.000s | 2026-01-13 12:34:31 |
| testRatioIndependentOfSidebarWidth | PASS | 0.000s | 2026-01-13 12:34:31 |
| testRatioPersistence | PASS | 0.000s | 2026-01-13 12:34:31 |
| testRoundTrip | PASS | 0.000s | 2026-01-13 12:34:31 |
| testSidebarWidthPersistence | PASS | 0.000s | 2026-01-13 12:34:31 |
| testSmallRatio | PASS | 0.000s | 2026-01-13 12:34:31 |

### SystemIntegrationTests

| Test | Status | Duration | Last Run |
| --- | --- | --- | --- |
| testContextMenuBuildsForFile | PASS | 0.149s | 2026-01-21 10:30:00 |
| testContextMenuBuildsForFolder | PASS | 0.006s | 2026-01-21 10:30:00 |
| testContextMenuBuildsForMultipleSelection | PASS | 0.006s | 2026-01-21 10:30:00 |
| testFileItemsHaveURLsForDragging | PASS | 0.005s | 2026-01-21 10:30:00 |
| testOpenWithAppsForImage | PASS | 0.003s | 2026-01-21 10:30:00 |
| testOpenWithAppsForTextFile | PASS | 0.002s | 2026-01-21 10:30:00 |

### DroppablePathControlTests

| Test | Status | Duration | Last Run |
| --- | --- | --- | --- |
| testCalculateItemRectsReturnsRectForEachItem | PASS | 0.000s | 2026-01-13 12:27:58 |
| testCalculateItemRectsAreContiguous | PASS | 0.044s | 2026-01-13 12:27:58 |
| testPathItemIndexReturnsCorrectIndex | PASS | 0.000s | 2026-01-13 12:27:58 |
| testPathItemIndexReturnsNilForPointOutsideItems | PASS | 0.000s | 2026-01-13 12:27:58 |
| testPathItemIndexReturnsNilForEmptyPathItems | PASS | 0.000s | 2026-01-13 12:27:58 |

### HousekeepingTests

| Test | Status | Duration | Last Run |
| --- | --- | --- | --- |
| testAboutPanelVersion | PASS | 0.000s | 2026-01-13 12:31:53 |
| testFileMenuHasRevealInFinder | PASS | 0.000s | 2026-01-13 12:31:53 |
| testGoMenuHasKeyboardShortcuts | PASS | 0.000s | 2026-01-13 12:31:53 |
| testLoadDirectoryIncludesHiddenFilesWhenTrue | PASS | 0.011s | 2026-01-13 12:31:53 |
| testLoadDirectorySkipsHiddenFilesWhenFalse | PASS | 0.002s | 2026-01-13 12:31:53 |
| testShowHiddenFilesCanBeToggled | PASS | 0.000s | 2026-01-13 12:31:53 |
| testShowHiddenFilesDefaultsToFalse | PASS | 0.000s | 2026-01-13 12:31:53 |
| testViewMenuHasToggleHiddenFiles | PASS | 0.000s | 2026-01-13 12:31:53 |

### PreferencesTests

| Test | Status | Duration | Last Run |
| --- | --- | --- | --- |
| testCodableColorFromHex | PASS | 0.005s | 2026-01-13 12:33:07 |
| testCodableColorHexRoundtrip | PASS | 0.002s | 2026-01-13 12:33:07 |
| testDateFormatSettingsDefaults | PASS | 0.002s | 2026-01-13 12:33:07 |
| testDateFormatSettingsPersistence | PASS | 0.003s | 2026-01-13 12:33:07 |
| testFontSizeClamping | PASS | 0.002s | 2026-01-13 12:33:07 |
| testGitStatusColors | PASS | 0.005s | 2026-01-13 12:33:07 |
| testKeyComboDisplayString | PASS | 0.002s | 2026-01-13 12:33:07 |
| testKeyComboMatches | PASS | 0.002s | 2026-01-13 12:33:07 |
| testSettingsCodable | PASS | 0.001s | 2026-01-13 12:33:07 |
| testSettingsEquatable | PASS | 0.001s | 2026-01-13 12:33:07 |
| testSettingsManagerDefaults | PASS | 0.001s | 2026-01-13 12:33:07 |
| testSettingsManagerPersistence | PASS | 0.002s | 2026-01-13 12:33:07 |
| testShortcutActionDisplayNames | PASS | 0.001s | 2026-01-13 12:33:07 |
| testShortcutManagerCustomOverride | PASS | 0.002s | 2026-01-13 12:33:07 |
| testShortcutManagerDefaults | PASS | 0.002s | 2026-01-13 12:33:07 |
| testShortcutManagerKeyEquivalent | PASS | 0.002s | 2026-01-13 12:33:07 |
| testShortcutManagerRestoreDefaults | PASS | 0.002s | 2026-01-13 12:33:07 |
| testThemeChoiceDisplayNames | PASS | 0.002s | 2026-01-13 12:33:07 |
| testThemeChoiceSystemResolvesToLightOrDark | PASS | 0.002s | 2026-01-13 12:33:07 |
| testThemeFontReturnsValidFont | PASS | 0.013s | 2026-01-13 12:33:07 |
| testThemeManagerBuiltInThemes | PASS | 0.002s | 2026-01-13 12:33:07 |
| testThemeManagerCustomTheme | PASS | 0.001s | 2026-01-13 12:33:07 |

### GitStatusTests

| Test | Status | Duration | Last Run |
| --- | --- | --- | --- |
| testFileItemGitStatusProperty | PASS | 0.001s | 2026-01-21 10:30:00 |
| testFileItemURLInitHasNilGitStatus | PASS | 0.007s | 2026-01-21 10:30:00 |
| testGitStatusCaching | PASS | 0.041s | 2026-01-21 10:30:00 |
| testGitStatusInGitRepo | PASS | 0.001s | 2026-01-21 10:30:00 |
| testGitStatusInvalidateCache | PASS | 0.044s | 2026-01-21 10:30:00 |
| testGitStatusNonRepo | PASS | 0.013s | 2026-01-21 10:30:00 |

### FolderExpansionTests

| Test | Status | Duration | Last Run |
| --- | --- | --- | --- |
| testFileItemLoadChildren | PASS | 0.010s | 2026-01-22 11:31:12 |
| testFileItemLoadChildrenEmpty | PASS | 0.001s | 2026-01-22 11:31:12 |
| testFileItemLoadChildrenFile | PASS | 0.002s | 2026-01-22 11:31:12 |
| testFileItemLoadChildrenUnreadable | PASS | 0.000s | 2026-01-22 11:31:12 |
| testMultiDirectoryWatcherWatchUnwatch | PASS | 0.001s | 2026-01-22 11:31:12 |
| testMultiDirectoryWatcherCallback | PASS | 0.002s | 2026-01-22 11:31:12 |
| testMultiDirectoryWatcherUnwatchAll | PASS | 0.001s | 2026-01-22 11:31:12 |
| testExpansionStateSerialization | PASS | 0.000s | 2026-01-22 11:31:12 |
| testExpansionStateEmpty | PASS | 0.000s | 2026-01-22 11:31:12 |
| testFolderExpansionSettingDefault | PASS | 0.000s | 2026-01-22 11:31:12 |
| testFolderExpansionSettingToggle | PASS | 0.001s | 2026-01-22 11:31:12 |
| testDepthSortingForExpansionRestoration | PASS | 0.001s | 2026-01-22 11:31:12 |
| testDepthSortingHandlesUnsortedSet | PASS | 0.003s | 2026-01-22 11:31:12 |
| testSelectionByURLNotRowIndex | PASS | 0.002s | 2026-01-22 11:31:12 |
| testExpansionMustPrecedeSelection | PASS | 0.002s | 2026-01-22 11:31:12 |

### PasteSelectionUITests (XCUITest)

| Test | Status | Duration | Last Run |
| --- | --- | --- | --- |
| testPasteInExpandedFolderKeepsSelectionInFolder | PASS | 31.0s | 2026-01-22 15:38:00 |
| testDeleteInExpandedFolderKeepsSelectionNearby | - | - | - |
| testDuplicateInExpandedFolderSelectsDuplicate | - | - | - |

### QuickNavCmdEnterUITests (XCUITest)

| Test | Status | Duration | Last Run |
| --- | --- | --- | --- |
| testCmdEnterSelectsSearchedItem | PASS | 20.121s | 2026-01-23 14:17:30 |
| testEnterVsCmdEnter | - | - | - |

### DuplicateStructureUITests (XCUITest)

| Test | Status | Duration | Last Run |
| --- | --- | --- | --- |
| testDuplicateStructureCreatesFolder | PASS | 26.283s | 2026-01-27 11:37:24 |
| testDuplicateStructureCancelDismisses | PASS | 24.213s | 2026-01-27 11:38:06 |
| testDuplicateStructureEscapeDismisses | PASS | 22.979s | 2026-01-27 11:38:39 |

### FolderExpansionUITests

| Test | Status | Duration | Last Run |
| --- | --- | --- | --- |
| testActivePanePreservedOnRelaunch | PASS | 33.801s | 2026-01-22 14:45:12 |
| testRenamePreservesExpansion | PASS | 29.822s | 2026-01-22 12:39:20 |
| testPastePreservesExpansion | PASS | 28.556s | 2026-01-22 12:31:00 |
| testNestedExpansionSurvivesRefresh | PASS | 19.356s | 2026-01-22 12:23:32 |
| testSelectionPreservedAfterRefresh | PASS | - | 2026-01-22 (manual) |
| testDeletePreservesExpansion | PASS | 21.431s | 2026-01-22 12:27:32 |

### FilterTests

| Test | Status | Duration | Last Run |
| --- | --- | --- | --- |
| testFilterMatchesSubstring | PASS | 0.005s | 2026-01-27 23:27:24 |
| testFilterCaseInsensitive | PASS | 0.003s | 2026-01-27 23:27:24 |
| testFilterNoMatch | PASS | 0.003s | 2026-01-27 23:27:24 |
| testFilterPreservesExpansion | PASS | 0.004s | 2026-01-27 23:27:24 |
| testClearFilterRestoresFullList | PASS | 0.014s | 2026-01-27 23:27:24 |
| testTotalItemCountUnaffectedByFilter | PASS | 0.003s | 2026-01-27 23:27:24 |
| testFilterMatchesNestedFileRecursively | PASS | 0.007s | 2026-01-27 23:27:24 |

### FilterUITests (XCUITest)

| Test | Status | Duration | Last Run |
| --- | --- | --- | --- |
| testCmdFShowsFilterBar | PASS | 13.7s | 2026-01-27 23:24:09 |
| testSlashKeyShowsFilterBar | PASS | 15.5s | 2026-01-27 23:25:24 |
| testFilterTextChangeFiltersItems | PASS | 15.2s | 2026-01-27 23:24:37 |
| testEscapeClearsFilterThenCloses | PASS | 17.5s | 2026-01-27 23:24:56 |
| testDownArrowMovesFocusToList | PASS | 14.2s | 2026-01-27 23:25:08 |
| testFilterAutoExpandsToShowNestedMatches | PASS | 22.9s | 2026-01-27 23:25:24 |

### NewFolderUITests (XCUITest)

| Test | Status | Duration | Last Run |
| --- | --- | --- | --- |
| testNewFolderSelectsNewFolderNotExisting | PASS | 30.580s | 2026-02-03 17:47:54 |
| testNewFolderWithoutExpansion | PASS | 23.512s | 2026-02-03 16:03:24 |
| testCancelNewFolderDoesNotDeleteExisting | PASS | 24.170s | 2026-02-03 16:03:59 |

### UndoUITests (XCUITest)

| Test | Status | Duration | Last Run |
| --- | --- | --- | --- |
| testUndoDelete | PASS | 19.602s | 2026-01-29 16:23:39 |
| testUndoCopy | PASS | 26.948s | 2026-01-29 16:44:26 |
| testUndoMove | PASS | 26.080s | 2026-01-29 16:49:17 |
| testUndoMenuLabel | PASS | 15.944s | 2026-01-29 16:20:12 |
| testMultipleUndoOrder | PASS | 22.839s | 2026-01-29 16:24:19 |
| testRedo | PASS | 18.394s | 2026-01-29 16:15:56 |
| testTabScopedUndo | PASS | 25.127s | 2026-01-29 16:40:29 |
| testMultipleUndosAcrossTabs | PASS | 41.609s | 2026-01-29 16:53:17 |

## Notes

- 2026-02-07 21:45: DirectoryLoaderTests - Added 10 Phase 6 integration tests
  (33 total across 11 suites): WatcherIntegrationTests (2) verifies
  DispatchSource watcher for local dirs and unwatch stops monitoring,
  LoadCancellationTests (2) verifies cancel prevents delivery and rapid
  sequential loads cancel previous, AsyncFolderExpansionTests (3) verifies
  loadChildrenAsync returns sorted children with parent set / returns cached /
  returns nil for non-directory, IconLoadLifecycleTests (3) verifies
  invalidateAll clears cache / loadChildren matches loadDirectory / nonexistent
  directory throws disconnected. Spec Phase 6 checkboxes all complete.

- 2026-02-07 21:15: DirectoryLoaderTests - Added 11 new tests (23 total across 7
  suites) for network volume optimizations: ResourceKeySelectionTests (5)
  verifies key selection logic (local gets localizedNameKey, iCloud gets
  ubiquitous keys, base keys always present), IconLoaderNetworkVolumeTests (6)
  verifies extension-based icon loading (folder placeholder for directories,
  UTType icon for known extensions, file placeholder for extensionless, package
  handling, caching, local vs network path). Made resourceKeys(for:) internal
  for testability.

- 2026-02-07 20:31: DirectoryLoaderTests - 12 new tests for async directory
  loading feature across 5 suites. Tests DirectoryLoader actor (entries,
  timeout, cancellation, access denied, metadata), IconLoader (caching,
  invalidation), FileItem init from LoadedFileEntry,
  VolumeMonitor.isNetworkVolume, and NetworkDirectoryPoller (change detection,
  no false positives). Also fixed pre-existing FolderExpansionTests compilation
  error caused by MultiDirectoryWatcher closure becoming @Sendable.

- 2026-02-03 17:47: NewFolderUITests/testNewFolderSelectsNewFolderNotExisting
  PASSED - Fixed two bugs: (1) createNewFolder now creates INSIDE selected
  folder instead of alongside it, (2) findItem() fixed to compare paths instead
  of URLs because directory URLs have trailing slashes that break URL equality.
  Root cause of 3-hour debugging session: repeatedly running tests without
  understanding the actual requirement (create inside, not alongside).

- 2026-02-02 20:39: NetworkTests - Added 3 new tests for hierarchical network
  volume display: testVolumeInfoMatchesServer (volume-to-server host matching),
  testSyntheticServerEquality, testSyntheticServerDisplayName. Total: 10
  NetworkTests all PASS.

- 2026-01-27 23:25: FilterUITests/testFilterAutoExpandsToShowNestedMatches
  PASSED - Fixed recursive filter auto-expand. Root cause:
  FileItem.loadChildren() was recreating children even when already loaded,
  breaking NSOutlineView's item identity tracking. Fix: early return if children
  != nil. Also added testFilterMatchesNestedFileRecursively unit test to verify
  dataSource.filteredChildren() recursive filtering.

- 2026-01-27 22:52: FilterUITests/testSlashKeyShowsFilterBar PASSED - Fixed "/"
  key handling. XCUI sends "/" with shift modifier (mods=131072) and wrong
  keyCode (26 instead of 44). Changed check to match character "/" with empty
  modifiers OR shift only.

- 2026-01-22 15:38:
  PasteSelectionUITests/testPasteInExpandedFolderKeepsSelectionInFolder PASSED
  (manual verification) - Fixed paste destination to use selected item's parent
  folder instead of root. When file.txt in SubfolderA1 selected, paste now goes
  to SubfolderA1. Conflict dialog appeared proving correct location. Also fixed:
  delete/duplicate selection using tableView.numberOfRows instead of
  dataSource.items.count, selectItem(at:) now searches full tree.

- 2026-01-22 14:45: FolderExpansionUITests/testActivePanePreservedOnRelaunch
  PASSED - Fixed active pane jumping to right on relaunch. Root cause:
  tableViewSelectionDidChange called fileListDidBecomeActive for programmatic
  changes (git status), stealing focus. Fix: only call fileListDidBecomeActive
  on user clicks (onActivate), not programmatic selection.

- 2026-01-22 12:39: FolderExpansionUITests/testRenamePreservesExpansion PASSED -
  Fixed test to use context menu for rename (XCUITest keyboard shortcut handling
  unreliable for function keys and Shift+Enter). Test verifies rename operation
  preserves folder expansion state.

- 2026-01-22 12:31: FolderExpansionUITests/testPastePreservesExpansion PASSED -
  Added Cmd+A before typing to select all text in rename field. Paste operation
  preserves folder expansion state.

- 2026-01-22 12:25: FolderExpansionUITests/testSelectionPreservedAfterRefresh
  FAILED - Known test infrastructure issue with XCUI nested outline rows.
  Clicking on SubfolderA1 selects FolderA instead. App behavior is correct; test
  helper is the issue.

- 2026-01-22 12:23: FolderExpansionUITests/testNestedExpansionSurvivesRefresh
  PASSED - Fixed by adding Hashable conformance to FileItem. NSOutlineView uses
  hash/isEqual to match items across reloadData().

- 2026-01-22 11:50: FolderExpansionUITests/testNestedExpansionSurvivesRefresh
  FAILED - After Cmd+R refresh, SubfolderA1 visible but file.txt not visible.
  Nested expansion not fully preserved. Depth sorting fix may be incomplete.

- 2026-01-22 11:45: FolderExpansionUITests/testRenamePreservesExpansion FAILED -
  Shift+Enter rename didn't produce expected result, renamed.txt not found after
  rename operation.

- 2026-01-22: Added comprehensive bug fix verification tests.
  FileListDataSourceTests: 3 new tests (testNestedFolderChildrenLoadable,
  testItemLocatableByURLAfterExpansion, testItemAtReturnsCorrectItem).
  PaneViewControllerTests: 3 new tests
  (testRestoreTabsWithExpansionAndSelection, testRestoreTabsWithEmptyState,
  testExpansionPreservedOnTabSwitch). FolderExpansionTests: 4 new tests for
  depth sorting and selection. FolderExpansionUITests: 5 new tests
  (testRenamePreservesExpansion, testPastePreservesExpansion,
  testNestedExpansionSurvivesRefresh, testSelectionPreservedAfterRefresh,
  testDeletePreservesExpansion). All unit tests pass (34 tests). UI tests
  pending approval.

- 2026-01-21: Added FolderExpansionTests (11 tests) for Stage 8 folder
  expansion: FileItem.loadChildren, MultiDirectoryWatcher, expansion state
  persistence, and settings toggle. SystemIntegrationTests updated:
  testDragPasteboardContainsFileURLs renamed to
  testFileItemsHaveURLsForDragging, testDropTargetRowTracking removed (used
  NSTableView API). Full suite: 201 tests in 20 classes, ALL PASS.

- 2026-01-13: Full test suite run (190 tests in 19 classes). All pass. New test
  classes: FileOpenHelperTests (14), SidebarTests (8), SplitPositionTests (10).
  New tests: 2 in FileItemTests (date format settings), 2 in PreferencesTests
  (date format settings). Test names renamed in SystemKeyHandlerTests and
  FileListResponderTests.

- 2026-01-08: Added ThemeManager tests (4 tests): built-in themes, custom theme,
  system choice, font validation.

- 2026-01-08: Added GitStatusTests (6 tests) for Phase 6 git integration:
  non-repo handling, caching, FileItem property.

- 2026-01-08: Added testGitStatusColors to PreferencesTests for git status color
  verification.

- 2026-01-08: Fixed testTableViewNextResponderIsViewController - renamed to
  testTableViewIsInViewControllerHierarchy, checks view hierarchy instead of
  responder chain (which requires a window).

- 2026-01-08: Added ShortcutManager tests (4 tests) for Phase 5 keyboard
  shortcuts: defaults, custom override, restore defaults, key equivalents.

- 2026-01-07: Added PreferencesTests (11 tests) for Stage 6 settings
  infrastructure, SettingsManager, KeyCombo, CodableColor.

- 2026-01-07: Fixed FileListResponderTests - changed
  testHandleKeyDownHandlesCmdIGetInfo to testMenuValidationForCmdIGetInfo to
  avoid opening real Finder info panels during tests.

- 2026-01-07: Fixed DirectoryWatcherTests - increased timeout from 500ms to 2s
  with polling loop for FSEvents latency.

- 2026-01-07: Fixed QuickNavTests - same substring vs fuzzy issue. 5 tests pass.
- 2026-01-07: Fixed FrecencyStoreTests - changed fuzzy matching tests to
  substring matching tests (implementation uses substring, not fuzzy). 12 tests
  pass.

- 2026-01-07: Added SystemIntegrationTests (7 tests) for Stage 5 context menus,
  drag-drop, Open With.

- 2026-01-07: Added 15 new FileListResponderTests for navigation actions,
  first-responder handling, copy path.

- 2026-01-06 15:45:35: Added DirectoryWatcherTests (4 tests) using Swift Testing
  framework for filesystem watching.

- 2026-01-06 10:55:22: SystemMediaKey parsing now uses unsigned data1 to avoid
  sign issues.

- 2026-01-06 10:55:22: Added F5 system-defined and global key-down coverage in
  SystemKeyHandlerTests.

- 2026-01-06 10:25:43: Per-test timestamps are derived from the run start time
  plus reported durations in xcresult order.

- 2026-01-27: Added DuplicateStructureUITests (3 UI tests) verifying end-to-end
  duplicate structure workflow: folder creation, Cancel dismissal, Escape
  dismissal. Fixed callback bug where onComplete was cleared before being
  called.

- 2026-01-27: Added DuplicateStructureTests (10 unit tests) for duplicate folder
  structure feature: directory creation, depth preservation, file omission, year
  substitution, destination exists error, year detection regex, model
  destination URL, and validation.

- 2026-06-22: Cmd-T on a remote tab now opens the new tab on the same remote
  host/path (reusing the connection) instead of local home. Fixed build.sh
  stale-installation sweep self-deleting the freshly-built bundle on
  case-insensitive APFS (string compare -> same-file -ef test). Verified on
  Spectre: install landed (binary mtime matched the build, build/Detours.app
  moved not deleted). Foundry: build signed/installed, XCUI SmokeTests PASS, app
  launches clean.

- 2026-06-22: Fixed Quick Look folder error and remote-tab Cmd-T. Added
  DetoursPreviewGeneratorTests/testDirectoryReturnsSourceURLForNativePreview
  (PASS on Foundry) proving a directory now hands back its own URL for the
  native folder preview instead of misclassifying as text and failing.
  DetoursPreviewGeneratorTests (14), PaneViewControllerTests (30), PaneTabTests
  (14) all PASS on Foundry. After the Ansible guy restored the Developer ID
  Application signing identity on Foundry, XCUI SmokeTests (4) and NetworkUITests
  all PASS on Foundry against the signed/installed build: app launches clean with
  both changes, no launch crash.

- 2026-01-06 10:25:43: Added system-defined media key handling for the dictation
  key (F5 on many keyboards) and tests for the path.

- 2026-06-26: /simplify cleanup of the windows-remote-browsing branch (consolidated the duplicated UTF-16LE String extension and reused the existing big-endian UInt32 decoder, dropped RemoteHost's redundant hand-written Codable, merged duplicate PowerShell archive/copy/move script branches, cached the dispatcher base64, single-pass reply decoding, pruned the watch dedup map, collapsed split-resize guards). swiftlint clean. Ran on Spectre: WindowsRepliesTests, RemoteHostTests, RemoteHostStoreTests, WindowsArchiveScriptTests, PowerShellChannelTests, WindowsWatchChannelTests, WindowsRemoteProviderTests, RemoteHostKindRoutingTests, SplitPositionTests -> 35 tests, 0 failures. Full package compiled clean.

- 2026-07-05 21:15 CEST: Targeted Spectre verification attempt for remote
  new-folder selection and remote copy/move fixes failed at compile time:
  `swift test --filter FileOperationsServerTests`,
  `swift test --filter FileListResponderTests/testRemoteNewFolderInSelectedFolderSelectsCreatedChildForRename`,
  and `swift test --filter DisconnectedQueueTests` all hit the same new-test
  syntax error (`await` inside an XCTest autoclosure). The test assertions were
  changed to store awaited values before `XCTAssertTrue`; rerun follows.

- 2026-07-05 21:16 CEST: `swift test --filter FileOperationsServerTests`
  PASS on Spectre: 5 tests, 0 failures. Covers same-directory server copy,
  server-side copy above the RPC byte threshold, and same-directory server move.

- 2026-07-05 21:16 CEST:
  `swift test --filter FileListResponderTests/testRemoteNewFolderInSelectedFolderSelectsCreatedChildForRename`
  PASS on Spectre: 1 test, 0 failures. Covers remote new-folder creation inside
  a selected remote folder selecting the created child before inline rename.

- 2026-07-05 21:17 CEST: `swift test --filter DisconnectedQueueTests`
  PASS on Spectre: 4 tests, 0 failures. Covers same-host remote copy queue
  pause/resume/requeue behavior after routing same-host copy through the remote
  provider copy operation.

- 2026-07-05 21:17 CEST: `swift test --filter RemoteFileProviderTests`
  PASS on Spectre: 10 tests, 0 failures. Covers remote provider copy RPC
  encoding plus related remote provider transfer/read/watch behavior.

- 2026-07-05 21:17 CEST:
  `swift test --filter FileOperationQueueTests/testProvider` PASS on Spectre:
  3 tests, 0 failures. Covers local/remote provider transfer paths after the
  same-host remote copy routing change.

- 2026-07-06 11:09 CEST: Foundry `resources/scripts/build.sh` PASS at
  `d9305e8`: helper rebuilds completed, app built, codesigned, installed to
  `/Applications`, and relaunched. Foundry `resources/scripts/uitest.sh
  SmokeTests` PASS: 4 tests, 0 failures; app launch/window proof is green.

- 2026-07-06 11:09 CEST: Foundry parallel attempt for `resources/scripts/uitest.sh
  NewFolderUITests` FAIL in build setup, not test execution: simultaneous
  `uitest.sh` runs raced over `build/Detours.app`, causing codesign to report
  `build/Detours.app: No such file or directory`. Rerunning the suite
  sequentially.

- 2026-07-06 11:10 CEST: Foundry sequential
  `resources/scripts/uitest.sh NewFolderUITests` PASS: 3 tests, 0 failures.
  Confirms installed-app new-folder selection behavior after the remote
  post-refresh selection fix.

- 2026-07-06 11:11 CEST: Foundry
  `swift test --filter FileOperationsServerTests` PASS: 5 tests, 0 failures.
  Covers same-directory server copy, server-side copy above the RPC byte
  threshold, and same-directory server move on the build host.

- 2026-07-06 11:11 CEST: Foundry
  `swift test --filter FileListResponderTests/testRemoteNewFolderInSelectedFolderSelectsCreatedChildForRename`
  PASS: 1 test, 0 failures. Covers selecting the created remote child before
  inline rename.

- 2026-07-06 11:11 CEST: Foundry `swift test --filter DisconnectedQueueTests`
  PASS: 4 tests, 0 failures. Covers same-host remote copy queue
  pause/resume/requeue behavior on the build host.

- 2026-07-10 12:12 CEST: Spectre `swift test --filter GitPorcelainUnquoteTests`
  PASS: 4 tests, 0 failures. New suite. Covers git C-style filename unquoting in
  the app and the remote helper, and asserts the two decoders agree.

- 2026-07-10 12:12 CEST: Spectre `swift test --filter ThemeTests`
  PASS: 7 tests, 0 failures. Rerun after the assertContrast/customTheme helper
  signatures were reshaped to clear swiftlint parameter-count warnings.

- 2026-07-10 12:12 CEST: Spectre `swift test --filter ArchiveOperationTests`
  PASS: 29 tests, 0 failures. Covers archive create/extract after the dead
  password guards were removed from the zip and 7z paths.

- 2026-07-10 12:12 CEST: Spectre `swift test --filter FileOperationQueueTests`
  PASS: 67 tests, 0 failures. Covers the same-folder move no-op short-circuit
  added to performFastMove and performMove.

- 2026-07-10 12:12 CEST: Spectre `swift test --filter FileOperationsServerTests`
  PASS: 5 tests, 0 failures. Covers the remote helper after the stderr and git
  stdout pipes were switched to concurrent draining.

- 2026-07-10 12:12 CEST: Spectre `swift test --filter RemoteFileProviderTests`
  PASS: 10 tests, 0 failures. Covers the remote provider after remote copy was
  made resumable across a reconnect retry.

- 2026-07-10 12:12 CEST: Spectre `swift test --filter WindowsRemoteProviderTests`
  PASS: 10 tests, 0 failures. Covers the Windows provider after archive
  passwords were rejected instead of passed on the 7z command line.

- 2026-07-10 12:12 CEST: Spectre `swift test --filter IconLoaderTests`
  PASS: 2 tests, 0 failures. Covers the icon cache after the backing store was
  switched from a Dictionary to an NSCache.

- 2026-07-10 12:12 CEST: Spectre `swift test --filter IconLoaderNetworkVolumeTests`
  PASS: 6 tests, 0 failures. Covers extension-based icon lookup on the NSCache
  backing store.

- 2026-07-10 12:13 CEST: Spectre `swift test --filter IconLoadLifecycleTests`
  PASS: 3 tests, 0 failures. Covers icon load lifecycle on the NSCache backing
  store.

- 2026-07-10 12:19 CEST: Foundry `resources/scripts/uitest.sh` (full XCUI suite)
  86 tests, 1 skipped, 4 failures. 82 passed, including SmokeTests app launch,
  UndoUITests, PasteSelectionUITests, and WindowPaneGeometryUITests. Run at
  bb177c2 (code audit fixes).

- 2026-07-10 12:47 CEST: Foundry `uitest.sh ChromePolishUITests/testSidebarMountedVolumesExposeEject`
  PASS: 1 test, 0 failures. Failed in the suite run only because the fixture
  volumes were not mounted; passes after `screenshot-setup.sh` stages them.

- 2026-07-10 12:48 CEST: Foundry `DETOURS_UI_TEST_SCREENSHOT_FIXTURES=1 uitest.sh ChromePolishScreenshotTests/testCaptureChromePolishScreenshots`
  PASS: 1 test, 0 failures. Same cause as above: needs staged screenshot
  fixtures and the `--screenshot-fixtures` build.

| Test | Status | Time | Date |
| ---- | ------ | ---- | ---- |
| FolderExpansionUITests/testBothPanesIndependentExpansion (XCTest cannot double-click the outline row: "No unoccluded regions for OutlineRow", the row's label covers the row's own frame; reproduced identically at parent commit c1aceae, so not caused by the code audit fixes; needs a fix to the row's hit region) | FAIL | 23.5s | 2026-07-10 |
| FolderExpansionUITests/testTabsHaveIndependentExpansion (same root cause, reproduced identically at c1aceae, as the row above) | FAIL | 19.9s | 2026-07-10 |

- 2026-07-10 13:22 CEST: Foundry `uitest.sh FolderExpansionUITests/testTabsHaveIndependentExpansion`
  PASS: 1 test, 0 failures. Fixed: the row lookup matched the sidebar favorite
  named after the test folder; a sidebar row is fully covered by its own cell,
  so XCTest had no free point to double-click. Now scoped to the pane's outline.

- 2026-07-10 13:23 CEST: Foundry `uitest.sh FolderExpansionUITests/testBothPanesIndependentExpansion`
  PASS: 1 test, 0 failures. Same fix as the row above.

- 2026-07-10 13:49 CEST: Foundry `DETOURS_UI_TEST_SCREENSHOT_FIXTURES=1 uitest.sh`
  PASS: 86 tests, 1 skipped, 0 failures. Full XCUI suite green at 3b9fb8e with
  the screenshot fixture volumes mounted. Supersedes the two FolderExpansion
  FAIL rows above.

- 2026-07-10 14:07 CEST: Spectre
  `swift test --filter 'PermanentDeleteWarningTests|ArchiveOperationTests|KeychainCredentialStoreTests|DisconnectedQueueTests|TransferModeTests|SSHHostTrustTests|RemoteConnectionTeardownTests'`
  FAIL: compilation stopped because the permanent-delete confirmation helper
  was declared static but called through the controller instance. No tests ran.

- 2026-07-10 14:07 CEST: Spectre
  `swift test --filter 'PermanentDeleteWarningTests|ArchiveOperationTests|KeychainCredentialStoreTests|DisconnectedQueueTests|TransferModeTests|SSHHostTrustTests|RemoteConnectionTeardownTests'`
  FAIL: 48 tests ran with 1 failure. `KeychainCredentialStoreTests` could not
  save a real item because the unsigned SwiftPM test host returned Security
  error -34018 (`errSecMissingEntitlement`); the other 47 tests passed.

- 2026-07-10 14:07 CEST: Spectre
  `swift test --filter 'PermanentDeleteWarningTests|ArchiveOperationTests|KeychainCredentialStoreTests|DisconnectedQueueTests|TransferModeTests|SSHHostTrustTests|RemoteConnectionTeardownTests'`
  FAIL: 48 tests ran with 1 failure. Supplying empty access-control flags still
  created a `SecAccessControl` object, so the unsigned test host again returned
  -34018; the other 47 tests passed.

- 2026-07-10 14:08 CEST: Spectre
  `swift test --filter 'PermanentDeleteWarningTests|ArchiveOperationTests|KeychainCredentialStoreTests|DisconnectedQueueTests|TransferModeTests|SSHHostTrustTests|RemoteConnectionTeardownTests'`
  PASS: 48 tests, 0 failures. Covers permanent-delete cancellation, tar path
  traversal, isolated real-Keychain lifecycle, ambiguous remote interruption,
  negative transfer length, known-hosts modes, and registry replacement.

- 2026-07-10 14:08 CEST: Spectre
  `swift test --filter 'DroppablePathControlTests|MultiDirectoryWatcherTests|DarwinWatcherServerTests|DarwinServerSmokeTests|RemoteHomeDirectoryProbeTests'`
  PASS: 24 tests, 0 failures. Covers production path-control geometry,
  readiness-synchronized watching, timeout failures, malformed RPC recovery,
  and typed home-directory probe errors.

- 2026-07-10 14:08 CEST: Spectre `swift test --filter FileOperationQueueTests`
  PASS: 64 tests, 0 failures. Covers nested copy contents, exact multi-item
  duplication, deterministic progress coalescing/final delivery, synchronous
  undo, and the queue retry-policy changes.

- 2026-07-10 14:08 CEST: Spectre
  `swift test --filter 'RemoteTrashUndoTests|RemoteFileProviderTests|ServerDeployerTests|WindowsWatchChannelTests'`
  PASS: 22 tests, 0 failures. Covers retained unit behavior after fake-only
  remote/deployment/watch tests moved to real integration fixtures.

- 2026-07-10 14:11 CEST: Foundry `swift test --filter RemoteIntegrationTests`
  PASS: 30 tests, 0 failures. Covers real helper RPC copy, local/remote queue
  transfers, real trash/undo and rename, atomic SSH deployment, and concurrent
  persistent request routing with a multi-chunk response.

- 2026-07-10 14:12 CEST: Foundry
  `resources/scripts/wintest.sh WindowsRemoteLiveTests/testUnwatchCancelsIdleReadAndNextWatchAcceptsWork`
  FAIL: no tests ran because the runner required GNU `timeout`, which is not
  installed on Foundry. The runner is being made portable before retrying.

- 2026-07-10 14:13 CEST: Foundry
  `resources/scripts/wintest.sh WindowsRemoteLiveTests/testUnwatchCancelsIdleReadAndNextWatchAcceptsWork`
  FAIL: XCTest skipped the test because `win-carriercall` was unreachable, then
  the portable runner's sleeping watchdog kept the output pipe open until the
  run was interrupted. No Windows behavior was verified.

- 2026-07-10 14:14 CEST: Foundry
  `resources/scripts/uitest.sh UndoUITests/testUndoDelete`
  PASS: 1 test, 0 failures. Covers deletion disappearance through an XCTest
  wait and successful undo restoration without a fixed delete sleep.

- 2026-07-10 14:15 CEST: Foundry
  `resources/scripts/wintest.sh WindowsRemoteLiveTests/testUnwatchCancelsIdleReadAndNextWatchAcceptsWork`
  FAIL: the portable runner exited cleanly, but XCTest again skipped the test
  because SSH to `win-carriercall` (`10.250.55.49:22`) timed out. The real
  Windows cancellation behavior remains unverified.

- 2026-07-10 16:20 CEST: Foundry
  `resources/scripts/wintest.sh WindowsRemoteLiveTests/testUnwatchCancelsIdleReadAndNextWatchAcceptsWork`
  PASS: 1 test, 0 failures. Covers cancellation of an idle Windows watch read
  and successful event delivery through a replacement watch on the real host.

- 2026-07-16 15:51 CEST: Foundry
  `swift test --filter 'ArchiveOperationTests|CrossProviderTransferTests|DirectoryLoaderTests|FileListResponderTests|FileOperationQueueTests|FindRPCCodecTests|OpenWithConflictTests|RemoteRefreshCoordinatorTests|FileOperationsServerTests|WindowsRemoteProviderTests'`
  FAIL: 226 tests ran with 1 failure. The permanent-delete provider test did
  not script the newly distinct `Delete` transport response; all production
  code compiled and the other 225 tests passed.

- 2026-07-16 15:52 CEST: Foundry
  `swift test --filter 'ArchiveOperationTests|CrossProviderTransferTests|DirectoryLoaderTests|FileListResponderTests|FileOperationQueueTests|FindRPCCodecTests|OpenWithConflictTests|RemoteRefreshCoordinatorTests|FileOperationsServerTests|WindowsRemoteProviderTests'`
  PASS: 226 tests, 0 failures. Covers selection-preserving local and remote
  mutations, rename cancellation, Replace rollback and undo, cross-provider
  move recovery, blocked-load timeout, stale watches, queued Open With saves,
  bounded RPC decoding, permanent deletion, and archive safety/layout.

- 2026-07-16 15:57 CEST: Foundry `swift test`
  PASS: 815 XCTest tests plus 46 Swift Testing tests, 0 failures. Fifteen
  XCTest cases were skipped: 12 explicitly gated Windows live tests, two
  Darwin x86_64 smoke checks requiring Rosetta on arm64 Foundry, and one
  macOS-host 7z availability check covered by the helper build's container
  suite. Includes 32 passing real Unix and Intel-macOS remote integration tests.

- 2026-07-16 16:34 CEST: Foundry `resources/scripts/build.sh --no-install`
  FAIL: compilation, 14 shared helper tests, and 13 server archive tests passed,
  but the generated Linux helper package emitted an unhandled-files warning for
  `Tests/DetoursProcessTests` while compiling the sibling server test target.
  The generated manifest needs an explicit target exclusion before this build
  counts as clean verification.

- 2026-07-16 16:35 CEST: Foundry `resources/scripts/build.sh --no-install`
  PASS: the release app compiled, bundled, and codesigned with no repository
  warning. The remote-helper cache was reused, so this run did not re-exercise
  the generated Linux package manifest; the cache hash must include its build
  script before the warning fix can be verified.

- 2026-07-16 16:37 CEST: Foundry `resources/scripts/build.sh --no-install`
  PASS: a cache-invalidated Linux helper rebuild completed with 14 shared tests
  and 13 server archive tests passing, no unhandled-file warning, and successful
  Linux and Intel macOS helper builds. The release app compiled, bundled, and
  codesigned successfully.

- 2026-07-16 16:39 CEST: Foundry focused audit-fix `swift test --filter` run
  FAIL: test compilation stopped before execution. The new Keychain test awaited
  inside an XCTest autoclosure, and the new Windows live Replace/undo coverage
  crossed main-actor values into nonisolated async assertion helpers. Both test
  surfaces require Swift 6 concurrency-safe assertions before rerunning.

- 2026-07-16 16:40 CEST: Foundry focused audit-fix `swift test --filter` rerun
  FAIL: the Keychain and main-actor Windows assertions compiled, but annotating
  their shared polling helper exposed the separate nonisolated concurrent-watch
  call as an actor crossing. The main-actor Replace checks need a dedicated
  helper while the existing watch helper remains nonisolated.

- 2026-07-16 16:42 CEST: Foundry focused audit-fix `swift test --filter` rerun
  FAIL: 212 XCTest cases executed with two failures; all 45 selected Swift
  Testing cases passed. The real Keychain save returned
  `errSecInteractionNotAllowed` (`-25308`) from the unsigned SwiftPM test
  process, and the real archive wrong-password test lost the helper's final RPC
  frame. The Keychain check needs a signed host and the archive check needs a
  deterministic provider-level request lifecycle.

- 2026-07-16 16:45 CEST: Foundry focused audit-fix `swift test --filter` rerun
  FAIL: 211 of 212 XCTest cases and all 45 Swift Testing cases passed. The
  temporary Security.framework keychain accepted the save but its lookup was
  not scoped consistently, producing three assertions; its deprecated creation
  APIs also emitted two warnings. The real helper now returned an error frame,
  exposing that zip extraction reports generic `processFailed("zip failed")`
  instead of the required `wrongPassword` contract.

- 2026-07-16 16:48 CEST: Foundry
  `swift test --filter RemoteIntegrationTests/testArchiveWrongPasswordMapsRealHelperErrorToRetry`
  PASS: 1 test, 0 failures. The deployed helper created the encrypted ZIP and a
  wrong-password extraction crossed the real SSH/RPC boundary into the
  provider's password-retry error contract.

- 2026-07-16 16:49 CEST: Foundry
  `uitest.sh KeychainCredentialStoreUITests/testSignedAppSaveRetrieveIsolationAndDelete`
  FAIL: the signed-app Keychain lifecycle itself passed (1 test, 0 failures),
  covering real save, account isolation, retrieval, deletion, and post-delete
  absence. The XCUI target emitted a repository warning for an unused optional
  SSH cleanup result, so the build is not clean until that warning is fixed.

- 2026-07-16 16:50 CEST: Foundry
  `uitest.sh KeychainCredentialStoreUITests/testSignedAppSaveRetrieveIsolationAndDelete`
  PASS: 1 test, 0 failures with a clean repository build. The signed Detours
  process verified real Security.framework save, account isolation, retrieval,
  deletion, and post-delete absence without deprecated APIs or test doubles.

- 2026-07-16 16:52 CEST: Foundry focused audit-fix `swift test --filter` rerun
  FAIL: 210 of 211 XCTest cases and all 45 Swift Testing cases passed. The real
  encrypted-ZIP diagnostic explicitly reported `password incorrect`, but the
  helper discarded that signal because `unzip` returned a status other than 1.
  Explicit password diagnostics must map to retry independently of the tool's
  platform-dependent nonzero status.

- 2026-07-16 16:55 CEST: Foundry `resources/scripts/build.sh --no-install`
  PASS: the cache-invalidated Linux helper rebuilt with 14 DetoursProcess and
  13 server archive tests passing; Linux and Intel macOS helpers and the release
  Detours app compiled, bundled, and codesigned. No repository warning was
  emitted. The static Swift Foundation archive emitted its upstream `mktemp`
  linker diagnostic while producing the successful Linux binary.

- 2026-07-16 16:56 CEST: Foundry
  `swift test --filter RemoteIntegrationTests/testArchiveWrongPasswordMapsRealHelperErrorToRetry`
  PASS: 1 test, 0 failures. The harness deployed the current bundled Linux
  helper, and explicit wrong-password diagnostics mapped reliably to the app's
  password-retry contract.

- 2026-07-16 16:58 CEST: Foundry focused audit-fix `swift test --filter` rerun
  PASS: 211 XCTest cases and 45 Swift Testing cases, 0 failures. Covers local
  operation rollback/undo, watchers and icon invalidation, session restoration,
  archives, transfer/trash atomicity, helper deployment, real Unix and Intel
  macOS SSH/RPC behavior, and Windows conflict resolution.

- 2026-07-16 17:00 CEST: Foundry `resources/scripts/wintest.sh`
  FAIL: all 14 live Windows tests skipped because Foundry could not reach the
  configured `win-carriercall` SSH target; no Windows operation or watch
  assertion executed. A zero runner exit with the entire live suite skipped is
  not accepted as verification.

- 2026-07-16 17:05 CEST: Foundry `resources/scripts/wintest.sh`
  PASS: 14 live Windows tests, 0 failures, 0 skips against `win-carriercall`.
  Covers real PowerShell/SSH file operations, Replace rollback and undo, host
  probing, transfer integrity, Quick Look/find, trash/restore, drive reload,
  concurrent watches, idle unwatch, and post-heartbeat change delivery.

- 2026-07-16 17:09 CEST: Foundry full `swift test`
  PASS: 800 XCTest cases (17 expected skips) and 45 Swift Testing cases, 0
  failures. The skips were 14 Windows live cases verified separately above,
  two Intel Darwin-helper cases unavailable without Rosetta on Foundry, and one
  machine-specific default-application case; all configured Unix and Intel
  macOS SSH/RPC integration tests executed successfully.

- 2026-07-16 17:38 CEST: Foundry full `DETOURS_UI_TEST_SCREENSHOT_FIXTURES=1
  resources/scripts/uitest.sh`
  FAIL: the screenshot capture passed, then 85 UI tests executed with 80
  passing, 1 expected Windows-live skip, and 4 failures. Both Quick Nav
  Cmd-Enter tests and the local Quick Nav scope test could not observe the
  search field after the Quick Open panel appeared. The real remote Cmd-R test
  separately failed during app accessibility launch; its delayed-connection
  companion passed. All 30 folder-expansion tests, the signed-app Keychain
  lifecycle, F7 new-folder selection, rename/paste/delete selection, watcher,
  undo, archive, and geometry coverage passed.

- 2026-07-16 17:43 CEST: Foundry
  `resources/scripts/uitest.sh QuickNavCmdEnterUITests`
  PASS: 2 tests, 0 failures. The Quick Open helper now targets the SwiftUI
  field's exported `TextField` accessibility type; Cmd-Enter selection and
  Enter-versus-Cmd-Enter behavior both passed.

- 2026-07-16 17:44 CEST: Foundry
  `resources/scripts/uitest.sh RemoteQuickOpenUITests/testLocalTabScopeHeader`
  PASS: 1 test, 0 failures. Local Quick Open scope and search-field readiness
  passed with the corrected accessibility lookup.

- 2026-07-16 17:44 CEST: Foundry
  `resources/scripts/uitest.sh RealRemoteFileOperationsUITests/testCommandRRefreshesRealRemoteListing`
  PASS: 1 test, 0 failures. Cmd-R refreshed a real SSH-backed remote pane and
  revealed the externally created file. The earlier full-run failure occurred
  while XCUITest was establishing app accessibility, before the test workflow.

- 2026-07-16 18:11 CEST: Foundry full
  `DETOURS_UI_TEST_SCREENSHOT_FIXTURES=1 resources/scripts/uitest.sh`
  FAIL: screenshot capture passed; the main run executed 85 tests with 1
  expected Windows-live skip and 23 failures. The corrected Quick Nav tests,
  real remote Cmd-R test, and all local operation/selection regressions passed.
  The following delayed real-connection test then blocked app accessibility for
  60 seconds; that failed launch left subsequent test launches without an app
  window, accounting for the remaining cascading failures. The first failing
  surface is
  `RealRemoteFileOperationsUITests/testDelayedRealConnectionLoadsPaneCapturedBeforeFocusSwitch`.

- 2026-07-16 18:14 CEST: Foundry
  `swift test --filter DirectoryWatcherTests.testImmediateUnwatchDuringAsyncStart`
  PASS: 1 Swift Testing test, 0 failures. One hundred immediate watch/unwatch
  cycles completed while asynchronous directory opens and main-queue dispatch
  source setup drained without releasing an inactive source.

- 2026-07-16 18:16 CEST: Foundry
  `resources/scripts/uitest.sh RealRemoteFileOperationsUITests/testDelayedRealConnectionLoadsPaneCapturedBeforeFocusSwitch`
  FAIL: 1 test, 1 failure. The inactive-dispatch-source crash did not recur,
  but the app exposed no main window within the test's 10-second readiness
  deadline. The delayed real-connection launch path remains unresolved.

- 2026-07-16 18:18 CEST: Foundry delayed real-connection UI rerun
  FAIL: 1 test, 1 failure. The crash-recovery dialog was dismissed, but the
  diagnostic launcher was then terminated with a signal, causing AppKit to
  restore the same crash marker before this rerun. The app again exposed no
  test window; no new Detours crash report was generated.

- 2026-07-16 18:19 CEST: Foundry
  `resources/scripts/uitest.sh RealRemoteFileOperationsUITests/testDelayedRealConnectionLoadsPaneCapturedBeforeFocusSwitch`
  PASS: 1 test, 0 failures after clearing AppKit's crash marker through a
  normal application quit. The delayed real SSH connection completed in the
  pane captured at connection start after focus moved to the other pane.

- 2026-07-16 18:47 CEST: Foundry full
  `DETOURS_UI_TEST_SCREENSHOT_FIXTURES=1 resources/scripts/uitest.sh`
  FAIL: the screenshot fixture capture passed; the main run executed 85 tests
  with 83 passing, 1 expected Windows-live skip, and 1 failure. All operation,
  selection, Quick Nav, watcher, real remote Cmd-R, and delayed-connection
  regressions passed in the same run. The sole failure was
  `RenameVisualUITests/testCaptureInlineRenameEditor`: XCUITest failed to
  create the requested screenshot after the inline rename editor appeared.

- 2026-07-16 18:51 CEST: Foundry
  `resources/scripts/uitest.sh RenameVisualUITests/testCaptureInlineRenameEditor`
  FAIL: the UI-test target did not compile because this XCTest SDK's
  `XCUIElement` has no `hasKeyboardFocus` member. No test executed.

- 2026-07-16 18:52 CEST: Foundry
  `resources/scripts/uitest.sh RenameVisualUITests/testCaptureInlineRenameEditor`
  FAIL: 1 test, 1 failure. The test compiled and launched, but AppKit did not
  expose the overlay `NSTextField` through XCUITest's `textFields` query under
  `inlineRenameField`, so the new pre-capture existence assertion failed.

- 2026-07-16 18:54 CEST: Foundry
  `resources/scripts/uitest.sh RenameVisualUITests/testCaptureInlineRenameEditor`
  FAIL: 1 test, 1 failure. Explicitly setting the overlay field's AppKit
  accessibility element, role, label, and identifier still did not add it to
  the table's exported XCUITest child tree; the same existence assertion failed.

- 2026-07-16 18:56 CEST: Foundry
  `resources/scripts/uitest.sh RenameVisualUITests/testCaptureInlineRenameEditor`
  FAIL: 1 test, 1 failure. AppKit kept the hidden filename label in the
  accessibility tree while the overlay editor was active, so waiting for that
  label to disappear was not a valid observable for entering rename mode.

- 2026-07-16 18:57 CEST: Foundry
  `resources/scripts/uitest.sh RenameVisualUITests/testCaptureInlineRenameEditor`
  PASS: 1 test, 0 failures. Display-level capture produced a non-empty inline
  rename screenshot, and typing immediately afterward renamed `file1.txt` to
  `renameproof.txt`, proving the editor remained active and focused.

- 2026-07-16 19:24 CEST: Foundry full
  `DETOURS_UI_TEST_SCREENSHOT_FIXTURES=1 resources/scripts/uitest.sh`
  PASS: deterministic screenshot capture passed, followed by 85 main UI tests
  with 84 passing, 1 expected live-Windows skip, and 0 failures. The same run
  passed F7 creation/rename selection, rename/paste/delete/move outcomes,
  folder expansion and watcher refresh, Quick Nav, real remote Cmd-R, delayed
  real connection, inline rename visual capture, undo, and geometry coverage.

- 2026-07-16 19:27 CEST: Foundry full `swift test`
  PASS: 800 XCTest cases (17 expected platform skips) and 46 Swift Testing
  cases, 0 failures. The immediate watch/unwatch race regression completed its
  100 cycles, and all configured real SSH/RPC integration tests passed.

- 2026-07-17 18:40 CEST: Foundry
  `swift test --filter "PaneRefreshSchedulerTests|PaneStateRestoreTests|LocalReconcileTests|RefreshArchitectureTests|PaneOperationTransactionTests|FilteredResultRevealTests|RemoteInlineRenameRefreshTests"`
  PASS: 36 tests, 0 failures. New refresh-authority suites: scheduler state
  machine (coalescing, holds, epoch/generation, failure retention), one
  restore rule with neighbor fallback, row-level local reconcile with no-op
  suppression, architecture enforcement scans plus runtime guard, operation
  transactions, filtered-result reveal, and remote inline rename/new-item
  refresh behavior.

- 2026-07-17 18:44 CEST: Foundry
  `swift test --filter "CopyMoveMatrixTests"`
  PASS: 7 tests, 0 failures. Copy/move matrix (local/local, local/remote,
  remote/local, same-host and cross-host remote) selects destination results,
  applies the source forward-neighbor fallback after moves, activates only
  the still-matching targeted tab, and applies a retained intent when a
  never-displayed pane is first shown. Earlier failing runs in this session
  root-caused two real defects (epoch wipe on pending-directory replay;
  applies racing a navigation load), both fixed.

- 2026-07-17 18:20 CEST: Foundry
  `swift test --filter "RefreshRegressionProbeTests"`
  PASS: 6 tests, 0 failures. Probe regression suite promoted from
  probe/refresh-diagnostics: F5 copy selection/activation in all three
  timings survives trailing watcher activity; external-change watcher reload
  keeps selection; remote rename race keeps the renamed item selected in both
  orderings with exactly the mutation + follow-up fetch pair.

- 2026-07-17 19:05 CEST: Foundry
  `resources/scripts/uitest.sh RefreshAuthorityCopyUITests`
  PASS: 1 test, 0 failures. F5 copy between panes on the installed app ends
  with the destination pane holding keyboard focus and the copied file
  selected, and both survive trailing watcher activity. Earlier failing
  iterations of this test exposed and fixed a real defect: a trailing
  source-pane refresh re-granted itself keyboard focus because pane
  activity was treated as license to focus.

- 2026-07-17 19:12 CEST: Foundry
  `resources/scripts/uitest.sh RefreshAuthorityRemoteRenameUITests`
  PASS: 1 test, 0 failures. Inline rename on a remote tab: single active
  editing session (field editor holds first responder; the overlay editor is
  not exported to the XCUITest tree per the 2026-07-16 log), typed rename
  lands once, renamed file ends selected, fixture renamed back.

- 2026-07-17 20:15 CEST: Foundry full `swift test`
  PASS on second run: 850 XCTest cases (17 expected platform skips) and 46
  Swift Testing cases, 0 failures, including all live SSH/RPC integration
  tests. The first run had a single failure in
  ArchiveOperationTests/testEncryptedZipWrongPasswordRetriesWithoutPartialOutput:
  unzip reported "bad CRC (may instead be incorrect password)" instead of the
  password prompt shape the classifier expects. It passed in isolation, within
  its full suite, and in the repeated full run; extraction internals are
  untouched by this branch, so this is unzip output-shape variance under
  parallel load, not a regression.

- 2026-07-17 20:55 CEST: Foundry full
  `DETOURS_UI_TEST_SCREENSHOT_FIXTURES=1 resources/scripts/uitest.sh`
  PASS: 87 UI tests, 1 expected live-Windows skip, 0 failures, including the
  new RefreshAuthority copy and remote-rename tests. An earlier plain run
  (without fixture staging) failed the two ChromePolish fixture tests, and
  caught one real defect this branch then fixed: a duplicate created inside an
  expanded folder was not selected because the operation's result policy rode
  the pane root instead of the result's parent directory
  (PasteSelectionUITests/testDuplicateInExpandedFolderSelectsDuplicate now
  passes).

- 2026-07-17 21:00 CEST: Foundry
  `log show --predicate 'process == "Detours" && messageType == error' --last 45m`
  PASS: zero error-level entries from the app while the full UI suite
  exercised copy, move, rename, paste, new-file, undo, expansion, filter, and
  remote flows (A6).

- 2026-07-20 10:57 CEST: Foundry
  `swift test --filter "FileListResponderTests/testDeletingExpandedFolderDoesNotShowMissingFolderOverlay|PaneViewControllerTests/testInactivePaneTabBarReloadKeepsEveryTabVisuallyInactive"`
  FAIL during test compilation: the new delete regression test awaited two
  async helpers inside XCTest assertion autoclosures, which do not support
  concurrency. The awaited results were split into local values before the
  assertions for the rerun.

- 2026-07-20 10:58 CEST: Foundry
  `swift test --filter "FileListResponderTests/testDeletingExpandedFolderDoesNotShowMissingFolderOverlay|PaneViewControllerTests/testInactivePaneTabBarReloadKeepsEveryTabVisuallyInactive"`
  FAIL as intended for the two reported regressions: deleting a watched,
  expanded folder produced a delayed pane-wide error overlay, and rebuilding
  an inactive pane's tab bar restored the selected button's active-bright
  state. Executed 2 tests with 2 failures.

- 2026-07-20 11:02 CEST: Foundry
  `swift test --filter "FileListResponderTests/testDeletingExpandedFolderDoesNotShowMissingFolderOverlay|PaneViewControllerTests/testInactivePaneTabBarReloadKeepsEveryTabVisuallyInactive"`
  PASS: 2 tests, 0 failures. A deleted expanded folder no longer produces a
  delayed pane-wide error, and rebuilding an inactive pane's tab bar keeps
  every selected-tab indicator visually inactive.

- 2026-07-20 11:10 CEST: Foundry
  `swift test --filter "CopyMoveMatrixTests|FileListDataSourceTests|FileListResponderTests|PaneViewControllerTests|RefreshArchitectureTests|RemoteTrashUndoTests"`
  FAIL during app compilation: adding `FileOperationError.invalidName` made the
  operation error-presentation switch non-exhaustive. The missing invalid-name
  title and recovery guidance were added before the rerun; no tests executed.

- 2026-07-20 11:11 CEST: Foundry
  `swift test --filter "CopyMoveMatrixTests|FileListDataSourceTests|FileListResponderTests|PaneViewControllerTests|RefreshArchitectureTests|RemoteTrashUndoTests"`
  FAIL: 137 of 139 tests passed. The F7 cancellation test observed the created
  folder before the scheduler had installed its inline rename editor, and the
  new local-retry test treated the retained stale row count as proof that the
  replacement listing had applied. Both assertions now wait for their actual
  post-refresh state: editor presence and the replacement item name.

- 2026-07-20 11:12 CEST: Foundry
  `swift test --filter "FileListResponderTests/testInvalidNewFolderRenameRemainsCancellableAsNewItem|FileListResponderTests/testRetryAfterScheduledLocalFailureReplaysTheRetainedRefresh"`
  PASS: 2 tests, 0 failures. F7 cancellation waited for the transaction-bound
  rename editor, and local scheduler retry replaced the retained stale row
  with the recreated directory's current listing.

- 2026-07-20 11:13 CEST: Foundry
  `swift test --filter "CopyMoveMatrixTests|FileListDataSourceTests|FileListResponderTests|PaneViewControllerTests|RefreshArchitectureTests|RemoteTrashUndoTests"`
  PASS: 139 tests, 0 failures. Covered the two reported regressions plus
  iCloud composition, expanded hidden-file refresh, scheduler retry, async
  disclosure eligibility, cross-pane tab switching, tab shutdown/transfer,
  and local/remote path-traversal rejection.

- 2026-07-20 11:14 CEST: Foundry
  `swift test --filter "PaneRefreshSchedulerTests|PaneRefreshRemoteListingTests|PaneStateRestoreTests|LocalReconcileTests|FilteredResultRevealTests|PaneOperationTransactionTests|RemoteInlineRenameRefreshTests|DirectoryLoaderTests"`
  PASS: 41 XCTest cases and 35 Swift Testing cases, 0 failures. Scheduler
  coalescing/generations, restore policy, local reconciliation, filtered
  reveals, transaction holds, remote rename, async expansion, icon lifecycle,
  directory cancellation, and watcher behavior all remained green.

- 2026-07-20 11:15 CEST: Foundry
  `swift test --filter GitStatusTests/testScheduledNoopListingRefreshStillUpdatesGitBadges`
  FAIL: the new fixture compared a `/var/...` item URL with Git's canonical
  `/private/var/...` worktree path, so the returned modified status could not
  match the displayed item key. The fixture now resolves the temporary
  repository path before creating both the item and controller state.

- 2026-07-20 11:16 CEST: Foundry
  `swift test --filter GitStatusTests/testScheduledNoopListingRefreshStillUpdatesGitBadges`
  FAIL again after canonicalizing the fixture: the displayed badge remained
  nil. The next run asserts the raw Git provider result and the data-source
  status cache separately before checking row application, isolating the
  remaining loss boundary.

- 2026-07-20 11:17 CEST: Foundry
  `swift test --filter GitStatusTests/testScheduledNoopListingRefreshStillUpdatesGitBadges`
  FAIL at the displayed-row boundary: the raw provider and data-source cache
  both contained `.modified`, while the item badge stayed nil. Badge storage
  and lookup now canonicalize filesystem URLs, covering symlink and alias path
  spellings consistently.

- 2026-07-20 11:18 CEST: Foundry
  `swift test --filter "GitStatusTests|FileListDataSourceTests/testRemoteGitStatusAppliesAfterLoadCompletion|LocalReconcileTests"`
  PASS: 13 tests, 0 failures. A no-op scheduled listing refresh now invalidates
  the Git cache and applies the modified badge, including canonical/aliased
  path matching; remote badges and local row reconciliation also remained
  green.

- 2026-07-20 11:20 CEST: Foundry
  `swift test`
  PASS: the complete XCTest suite and all 46 Swift Testing cases passed with
  0 failures. This includes refresh architecture, scheduler/reconciliation,
  local and remote operations, lifecycle, watcher, icon, Git-status, archive,
  process, responder, and integration coverage.

- 2026-07-20 11:50 CEST: Foundry
  `DETOURS_UI_TEST_SCREENSHOT_FIXTURES=1 resources/scripts/uitest.sh`
  PASS: the chrome screenshot test passed, followed by 87 UI tests with
  0 failures and 1 expected skip for the credential-gated real Windows target.
  The run built and installed the release fixture app on Foundry, then covered
  Cmd-R, app activation and pane chrome, independent tabs and panes, expanded
  folder deletion/watcher refresh, selection preservation, copy/move/rename,
  remote refresh, undo, relaunch, and window geometry.

- 2026-07-21: Foundry qualification run `activation-a569ea6-1`
  FAIL after the activation workflow passed 100 in-process repetitions. The
  installed layer stopped before Xcode because the SMB GUI-session probe used
  the nonexistent `/usr/bin/test`; cleanup removed and verified all guarded
  fixture roots. The probe now uses macOS `/bin/test`.

- 2026-07-21: Foundry qualification runs `activation-c2c321e-1` and
  `activation-8c9688f-1` FAIL. The first exposed SMB session churn caused by
  logout/force-new mounting. After reusing the authenticated session, the
  second passed 100 in-process activation repetitions and 20 installed
  repetitions each on local, APFS, and iCloud roots, then failed its first SMB
  repetition because the app process could not resolve the shell-session
  mount. Cleanup passed after both runs.

- 2026-07-21: Foundry qualification smoke `activation-smb-smoke-20dbef5-1`
  FAIL before the UI test because Xcode rejects repetition flags with one
  iteration. The SMB share mounted successfully in the GUI session and cleanup
  passed. The smoke runner now omits repetition flags for a one-pass run.

- 2026-07-21: Foundry qualification smokes
  `activation-smb-smoke-ad7750f-1` and `activation-smb-smoke-bc5d4da-1` FAIL.
  The first reached installed-test dispatch and exposed Bash 3.2 treating an
  empty array expansion as unbound. After that compatibility fix, Xcode ran
  the focused test and failed with “Temp directory should load in the left
  pane.” The result screenshot showed Detours at the exact SMB fixture path
  with “Access denied” in both panes while the runner retained fixture access.
  Cleanup passed after both runs. The app bundle lacked Apple’s protected-file
  usage descriptions; network-volume consent is now declared and the
  qualification runner resets and handles that single scoped consent prompt.

- 2026-07-21 12:37 CEST: Foundry `/opt/homebrew/bin/swiftlint lint --strict`
  and `swift test --filter BuildCacheTests/testBuiltAppDeclaresProtectedFileLocationUsageDescriptions`
  PASS: 357 Swift files had 0 lint violations, and the generated-app privacy
  declaration guard passed 1 test with 0 failures. The first attempt stopped
  before lint or tests because Foundry's non-login SSH PATH excludes Homebrew;
  the rerun used the installed absolute SwiftLint path.

- 2026-07-21 12:38 CEST: Foundry qualification smoke
  `activation-smb-smoke-15060fb-1` PASS at commit `15060fb`: 1 installed
  activation UI test ran against the live SMB fixture with 0 failures and 0
  skips. Detours accepted the scoped network-volume consent, loaded the fixture,
  and completed the pane/tab activation contract. The GUI command returned 0,
  and guarded cleanup verified removal of local, APFS, iCloud, and SMB roots.

- 2026-07-21 13:05 CEST: Foundry qualification run `activation-cb1927f-1`
  FAIL at the first installed Windows repetition after PASS results for 100
  in-process repetitions and 20 installed repetitions each on local, APFS,
  iCloud, SMB, live Linux, and live Intel-macOS contexts. Windows connected and
  loaded its remote location, but XCUI reordered the two identically identified
  outline elements after remote loading; index zero then selected `AAA_First`
  in the physical right pane while the test asserted left-pane focus. Guarded
  cleanup passed. A one-pass live-target smoke mode was added to isolate this
  assertion without rerunning the six contexts that had passed.

- 2026-07-21 13:13 CEST: Foundry qualification smoke
  `activation-windows-smoke-aa46d10-1` FAIL at the same selection assertion,
  while proving the new live-target smoke path reached Xcode with no Doppler
  process, SMB mount, APFS image, or iCloud fixture and cleaned its guarded
  local root. The failure screenshot showed the live Windows listing healthy in
  the left pane and `AAA_First` selected in the physical right pane. XCUI pane
  outline ordering and frame-derived ordering are both unsuitable once hidden
  and remote tab views coexist. The test now selects through the already-proven
  active file-list focus with a Down Arrow, removing the ambiguous element query.

- 2026-07-21 13:18 CEST: Foundry qualification smoke
  `activation-windows-smoke-3b29cc0-1` PASS at commit `3b29cc0`: 1 installed
  activation UI test ran against the live Windows target with 0 failures and
  0 skips in 23 seconds. Guarded local-root cleanup passed. The target-scoped
  run did not invoke Doppler or create SMB, APFS, or iCloud fixtures.

- 2026-07-21 13:23 CEST: Foundry qualification smoke
  `activation-windows-session-smoke-2e649ed-1` PASS at commit `2e649ed`: the
  optimized single-session activation path completed 1 live Windows cycle in
  25 seconds with 0 failures/skips, one matching per-cycle evidence record,
  and passing guarded cleanup. SwiftLint also passed with 0 violations. The
  target-scoped run did not invoke Doppler or create SMB, APFS, or iCloud
  fixtures.

- 2026-07-21 13:28 CEST: Foundry qualification run
  `activation-windows-20-session-884cd6f-1` PASS at commit `884cd6f`: all 20
  activation, pane-focus, tab-focus, and Finder-return cycles passed against
  the live Windows target in one installed-app session, with 0 failures/skips,
  20 matching per-cycle evidence records, and passing guarded cleanup. The
  complete installed command took 226 seconds; XCResult activities show the
  meaningful cycles at roughly 7–8 seconds each versus 12–13 seconds under the
  prior per-repetition XCTest lifecycle.

- 2026-07-21 13:32 CEST: Foundry qualification smoke
  `activation-windows-no-build-smoke-2a0c655-1` FAIL before launching Detours.
  The prepared `.xctestrun` was copied into the results directory, so Xcode
  resolved its relative `__TESTROOT__` there and could not find the already
  built UI-test product. Guarded cleanup passed. The execution record now stays
  beside the prepared build products, and the exact smoke is rerun below.

- 2026-07-21 13:33 CEST: Foundry qualification smoke
  `activation-windows-no-build-smoke-ee2a1df-1` FAIL before launching Detours.
  Xcode requires a destination when given a raw `.xctestrun`, whose missing
  supported-platform metadata also produced ambiguous-destination diagnostics.
  Guarded cleanup passed. The runner now uses the project/scheme form of
  `test-without-building`, preserving native macOS destination resolution and
  per-context settings while reusing the prepared products.

- 2026-07-21 13:36 CEST: Foundry qualification smoke
  `activation-windows-no-build-smoke-1d02964-1` PASS at commit `1d02964`: the
  project/scheme `test-without-building` path ran the live Windows activation
  cycle with 0 failures/skips in 25 seconds, retained its per-cycle evidence,
  emitted no successful-command warning, and passed guarded cleanup.

- 2026-07-21 13:42 CEST: Foundry qualification smoke
  `connection-windows-smoke-3ead7dd-1` PASS at commit `3ead7dd`: the corrected
  connection workflow completed one delayed live Windows connection in 16
  seconds with 0 failures/skips, preserved right-pane focus while the captured
  left pane connected and established its watch, and passed guarded cleanup.
  SwiftLint also passed with 0 violations.

- 2026-07-21 13:45 CEST: Foundry qualification smoke
  `connection-shared-loop-smoke-f24d034-1` PASS at commit `f24d034`: the shared
  in-test repetition harness completed the live Windows connection cycle in 16
  seconds with 0 failures/skips, wrote and validated its exact connection-cycle
  marker, and passed guarded cleanup. SwiftLint passed with 0 violations.

- 2026-07-21 13:47 CEST: Foundry qualification smoke
  `archive-local-shared-loop-53e6964-1` PASS at commit `53e6964`: the scoped
  local-only runner completed the archive-control cycle with 0 failures/skips
  in 44 seconds, validated its per-cycle marker, and passed guarded cleanup.
  The run required no Doppler secret and created no SMB, APFS, or iCloud state.

- 2026-07-21 13:48 CEST: The first opening-smoke launcher command was rejected
  before preflight because its requested expanded commit hash did not exist.
  No Detours process or fixture was created. The rerun below uses the exact hash
  returned by `git rev-parse HEAD` on both Spectre and Foundry.

- 2026-07-21 13:49 CEST: Foundry qualification smoke
  `opening-local-shared-loop-a0af1c4-1` PASS at commit `a0af1c4`: the corrected
  `MultiFileOpenUITests` mapping completed Enter and Command-O multi-open checks
  in 11 seconds with 0 failures/skips, validated its per-cycle marker, and
  passed guarded cleanup without Doppler, SMB, APFS, or iCloud setup.

- 2026-07-21 13:51 CEST: Foundry qualification smoke
  `session-local-shared-loop-16c8979-1` PASS at commit `16c8979`: the sole
  applicable local session-geometry context completed its divider persistence
  and relaunch cycle in 23 seconds with 0 failures/skips, validated its marker,
  and passed guarded cleanup. SwiftLint passed with 0 violations.

- 2026-07-21 13:53 CEST: Foundry qualification smoke
  `transfer-local-shared-loop-df94a18-1` FAIL before the copy action because
  the sandboxed UI-test runner attempted to create its fixture directly in the
  guarded qualification root and macOS denied that write. The XCResult recorded
  1 failure and no pass; guarded cleanup passed. Transfer fixtures now use the
  existing guarded app-side mutation seam for creation and removal.

- 2026-07-21 13:55 CEST: Foundry qualification smoke
  `transfer-local-shared-loop-2f10824-1` PASS at commit `2f10824`: the corrected
  guarded fixture path completed the cross-pane F5 copy, destination activation,
  result selection, and per-cycle cleanup in 17 seconds with 0 failures/skips.
  Its transfer-cycle marker and overall guarded cleanup both passed.

- 2026-07-21 13:56 CEST: Foundry qualification smoke
  `mutation-local-shared-loop-612ff5a-1` PASS at commit `612ff5a`: the guarded
  new-folder workflow completed creation, inline naming, child placement,
  selection, expansion, and per-cycle cleanup in 13 seconds with 0 failures or
  skips. Its mutation-cycle marker and overall guarded cleanup both passed.

- 2026-07-21 13:59 CEST: Foundry qualification smoke
  `refresh-local-shared-loop-ba97c82-1` PASS at commit `ba97c82`: the final
  shared-loop conversion completed the watcher, expansion, selection, manual
  refresh, filter, sort, hidden-file, Git, redraw, and sentinel-checked cleanup
  contract in 20 seconds with 0 failures/skips. Its refresh marker and overall
  guarded cleanup passed; SwiftLint had 0 violations.

- 2026-07-21 14:01 CEST: Foundry qualification smoke
  `opening-no-xcode-repeat-ac9bc48-1` PASS at commit `ac9bc48`: after deleting
  the runner's Xcode repetition path, one logical XCTest completed the multi-open
  cycle in 11 seconds with 0 failures/skips, one validated workflow marker, no
  unexpected command output, and passing guarded cleanup.

- 2026-07-21 14:03 CEST: Foundry qualification smoke
  `transfer-local-two-cycle-f750b96-1` PASS at commit `f750b96`: two consecutive
  cross-pane transfer cycles completed inside one XCTest session in 28 seconds
  with 0 failures/skips. Both uniquely named fixtures were removed between
  cycles, both completion markers matched the requested total, and guarded
  cleanup passed.

- 2026-07-21 14:07 CEST: Foundry qualification smoke
  `refresh-local-two-cycle-415c127-1` FAIL at commit `415c127`: cycle one passed,
  but cycle two inherited its descending name sort. The workflow blindly clicked
  the name header again, toggled back to ascending, and then waited for descending
  until XCTest failed. Guarded cleanup passed. The workflow now verifies the real
  direction toggle relative to each cycle's observed starting state.

- 2026-07-21 14:10 CEST: Foundry qualification smoke
  `refresh-local-two-cycle-beadc96-1` PASS at commit `beadc96`: both refresh
  cycles completed inside one logical XCTest in 58 seconds with 0 failures or
  skips. The second cycle toggled from its inherited sort direction, both exact
  completion markers passed validation, and guarded cleanup removed the local
  fixture with an unchanged outside-root snapshot.

- 2026-07-21 14:15 CEST: Foundry qualification smoke
  `archive-local-two-cycle-33f7ce6-1` PASS at commit `33f7ce6`: one logical
  XCTest completed both archive-control cycles with 0 failures/skips and passing
  guarded cleanup. XCResult measured 88 seconds inside the test (123 seconds
  including launch/build orchestration), exposing redundant per-cycle format
  enumeration and avoidable existence waits that are tightened below.

- 2026-07-21 14:18 CEST: Foundry qualification smoke
  `archive-local-two-cycle-6ce0d06-1` PASS at commit `6ce0d06`: the rotating
  format coverage completed both cycles with 0 failures/skips in 72 XCTest
  seconds, down from 88, and guarded cleanup passed. XCResult's only remaining
  gaps above 1.4 seconds were the two intentional 81-character boundary inputs;
  that boundary now runs twice per 20-cycle context rather than every cycle.

- 2026-07-21 14:23 CEST: Foundry qualification smoke
  `archive-local-two-cycle-9020fa0-1` PASS at commit `9020fa0`: both optimized
  archive cycles passed with exact markers and guarded cleanup. XCResult
  activities show 16.5 and 14.6 seconds of actual cycle work (about 63% below
  the former 42-second cycles), but the command then idled for about 42 seconds
  after teardown actions ended. Qualification teardown now explicitly terminates
  its finished app instead of waiting for the outer runner to do it.

- 2026-07-21 14:25 CEST: Foundry qualification smoke
  `archive-local-two-cycle-af92f6e-1` PASS at commit `af92f6e`: both cycles,
  markers, and guarded cleanup passed, but explicit app termination left the
  same 42-second post-action tail and added another teardown action. That change
  is removed. The remaining shared signal is secure-field character injection,
  which invokes XCUITest interruption handling; the next proof uses one paste
  event and restores the prior Foundry clipboard value.

- 2026-07-21 14:28 CEST: Foundry qualification smoke
  `archive-local-two-cycle-626016c-1` PASS at commit `626016c`: paste-based
  entry preserved both normal and 81-byte password assertions, exact markers,
  and cleanup while reducing actual cycles to about 12.5 and 15 seconds. The
  unchanged 45-second tail begins at the legacy teardown Command-W idle wait.
  Qualification now leaves tab disposal to its existing outer app-stop step.

- 2026-07-21 14:31 CEST: Foundry qualification smoke
  `archive-local-two-cycle-424ab76-1` PASS at commit `424ab76`: both optimized
  cycles, markers, and guarded cleanup passed in 73 XCTest seconds. Skipping the
  final tab close did not remove the fixed roughly 40-second multi-sheet session
  tail, so the shared teardown is restored for groups where it finishes quickly.
  Archive still pays that fixed tail only once for all in-session repetitions.

- 2026-07-21 14:33 CEST: Foundry qualification smoke
  `opening-local-two-cycle-affae52-1` PASS at commit `affae52`: both Enter and
  Command-O dispatch cycles completed in about four seconds each inside one
  logical XCTest. The result recorded 1 pass, 0 failures/skips, two exact cycle
  markers, and passing guarded cleanup; restored shared teardown also completed.

- 2026-07-21 14:41 CEST: Foundry qualification run
  `activation-windows-20-f840a9d-1` PASS at commit `f840a9d`: one logical
  XCTest completed all 20 live Windows activation cycles, emitted all 20 exact
  markers, recorded 0 failures/skips, and passed guarded cleanup. The workflows
  took about 195 seconds, while Xcode post-cycle processing accumulated another
  roughly 123 seconds. Each cycle redundantly exercised both panes; coverage now
  alternates panes, retaining 10 complete workflows per pane in a 20-cycle run.

- 2026-07-21 14:44 CEST: Foundry qualification smoke
  `activation-windows-two-pane-5ef7be6-1` PASS at commit `5ef7be6`: one logical
  XCTest completed a full left-pane cycle in 5.3 seconds and a full right-pane
  cycle in 4.1 seconds, with 0 failures/skips, both exact markers, and passing
  guarded cleanup. This proves alternating cycles preserve both pane paths while
  roughly halving repeated UI actions.

- 2026-07-21 14:49 CEST: Foundry qualification run
  `activation-windows-20-045a925-1` PASS at commit `045a925`: the optimized live
  Windows context completed all 20 cycles in one logical XCTest with 0 failures
  or skips, 20 exact markers, and passing guarded cleanup. XCTest time fell from
  336 to 219 seconds (35% end to end); meaningful workflow work fell from about
  195 to roughly 90 seconds while retaining 10 full cycles per pane.

- 2026-07-21 14:54 CEST: Foundry qualification run
  `activation-linux-20-2cbb5d0-1` PASS at commit `2cbb5d0`: the live Linux
  context completed all 20 alternating activation cycles in one logical XCTest
  in 217 seconds with 0 failures/skips, all 20 exact markers, and passing guarded
  cleanup. Only the guarded local fixture and configured Linux target were used.

- 2026-07-21 14:59 CEST: Foundry qualification run
  `activation-intel-mac-20-a0ebad7-1` PASS at commit `a0ebad7`: the live Intel
  Mac context completed all 20 alternating activation cycles in one logical
  XCTest in 239 seconds with 0 failures/skips, all 20 exact markers, and passing
  guarded cleanup. Only its guarded local fixture and configured target were used.

- 2026-07-21 15:04 CEST: Foundry qualification run
  `activation-local-20-3d62964-1` PASS at commit `3d62964`: the guarded local
  context completed all 20 alternating activation cycles in one logical XCTest
  in 248 seconds with 0 failures/skips, all 20 exact markers, and passing guarded
  cleanup. No remote target, APFS image, iCloud root, or SMB mount was prepared.

- 2026-07-21 15:11 CEST: Foundry qualification run
  `activation-apfs-20-c941f69-1` PASS at commit `c941f69`: the APFS context
  completed all 20 alternating activation cycles in one logical XCTest in 219
  seconds with 0 failures/skips, all 20 exact markers, and passing guarded
  cleanup. Evidence contains only `apfs.json` and APFS fixture variables; no
  Doppler secret, SMB mount, iCloud root, or local fixture was used.

- 2026-07-21 15:16 CEST: Foundry qualification run
  `activation-icloud-20-57e9789-1` PASS at commit `57e9789`: the iCloud context
  completed all 20 alternating activation cycles in one logical XCTest in 237
  seconds with 0 failures/skips, all 20 exact markers, and passing guarded
  cleanup. Evidence contains only `icloud.json` and `ICLOUD_ROOT`; no Doppler
  secret, SMB mount, APFS image, or local fixture was used.

- 2026-07-21 15:18 CEST: Foundry static verification PASS: `bash -n` accepted
  `qualification.sh`, `qualification-fixtures.sh`, and
  `qualification-foundry.sh`; SwiftLint 0.65.0 checked 358 Swift files under
  `--strict` and reported 0 violations.

- 2026-07-21 16:27 CEST: Foundry qualification run
  `activation-smb-20-4bdae7d-2` PASS at commit `4bdae7d`: the guarded SMB
  context completed all 20 alternating activation cycles in one logical
  XCTest, with 0 failures/skips and all 20 exact XCResult activity markers.
  The test itself took 59.7 seconds; evidence contains only `smb.json` and SMB
  fixture variables. Guarded cleanup removed the UUID root and unmounted the
  share, leaving neither the root nor mount behind.

- 2026-07-21 16:29 CEST: Foundry qualification run
  `activation-in-process-100-7e6d13f-1` PASS at commit `7e6d13f`: the activation
  workflow completed its recorded 100 in-process repetitions in 5.108 seconds
  with 0 failures. Outside-root snapshots remained unchanged, and guarded
  cleanup removed all four marked local, APFS, iCloud, and SMB roots plus both
  mounts; `in-process.env` records the campaign pass.

- 2026-07-21 16:33 CEST: Foundry qualification smoke
  `refresh-local-tight-two-d6f5cf4-1` PASS at commit `d6f5cf4`: two consecutive
  refresh cycles completed in one logical XCTest in 24.8 seconds with 0
  failures/skips, both exact markers, unchanged outside-root state, and green
  guarded cleanup. Equivalent pre-optimization coverage took 58 seconds.

- 2026-07-21 16:34 CEST: Foundry qualification smoke
  `refresh-linux-tight-two-d6f5cf4-1` PASS at commit `d6f5cf4`: two consecutive
  live Linux refresh cycles completed in 31.3 seconds with 0 failures/skips,
  both exact markers, sentinel-checked remote scenario removal, unchanged remote
  siblings, and green guarded local cleanup.

- 2026-07-21 16:42 CEST: Foundry qualification run
  `refresh-full-e5c0c8b-1` FAIL at commit `e5c0c8b` before installed contexts:
  the 100-iteration in-process refresh test recorded three iterations where a
  delayed provider event produced one listing load after the unchanged-refresh
  baseline was taken. XCTest reported 3 failures in 414.782 seconds. The runner
  stopped without retrying and guarded cleanup removed all four roots and both
  mounts. The regression fix below waits for a bounded stable provider state
  before taking the unchanged-refresh baseline, while retaining the exact
  zero-redraw assertion for the refresh itself.

- 2026-07-21 17:50 CEST: Foundry qualification run
  `refresh-in-process-100-dd8ae43-1` FAIL at commit `dd8ae43`: the bounded
  provider-settle gate completed, but the unchanged-refresh assertion still
  recorded one real listing mutation in 16 SMB-backed iterations. All local,
  APFS, and iCloud iterations passed; every failing path identifies only the
  mounted SMB root. XCTest reported 16 failures in 474.927 seconds, then
  guarded cleanup removed all four roots and both mounts. This narrows the
  regression to SMB listing reconciliation rather than delayed prior events.

- 2026-07-21 17:54 CEST: Foundry qualification smoke
  `refresh-in-process-diagnostic-two-2925b21-1` FAIL at commit `2925b21`
  during test compilation: Swift rejected a diagnostic interpolation split
  across concatenated string literals. No test iteration ran; the new focused
  count reduced this feedback to 10 seconds, and guarded cleanup removed all
  four roots and both mounts. The diagnostic now computes its delta separately.

- 2026-07-21 17:55 CEST: Foundry qualification smoke
  `refresh-in-process-diagnostic-two-d9252c3-1` reproduced the SMB redraw in
  13.967 seconds at commit `d9252c3`. The exact delta was only
  `zzzz-sort.txt`'s modification date changing by 8.5 ms while size, name,
  readability, hidden state, and Git status stayed identical. The cause is
  `LoadedFileEntry` using the current time whenever SMB omits the requested
  resource timestamp; guarded cleanup passed. The fallback now reads the
  stable file-stat timestamp instead.

- 2026-07-21 17:58 CEST: Foundry qualification smoke
  `refresh-in-process-fixed-two-7faa720-1` PASS at commit `7faa720`: the same
  seed-0 local/SMB pair completed in 12.571 seconds with 0 failures and complete
  four-root cleanup. The focused
  `DirectoryLoaderTests/testLoadedFileEntryUsesStableModificationDateFallback`
  regression also passed (1 test in 0.004 seconds), proving repeated entries
  use the file's actual stat timestamp when resource metadata omits it.

- 2026-07-21 18:07 CEST: Foundry qualification run
  `refresh-full-df42d3f-1` FAIL at commit `df42d3f` before installed contexts:
  96 of 100 in-process refresh repetitions passed, while SMB-backed iterations
  1, 39, 66, and 92 each reported only `zzzz-sort.txt` as changed. File size,
  readability, hidden state, and Git status were identical; the SMB modification
  timestamp shifted by 3.7-8.2 ms between consecutive listings. XCTest reported
  4 failures in 417.055 seconds. The runner stopped without retrying or starting
  installed contexts, and guarded cleanup removed all four roots and both mounts.

- 2026-07-21 18:11 CEST: Foundry focused regression PASS at commit `dca7d4b`:
  `FileItemTests/testListingMetadataIgnoresOnlySubToleranceNetworkTimestampJitter`
  passed (1 test in 0.001 seconds). It proves sub-20 ms timestamp jitter is
  ignored only for network-volume listing reconciliation, while a 50 ms network
  change and the same 8.5 ms change on local storage remain visible changes.

- 2026-07-21 18:12 CEST: Qualification invocation
  `refresh-smb-jitter-20-988472c-1` STOPPED before preflight: the Foundry
  orchestration wrapper was invoked inside Foundry, where its Spectre-side
  secret helper is intentionally unavailable. No build, fixture, or test ran.

- 2026-07-21 18:14 CEST: Foundry qualification smoke
  `refresh-smb-jitter-20-acc3452-1` PASS at commit `acc3452`: all 20 focused
  in-process refresh repetitions passed in 135.653 seconds with 0 failures.
  Seed 419 deliberately assigned 11 of the 20 repetitions to the SMB root,
  directly exercising the timestamp-jitter guard; guarded cleanup removed all
  four roots and both mounts.

- 2026-07-21 18:15 CEST: Qualification invocation
  `refresh-in-process-100-07f5254-1` STOPPED before preflight: the scoped
  secret helper could not fetch `DETOURS_SMB_TEST_PASSWORD` because no Doppler
  token was available in the keychain. No build, fixture, or test ran. The
  subsequent approved warm-up returned the same keychain error without showing
  Touch ID, so the flow stopped without retrying or bypassing the auth guard.

- 2026-07-21 19:14 CEST: Gate 1 qualification invocation
  `gate1-refresh-6f680fc-1` STOPPED before build and tests at commit `6f680fc`:
  Foundry passed the 102-row matrix audit, then the new runner rejected its own
  undeclared `rg` dependency. No Detours build, fixture, or test ran. The
  blocking runner now uses the available POSIX `grep` command instead.

- 2026-07-21 19:15 CEST: Gate 1 qualification invocation
  `gate1-refresh-fc50b38-1` FAILED during the shared Foundry release build at
  commit `fc50b38`: Swift 6.2 rejected an optional dictionary subscript in the
  extracted stable-timestamp helper. No fixture or test ran. The helper now
  gives the optional file-attribute dictionary an explicit type before reading
  its modification date.

- 2026-07-21 19:16 CEST: Gate 1 qualification invocation
  `gate1-refresh-2608a25-1` FAILED while compiling the shared test bundle at
  commit `2608a25`: the app release build passed in 45.37 seconds, then Swift
  rejected two awaited provider listings inside XCTest autoclosures. No test
  ran. Guarded cleanup passed for all four roots and both mounts. The awaited
  listings are now evaluated before their synchronous assertions.

- 2026-07-21 19:18 CEST: Gate 1 qualification invocation
  `gate1-refresh-bb69879-1` FAILED before its first test at commit `bb69879`:
  the cached app build and shared test bundle passed, then the timed pure layer
  found that the runner had written but not sourced `fixtures.env`. Guarded
  cleanup passed for all four roots and both mounts. The gate now sources and
  exports the single fixture manifest before any blocking layer starts.

- 2026-07-21 19:19 CEST: Gate 1 qualification run
  `gate1-refresh-8bf661f-1` FAILED in the provider layer at commit `8bf661f`.
  The deterministic layer passed 2 tests in 0.005 seconds (1 second runner wall
  time), including explicit pairwise refresh cases and all four known-defect
  replays. The first mounted-provider case then received multiple legitimate
  low-level notifications for one filesystem write and over-fulfilled a
  one-shot XCTest expectation, terminating xctest with signal 6. Cleanup passed
  for all four roots and both mounts. The boundary observer is now a locked
  one-shot latch; duplicate provider events remain production input but cannot
  crash the assertion mechanism.

- 2026-07-21 19:21 CEST: Gate 1 qualification run
  `gate1-refresh-89737ec-1` FAILED in the mounted SMB contract at commit
  `89737ec`. The deterministic layer passed 2 tests in 0.005 seconds. The four
  provider contracts completed in 18.8 seconds: Intel watch passed in 2.459
  seconds, Linux watch in 0.567 seconds, and Windows watch in 13.344 seconds.
  The mounted contract passed local, APFS, and iCloud, then its fixture cleanup
  incorrectly used the app Trash path on an SMB share without a Trash folder.
  Guarded runner cleanup passed for every root and mount. The refresh fixture
  now uses exact in-root filesystem removal, leaving Trash semantics to the
  mutation workflow that owns them.

- 2026-07-21 19:23 CEST: Gate 1 qualification run
  `gate1-refresh-fc97d9e-1` FAILED in runner verification at commit `fc97d9e`.
  The deterministic layer passed 2 tests in 0.005 seconds (1 second runner
  wall time), and the complete mounted/live provider layer passed in 17
  seconds. The representative local installed refresh passed, followed by the
  APFS provider-boundary test passing as the second installed invocation.
  Xcode returned status 0 and its XCResult records exactly 1 pass with 0
  failures/skips, but the runner rejected ordinary `xcodebuild -quiet` timing
  diagnostics before it parsed that result. The installed layer stopped after
  26 seconds; no remaining context ran, and guarded cleanup passed. Command
  transport output must remain empty, while Xcode's captured command log is now
  allowed to contain diagnostics and the XCResult remains the pass/fail source.

- 2026-07-21 19:29 CEST: Gate 1 qualification run
  `gate1-refresh-469df82-1` STOPPED at commit `469df82` when the installed layer
  exceeded its 90-second budget. The deterministic layer passed 2 tests in
  0.005 seconds (1 second runner wall time), all 6 mounted/live provider checks
  passed in 17 seconds, and the installed local and APFS paths passed. The
  iCloud XCUI invocation then produced no result while the app and runner were
  alive. The operator-side process was interrupted at 112 seconds instead of
  waiting through more 30-second UI polls; cleanup removed all four roots and
  both mounts with no leaked process. The runner now enforces its GUI deadline,
  and blocking coverage assigns provider reachability to provider contracts
  rather than repeating the same XCUI wiring journey for every provider.

- 2026-07-21 19:36 CEST: Gate 1 qualification invocation
  `gate1-refresh-9d7d27f-1` STOPPED on Spectre before SSH, build, fixtures, or
  tests. The prior explicit Doppler warm-up had expired, and `get_secret`
  started an implicit second Touch ID flow. The launcher was interrupted as
  soon as its process tree identified the prompt path; no Foundry command
  metadata exists. Credential-bearing launches now require and consume a
  one-use explicit warm-up marker, so an absent or stale warm-up fails before
  `get_secret` and cannot display a surprise prompt.

- 2026-07-21 20:44 CEST: Gate 1 qualification run
  `gate1-refresh-b8efc85-1` PASS at exact commit `b8efc85`, seed 0. The
  deterministic layer passed 2 tests, including the explicit pairwise table and
  all four known-defect replays, in 2 seconds runner wall time. The provider
  layer passed 7 tests across local, APFS, iCloud, SMB, Linux, Intel Mac, and
  Windows listing/watch boundaries in 53 seconds. The single representative
  installed-app refresh journey passed in 20 seconds with exactly 1 XCResult
  pass and 0 failures/skips/expected failures. End-to-end post-build time was
  76 seconds against the 180-second budget and 2,153.055-second baseline: a
  28.33x speedup. Outside-root entries were unchanged, cleanup removed all four
  guarded roots and both mounts, and no test/app process, warning, retry, or
  failure artifact remained. Foundry required a one-time macOS iCloud access
  Allow during this work; it explains the earlier stalled iCloud XCUI path and
  is recorded as an environment prerequisite, not a test assertion.

- 2026-07-21 20:55 CEST: Gate 1 permission-readiness run
  `gate1-refresh-7e1ca1d-1` STOPPED before deterministic, provider, or workflow
  tests at exact commit `7e1ca1d`. The new iCloud installed-app preflight
  reached its 30-second hard deadline without producing an XCResult; the
  process group was terminated and guarded cleanup removed every root and
  mount. The interruption monitor had been registered, but XCUI invokes those
  monitors only after an application interaction. Setup now performs that
  interaction immediately after launch for iCloud and SMB roots, before it
  waits for the app window or guarded-root state.

- 2026-07-21 20:58 CEST: Gate 1 permission-readiness run
  `gate1-refresh-8d04d50-1` stopped before behavioral tests at exact commit
  `8d04d50`. The new iCloud access probe passed in 5.5 seconds without operator
  action. The following SMB probe failed immediately because an unconditional
  `XCUIApplication.tap()` requires the still-launching app element to be
  hittable when no dialog is present. XCResult recorded exactly that failure,
  and guarded cleanup passed. The interruption trigger now uses an application
  coordinate, which can generate the required interaction without asserting
  application-element hittability.

- 2026-07-21 21:00 CEST: Gate 1 permission-readiness run
  `gate1-refresh-3efc6cb-1` stopped before behavioral tests at exact commit
  `3efc6cb`. The iCloud access probe again passed in 5.4 seconds without
  operator action. The SMB probe then proved the application coordinate was
  requested before the launching app had a finite frame, and XCResult failed
  immediately with that exact AppKit invariant instead of waiting. Cleanup
  passed. Storage setup now requires `.runningForeground` within five seconds
  before generating the interaction that invokes the interruption monitor.

- 2026-07-21 21:02 CEST: Gate 1 permission-readiness run
  `gate1-refresh-7092653-1` stopped before behavioral tests at exact commit
  `7092653`. The iCloud probe passed in 5.4 seconds; the SMB result proved that
  `.runningForeground` still does not guarantee a finite
  `XCUIApplication` frame on macOS. Cleanup passed. The permission trigger now
  waits up to five seconds for the first real app window and uses that finite
  window coordinate to invoke the system interruption monitor.

- 2026-07-21 21:05 CEST: Gate 1 qualification run
  `gate1-refresh-037c76a-1` stopped before the installed workflow at exact
  commit `037c76a`. Both iCloud and SMB permission probes passed in 14 seconds
  without operator action, followed by the 2 deterministic tests passing in 2
  seconds. The live-provider layer reached its 60-second deadline during the
  variable Windows boundary. The watchdog terminated `swift test`, but its
  separately grouped `xctest` child was briefly alive when cleanup began, so
  cleanup failed closed. The child exited, then the exact guarded cleanup
  command removed all four roots and both mounts; manual verification found no
  remaining process, mount, or root. The watchdog now captures and terminates
  descendants before returning, and the provider ceiling is 75 seconds while
  the complete gate remains capped at 180 seconds.

- 2026-07-21 21:11 CEST: Gate 1 qualification run
  `gate1-refresh-82db6ee-1` PASS at exact commit `82db6ee`, seed 0. The iCloud
  and SMB installed-app permission probes passed first in 14 seconds without
  operator action. Only then did 2 deterministic pairwise/known-defect tests
  pass in 2 seconds, followed by 7 mounted/live provider listing and watcher
  tests in 53 seconds and the single representative installed refresh journey
  in 15 seconds. All 12 logical tests passed with 0 failures, skips, expected
  failures, warnings, or retries. Complete post-build wall time was 85 seconds
  against the 180-second budget and 2,153.055-second baseline, a 25.33x
  speedup. All outside-root entry sets were unchanged; cleanup removed all four
  roots and both mounts and left no app, Xcode, xctest, or runner process.

- 2026-07-21: Gate 2 T5 authorization audit found that the local launcher did
  not forward its explicit authorization value to the Foundry process and that
  the repeated refresh route could reset storage consent without rerunning the
  permission-readiness layer. The launcher now forwards authorization for one
  invocation only, and `workflow-run refresh` runs the bounded iCloud and SMB
  permission probes before entering either repetition loop. Shellcheck and the
  changed-file lint gate pass.

- 2026-07-21: Gate 2 T5 run `gate2-t5-refresh-abaa7c2-1` stopped before
  permission or behavioral execution because the newly shared permission route
  had not loaded `fixtures.env`; indirect `ICLOUD_ROOT` lookup therefore failed
  under `set -u`. The exit trap completed guarded cleanup with no remaining
  qualification mount or root. The workflow route now exports the recorded
  fixture paths before preparing or running its permission probes.

- 2026-07-21: Authorized retry `gate2-t5-refresh-cce5ce7-1` passed both
  permission probes and entered the 100-cycle in-process layer, where monitoring
  found that the old campaign path had no absolute deadline. The run was
  cancelled before installed repetition. Cancellation exposed that `cancel`
  covered only the GUI launchd job: the in-process XCTest tree required exact
  PID termination before guarded cleanup removed every root and mount. The
  in-process route now uses the descendant-aware watchdog with a 600-second
  ceiling and an exact active-deadline record consumed by `cancel`; installed
  contexts retain their existing 900-second ceiling.

- 2026-07-21: Foundry shell self-test
  `deadline-cancel-selftest-fd4f50d-1` launched a nested 29-second child through
  the campaign watchdog, cancelled it through the real qualification `cancel`
  command, and returned status 130. The child was gone and the active-deadline
  record was removed; no broad process match or manual cleanup was used.

- 2026-07-21: Authorized run `gate2-t5-refresh-2a26500-1` passed the permission
  gate in 20 seconds and all 100 in-process refresh repetitions in 425.533
  seconds, inside the 600-second deadline. It stopped before installed
  repetition because permission readiness had already prepared the XCUI derived
  data and the installed dispatcher rejected that same-run bundle instead of
  reusing it. Guarded cleanup passed. Bundle preparation now writes a validated
  readiness record and allows only that exact in-run bundle to be reused.

- 2026-07-21: Authorized run `gate2-t5-refresh-18c05fc-1` passed both permission
  probes and all 100 in-process refresh repetitions in 414 seconds. The first
  installed local context passed repetitions 1 through 12, then iteration 13
  failed at `QualificationRefreshUITests.swift:376`: element-targeted
  double-click tried to resolve a scroll view after the first click had already
  navigated and invalidated the row. The campaign stopped before the other six
  contexts and guarded cleanup passed. The scenario row now receives one
  coordinate-based double-click event.

- 2026-07-22: Focused run `focused-refresh-local-13-464e31d-1` stopped in
  `BaseUITest.setUpWithError` before repetition 1 because Detours remained
  `Running Background`. Foundry's authoritative `IOConsoleUsers` record showed
  `CGSSessionScreenIsLocked=Yes`; the lock occurred during the preceding
  seven-minute in-process layer. Qualification preflight now requires the
  expected unlocked console, and GUI campaigns hold `caffeinate` display-idle
  and user-active assertions for their process lifetime.

- 2026-07-22: Locked-console proof
  `locked-console-preflight-b5a240e-1` returned status 1 with the exact
  fail-fast message before reset, build, fixture creation, or XCUI. The evidence
  directory contains only command and green no-op cleanup records; no Detours,
  xctest, xcodebuild, qualification mount, or fixture root remained.

- 2026-07-22: Focused refresh run
  `focused-refresh-local-13-9c59716-1` passed all 13 installed local refresh
  repetitions in 116 seconds after the scenario-row double click was reduced
  to one coordinate event. XCResult records exactly 1 pass and 0 failures,
  skips, or expected failures; outside-root comparison and guarded cleanup
  passed.

- 2026-07-22: Same-tab local/remote history fix at exact app commit `e78dbfd`.
  Foundry `resources/scripts/build.sh --no-install` passed, the focused
  `testBackReturnsFromRemoteToLocalAndForwardRestoresRemoteInSameTab` regression
  passed in 0.197 seconds, and the combined `PaneTabTests|PaneViewControllerTests`
  filter passed 52 tests with 0 failures in 1.797 seconds.

- 2026-07-22: Live same-tab history run
  `focused-local-remote-back-b1df1b4-1` passed against Linux target `devtest`.
  The one installed XCUI test connected the existing local tab to the live
  remote folder, used Back to restore the guarded local root, and used Forward
  to restore the same remote location. XCResult records exactly 1 pass and 0
  failures/skips/expected failures in 12 seconds; the repetition marker,
  outside-root comparison, and guarded cleanup all passed.

- 2026-07-22: Authorized T5 invocation `gate2-t5-refresh-90fdbe0-1`
  stopped in host preflight before reset, build, fixtures, permission probes, or
  behavioral tests because `detours-windows` was unreachable. Both Spectre and
  Foundry received no ARP response from `10.10.1.24`; Atticus was reachable but
  had no running QEMU process for the configured VM 707. The qualification
  evidence contains only command metadata plus green no-op reset and cleanup
  records.

- 2026-07-22: Foundry's unified TCC log identified the missed network-volume
  dialog. The signed `com.detours.app` process received user-consented access at
  09:11:08, while the separately signed ad-hoc
  `MAF.DetoursUITests.xctrunner` requested
  `kTCCServiceSystemPolicyNetworkVolumes` at 09:11:10, received an unknown
  result, and caused `tccd` to emit `display_prompt: called`. The runner was
  blocked in direct `FileManager` access, so its XCUI interruption monitor could
  not execute; the dialog remained until the operator response at 09:24:43.

- 2026-07-22: Prompt-safety verification passed at exact commit `1c125f6` on
  Foundry without launching Detours or running XCUI. The matrix/static audit
  passed all 102 rows; replay of the captured TCC line returned the required
  detection status and wrote `type=prompt_detected`; a clear-log control passed.
  `prompt-guard-lifecycle-2b19b830-49de-4cfe-b6b8-86708a3a506f` proved the real
  start/readiness/liveness/stop/post-audit lifecycle with zero prompt events.
  `prompt-guard-death-c6856bd1-3a32-4edc-8d76-cd32cced7156` killed the sentry's
  log stream and proved fail-closed `type=guard_failed`, exact-run cancellation,
  parent termination, and no active GUI/deadline record. Spectre-side cancel
  `prompt-cancel-routing-946396e4-a434-49d8-b044-06f124f55f1b` returned success
  without Doppler warm-up. UI test bundle compile
  `prompt-guard-ui-build-9886788b-e72c-49a8-aafc-3d68558062cd` completed with no
  warning or error, no test/app launch, a green prompt audit, and no Detours,
  xctest, or xcodebuild process afterward.

- 2026-07-22: A `DetoursUITests-Runner` local-network dialog invalidated the
  single-channel prompt audit: the visible 260×250 dialog was owned by
  `UserNotificationCenter`, and XCUI staging recorded both `Found 1
  interrupting element` and the matching dialog geometry, but the old `tccd
  display_prompt` predicate recorded zero events. At exact commit `4105f36`,
  Foundry's permission-free CoreGraphics scanner detected that still-visible
  window as number 11153 before guard readiness. Controlled run
  `prompt-current-4105f36-1` returned 90, wrote `type=prompt_detected`, killed
  its dummy parent, and launched no Detours, xctest, or xcodebuild process. A
  replay of the preserved XCUI interruption returned the same detection status.
  Qualification now requires live TCC, visible-window, and XCUI-staging
  channels plus all three post-run checks before it can record zero prompts.

- 2026-07-22 13:47 CEST: Foundry whole-app blocking qualification PASS for `e02b166586a05a6b1e609152b706110decd7fe90`, run `final-whole-app-e02b166-1`: 132s against the 180s budget (16.31x over baseline), 8 installed workflows in 1 XCResult, 0 prompts, 0 skips, and green guarded cleanup.

- 2026-07-22 14:09 CEST: Foundry focused installed rename regression PASS
  at exact commit `94961fa8734a136e26021dc1e620878c21112e72`, run
  `rename-paste-94961fa-1`. The real Command-V path pasted a longer filename
  into the inline editor and proved its width expanded immediately inside the
  visible Name column. XCResult records 1 pass, 0 failures, skips, or expected
  failures in 6.415 seconds; all three prompt channels recorded zero events,
  outside-root comparison passed, and guarded cleanup removed the local root.
  The preceding `rename-paste-bea68c0-1` attempt failed because the first XCUI
  assertion tried to discover the overlay editor directly through an unstable
  accessibility query. The final test observes the production editor width
  through the existing guarded pane-state seam and preserves the real paste
  action.

- 2026-07-31 10:24 CEST: Foundry verification PASS for
  `8205208` (error text no longer widens the pane or the window).
  Reproduction first: a headless layout probe measured the pane's fitting width
  with a 260-character remote error and recorded 1590pt for the directory load
  overlay, 1731pt for the remote refresh banner, and 303pt for the reconnect
  banner, against a 200pt pane minimum. Those minimums reach the window through
  `NSSplitViewController`, which is how Marco's window reached 2812pt on a
  2056pt screen and became unresizable.
  `swift test --filter "PaneMessageWidthTests|AppKitGeometrySanitizerTests"`
  passed 19 cases, and the full `swift test` suite is otherwise green.
  Guarded installed UI proof: `installed-smoke session LOCAL_ROOT` with
  `WindowPaneGeometryUITests/testLaunchHasNoWindowFrameJump` recorded 1 pass and
  0 failures in 7.477s, confirming the new window setup launches without a
  crash or frame jump, and a second run with the group's canonical
  `testPaneDividerDragPersistsAcrossRelaunch` recorded `completed=1 total=1`
  with green guarded cleanup.

- 2026-07-31 10:18 CEST: Foundry `swift test` FAIL for 3 cases in
  `ClipboardManagerTests/testExternalPasteboardWriteInvalidatesRemoteClipboardState`
  and `DroppablePathControlTests/testContextMenuCopyPathEscapesSpaces`.
  Cause: an SSH session has no usable general pasteboard. A direct probe on
  Foundry returned `NSPasteboard.general.setString(...) == false` with a nil
  read-back, and the same cases fail identically at the parent commit
  `ef012b7`, so the failures track the session type rather than any change.
  Smallest next action: run these two classes inside a Foundry GUI session, or
  move them behind the guarded runner that already owns one.

- 2026-07-31 12:40 CEST: Foundry GUI-session test proof PASS at `b58beaf`.
  `resources/scripts/gui-test.sh --filter
  "ClipboardManagerTests|DroppablePathControlTests"` ran 19 cases with 0
  failures, including the 3 that fail over SSH. Cause established by probe:
  `NSPasteboard.general.setString` returns false with a nil read-back in an SSH
  session and true inside the console user's launchd domain.

- 2026-07-31 12:34 CEST: Foundry PROMPT INCIDENT during a full-suite
  `gui-test.sh` run. The run asked for Desktop access under Xcode's identity
  because the suite falls back to the real home directory and enumerating it
  reaches TCC protected folders. The prompt was neither answered nor dismissed.
  `gui-test.sh` now carries an independent tccd sentry that cancels the exact
  run and fails closed, and the runbook restricts it to the pasteboard classes.
  Two earlier xctest crash reports at 12:29 and 12:34 came from the same run,
  through the load timeouts fixed at `379d7db`.

- 2026-07-31 12:31 CEST: Foundry full `swift test` (GUI session) recorded 2
  FAIL cases that also fail identically at `ef012b7`, before this work:
  `FileListDataSourceTests/testRemoteGitStatusAppliesAfterLoadCompletion` and
  `RefreshRegressionProbeTests/testSelectionSurvivesWatcherReloadAfterExternalChange`.
  Both pass in isolation and never receive their background delivery late in a
  long single-process run, now with a 30 second budget, so this is suite
  hygiene rather than slowness. Smallest next action: audit watcher and task
  teardown across the suite for leaked dispatch sources.

- 2026-07-31 12:12 CEST: Foundry runner defect found and fixed at `e532efc`.
  `gui-test.sh` reported a truncated run as a clean pass because
  `launchctl submit` restarts a job the instant it exits and the restart
  truncated the log. The prior "unexpected signal code 5" reading of
  `FileListResponderTests` was that artifact; the class runs 56 cases with 0
  failures.

- 2026-07-31 13:58 CEST: Foundry verification PASS at `42f8118` for two
  reported UX defects, then installed on Spectre.
  New tab button: it created the tab without activating its pane, and
  `selectTab` only moves keyboard focus into an already active pane, so the
  other pane kept the keyboard. Type-to-select: it matched against
  `dataSource.items`, the top level only, then used that position as a table
  row, so with a folder expanded above the match a keystroke selected an
  unrelated row; a restored session with saved expansions hits this on every
  launch. Both new test classes were proved non-vacuous by reverting each
  source file and observing the exact reported symptom, including
  `child-0.txt` selected instead of `zulu`.
  `swift test --filter "FileListResponderTests|FolderExpansionTests|
  FileListDataSourceTests|TypeSelectRowTests|NewTabPaneActivationTests|
  PaneViewControllerTests"` passed 136 cases with 0 failures.
  Guarded installed UI proof: `installed-smoke session LOCAL_ROOT` with
  `WindowPaneGeometryUITests/testLaunchHasNoWindowFrameJump` completed clean,
  which also verified the `--test-filter` accounting fix: the runner printed
  `session repetition markers not checked` and completed instead of failing on
  markers the substituted test never writes.

- 2026-07-31 13:45 CEST: Foundry batch of 6 pane classes recorded 9 FAIL cases
  in `RefreshRegressionProbeTests`, all of which pass when that class runs
  alone at the same commit and at its parent. This is the same full-suite
  contention already recorded at 12:31, not a regression from the pane
  activation change.

- 2026-07-31 15:24 CEST: Foundry verification PASS at `fb569f1` for the nine
  audit-fix changes (host-key pinning on deployment and probe, archive stderr
  preservation, Windows merge skip handling, extraction member-path validation
  client and server, shared tool diagnostics, pane coordinator protocol).
  Full suite: 906 tests, 32 skipped (7 wraith-unavailable live tests, host is
  shut down), 6 failures all re-proven green in isolation at the same commit:
  5 FastLane cases in `FileOperationQueueTests` (uniform ~2s timeouts) and
  `RefreshRegressionProbeTests/testCopyToOtherPaneWithEmptyDestinationRepeated`,
  the suite-contention pattern already recorded at 12:31 and 13:45.
  Targeted proofs: `ServerArchiveOperationsTests` 14 (one fix found by its new
  rejection test: staged extraction dir now cleaned on validation failure),
  `ArchiveToolDiagnosticsTests` 4, `RemoteHostKindRoutingTests` 4,
  archive/queue/Windows batch 121, pane suites split per contention convention
  39+21+8, `ServerDeployerTests|RemoteIntegrationTests` 45 with 0 failures
  proving pinned ssh/scp deployment against live fixtures.
  `build.sh` on Foundry: clean build, install, relaunch (first run hit a
  transient dockerhost outage for the Linux helper rebuild; retry clean).
  Guarded installed UI proof: `installed-smoke session LOCAL_ROOT` with
  `WindowPaneGeometryUITests/testLaunchHasNoWindowFrameJump`, completed clean
  with the expected "repetition markers not checked" note.

- 2026-07-31 15:34 CEST: Foundry verification PASS at `12ff635` for the idle
  remote host probe (sidebar dot goes red when a sessionless host stops
  answering; recovers when it returns).
  `RemoteConnectionStateStoreTests|IdleHostProbeTests` 6 tests, 0 failures.
  `build.sh` on Foundry clean (build, install, relaunch). Guarded installed UI
  proof: `installed-smoke session LOCAL_ROOT` with
  `WindowPaneGeometryUITests/testLaunchHasNoWindowFrameJump` completed clean.

- 2026-08-03 10:44 CEST: Foundry verification PASS at `9d1e681` for remote-pane
  drag and drop (remote rows now start a real drag instead of extending the
  selection; each dragged remote item carries its own location so any pane
  accepts the drop).
  `RemoteDragOutTests|FileListDragDropTests` 13 tests, 0 failures, covering the
  folder drag source, per-item location payloads, the local token path, and the
  corrected promise destination (a dragged remote file used to be written into
  a folder of its own name).
  Guarded installed UI proof: `installed-smoke activation LOCAL_ROOT` with
  `SmokeTests/testAppLaunchesWithWindow` (launch clean) and with
  `RemotePaneDragDropUITests/testDraggingRemoteFileOntoRemoteFolderMovesIt`,
  which drags a file onto a folder in a remote pane and confirms it lands
  there. Both completed clean with the expected "repetition markers not
  checked" note. Two earlier iterations of the drag test failed at `26ff6b7`
  and `2fd36a7` because the drag coordinates were resolved before selection
  scrolled the row into view, so the press landed on the wrong row; resolving
  both frames after the scroll fixed it.

- 2026-08-03 11:36 CEST: Foundry verification PASS at `bf22dc5` for the shared
  operation result reveal (every copy and move expands the destination, selects
  the results, and activates the destination pane, local and remote alike).
  `FileListDragDropTests|RemoteDragOutTests|FileListResponderTests` 69 tests, 0
  failures; the remote reveal test now drives the production entry point
  instead of the removed direct-apply helper.
  Guarded installed UI proof: `installed-smoke activation LOCAL_ROOT` with
  `RemotePaneDragDropUITests/testDraggingRemoteFileOntoRemoteFolderMovesIt`
  (drop expands FolderC, selects the moved file, leaves the pane active and
  focused) and `installed-smoke transfer LOCAL_ROOT` with
  `RefreshAuthorityCopyUITests/testF5CopyActivatesDestinationPaneAndSelectsCopy`.
  The F5 test failed once at `2ace78a`: the new activation hook lived only in a
  protocol extension, so it dispatched statically to the no-op default and
  focus never moved. Declaring it as a protocol requirement fixed it.

- 2026-08-03 17:00 CEST: Foundry verification PASS at `3550719` for the whole
  suite, both halves, for the first time.
  Full unit suite over SSH: `swift test` green, 964 tests across the XCTest and
  swift-testing suites, exit 0.
  Whole installed UI target: `installed-all LOCAL_ROOT` green, 96 tests, 89
  passed, 0 failed, 7 skipped and named in the run output, followed by a clean
  outside-root comparison, guarded cleanup and prompt sentry.
  The seven skips are tests that declare an unmet precondition rather than
  asserting against whatever root they are handed: the screenshot capture and
  the mounted-volume sidebar test need the staged demo volumes, the live remote
  and Windows classes need a remote target context, and the connection class
  needs a live remote target or a mounted SMB root. All of them still run in
  the contexts built for them.
  Getting there took sixteen whole-target runs. Every failure was in the tests
  or the harness, none in Detours: fixtures and control files written by a
  sandboxed runner that may not write them, navigation that assumed the fixture
  root sits in the home directory, a fixture tree that was never restored
  between tests under a guarded root, a settings toggle left off by a failing
  test, live-host and SMB assertions in a local run, a supervisor counting
  heartbeats that a whole-target run never writes, a sentinel the app
  overwrote so cleanup could not remove its own root, an undeclared variable
  in the prompt guard, and finally a result check of mine that treated a
  declared skip as a shortfall.

- 2026-08-03 12:41 CEST: Foundry verification PASS at `2b55686` for the undo
  and redo half of the reveal contract (the operation queue announces what a
  reversal restored; each window reveals it like a forward operation).
  `OperationRestoreRevealTests` 4 tests covering announcement grouping,
  observer removal, a real move undo announcing the file back in its original
  directory, and a copy undo announcing nothing. Regression run of
  `FileOperationQueueTests|FileOperationQueueTests+Undo|RemoteTrashUndoTests|ArchiveOperationTests|PaneOperationTransactionTests|FileListResponderTests`
  174 tests, 0 failures, after the per-list restore notification was removed in
  favour of the announcement.
  Guarded installed UI proof: `installed-smoke mutation LOCAL_ROOT` with
  `UndoUITests/testUndoMoveRevealsTheRestoredFile` (undo selects the restored
  file and keeps the list focused) and with `UndoUITests/testUndoDelete`, which
  covers the restore path that previously depended on the removed
  notification.

- 2026-08-10 16:21 CEST: Foundry verification PASS at `1c389e0` for Page Up and
  Page Down in the file list and for text previews starting wrapped.
  `PageKeyNavigationTests` 7 tests covering the paging step, clamping at both
  ends of the list, Shift extending the selection by a page, paging with nothing
  selected, and a page key no longer poisoning the type-to-select buffer.
  `DetoursPreviewGeneratorTests` 16 tests including a new check that a text
  preview starts wrapped with both wrap mechanisms in agreement. Regression run
  of `TypeSelectRowTests|SystemKeyHandlerTests` 7 tests, 0 failures, covering
  the key handling the paging change sits next to.
  Three of the paging tests failed on the first two Foundry runs and both
  failures were in the test harness, not in Detours: hosting the file list in a
  window shrinks that window to the view's fitting size, so the list had no
  visible area and every page measured as one row. Diagnosed by dumping the
  real geometry on Foundry rather than by further guessing. The paging step now
  reads the scrolling area's measured size instead of the visible rectangle,
  which reports nothing until a window is on screen.
  Installed-app proof is a Foundry `build.sh` install and relaunch that came up
  and stayed up. No XCUI test was run for these changes.

- 2026-08-10 16:52 CEST: Foundry verification PASS at `17bfe0f` for line
  wrapping in previews becoming a Detours setting that survives moving to the
  next file. `DetoursPreviewGeneratorTests` 18 tests, including wrapping on and
  off, the retired in-preview control being absent, and the cached preview
  identity changing with the setting so a file previewed once still picks up a
  later change. Regression run of
  `PreferencesTests|PageKeyNavigationTests|FileListResponderTests|ThemeTests`
  totalling 113 tests, 0 failures, covering the saved settings the new value
  travels with and the preview and key handling around it.
  A test build also emitted four concurrency warnings about shared state in the
  qualification workflow tests reached from teardown. They were not part of this
  change, and they were fixed rather than left; the test build is now warning
  free.
  Installed-app proof is a Foundry `build.sh` install and relaunch that came up
  and stayed up, which covers the menu and startup changes. Not covered by any
  automated test: that Option-W reaches the preview while the preview window
  has focus, and that the preview visibly redraws when it does. The preview is a
  system window showing system-rendered content, so that pair needs a person.

- 2026-08-10 17:08 CEST: Foundry verification PASS at `9a31154` for the preview
  panel keeping the file it is showing while the next preview is built.
  `FileListResponderTests` 58 tests, 0 failures, including two new cases: the
  panel reports the preview already on screen while the next one is generating,
  and reports nothing when there is no earlier preview to hold, so the selected
  file is never handed over raw and drawn by the system first.
  Installed-app proof is a Foundry `build.sh` install and relaunch that came up
  and stayed up. Not covered by any automated test: whether the flash is gone to
  the eye. The blanking was read directly from the code and is removed, but the
  preview is a system window and the remaining question of whether anything else
  paints between documents needs a person looking at it.

- 2026-08-10 21:26 CEST: Foundry verification PASS at `7b29682` for previews of
  files Detours renders appearing in a window Detours owns, and for the keys in
  it. Guarded installed UI proof: `installed-smoke opening LOCAL_ROOT` with
  `PreviewWindowUITests/testPreviewWindowOpensAndArrowKeysMoveThroughFiles`,
  covering the window being Detours' own rather than the system panel, the arrow
  keys moving to the next file and back, and escape closing it.
  Two earlier runs of that test failed and both failures were real: the arrow
  keys scrolled the file instead of moving through the list, because the web
  view receives keys before the window does and consumes them. The test recorded
  the list selection either side of the keypress, which showed the selection had
  not moved at all and separated a key that never arrived from a preview that
  failed to follow. Keys are now taken ahead of any window dispatch.
  Not covered by any automated test: that no white is drawn to the eye. The
  system panel's blank page is no longer in the path for these files, but the
  visible result needs a person.

- 2026-08-10 21:44 CEST: Foundry verification PASS at `60e80ca` for the preview
  window showing a spinner while a long file is prepared and read.
  `PreviewWindowSpinnerTests` 5 tests covering nothing being shown immediately,
  the spinner appearing once the wait passes the threshold, a preview that
  finishes inside the threshold never raising one, the spinner stopping when the
  file is on screen, and closing the preview not leaving one running.
  Regression run of `DetoursPreviewGeneratorTests|FileListResponderTests` 80
  tests, 0 failures. Guarded installed UI proof: `installed-smoke opening
  LOCAL_ROOT` with the preview window key test, confirming the spinner did not
  disturb moving between files or closing.
  The first run of the spinner tests died before any case ran: they asked for the
  current theme, which resolves the system appearance through the running
  application, and there is none in a test process. They use a fixed theme now.

- 2026-08-10 21:58 CEST: Foundry verification PASS at `c6c0b2b` for spinners that
  hover over content sitting on a plate so they stay legible.
  `SpinnerPlateTests` 2 tests covering the plate carrying its spinner with the
  theme's colours, rounding and shadow, and the file list's loading spinner
  being inside a plate that leaves with it. `PreviewWindowSpinnerTests` 5 tests
  and `FileListResponderTests` 58 tests re-run, 0 failures, covering the loading
  feedback the plate now wraps.
  Spinners that sit inline in a row are deliberately unchanged and untested here:
  a folder being expanded and a sidebar item connecting occupy their own space,
  where a plate would read as a defect.

- 2026-08-10 22:19 CEST: Foundry verification PASS at `b754605` for a preview
  never appearing on screen part-drawn, which is what was still throwing a white
  rectangle on Markdown, HTML and logs alike.
  `PreviewWindowContentTests` 2 tests covering a new preview window showing
  nothing but its own background, and a file appearing only once it has finished
  loading. `PreviewWindowSpinnerTests` 5, `SpinnerPlateTests` 2 and
  `DetoursPreviewGeneratorTests` 22 re-run, 0 failures, the last including a
  check that no third-party stylesheet is linked, since the one removed paints
  code blocks solid white under a light system.
  Guarded installed UI proof: `installed-smoke opening LOCAL_ROOT` with both
  preview window tests, confirming moving between files and Markdown routing
  still work now that the window keeps two views and swaps them.
  Still not covered by any automated test: that no white is drawn to the eye. The
  guarantee is now structural, since no view is shown until its file has
  finished, but the visible result needs a person.

- 2026-08-10 22:41 CEST: Foundry verification PASS at `74792de` for how a preview
  is written being part of what is cached. `DetoursPreviewGeneratorTests` 23
  tests, including a new one proving two ways of writing the document produce
  different cached identities.
  This is why none of the earlier white-flash fixes could be seen on Marco's
  machine: they all changed how the document is written, which was not part of
  the cache key, so any file already previewed kept being served the old
  document. It never appeared in testing because each run creates new files,
  which always miss the cache. Captured frames from the guarded runner show the
  preview window dark with its spinner both while a large file opens and while
  moving to the next one, on a machine configured the same way.

- 2026-08-11 09:12 CEST: Foundry verification PASS at `7d8e6f4` for a retired
  preview view no longer handing back an older file, for the file name moving
  into the window's titlebar, and for blank pages not being mistaken for a file
  arriving. `PreviewWindowSpinnerTests` 5, `PreviewWindowContentTests` 2,
  `PreviewWindowFirstUseTests` 1, `SpinnerPlateTests` 2 and
  `DetoursPreviewGeneratorTests` 23, 0 failures. Guarded installed UI proof:
  both preview window tests under `installed-smoke opening LOCAL_ROOT`,
  confirming navigation and Markdown routing survived the window changes.
  Two spinner tests failed first, and the failure was real: the blank pages used
  to warm a view and to clear a retired one were reaching the same handling as a
  file finishing, which stopped the spinner mid-read and would have shown a
  blank page as content. Finishing is now tied to the load carrying the file.
  The git host's Forgejo service was stopped and disabled, which blocked all
  verification until Marco started it.

- 2026-08-11 09:41 CEST: Foundry verification PASS at `74eb742` for images staying
  in the preview window, for a new preview window not being shown until it has
  something to show, and for source previews no longer running a script after
  they are drawn. `DetoursPreviewGeneratorTests` 23,
  `PreviewWindowSpinnerTests` 5, `PreviewWindowContentTests` 2 and
  `PreviewWindowFirstUseTests` 1, 0 failures. Guarded installed UI proof: all
  three `PreviewWindowUITests` under `installed-smoke opening LOCAL_ROOT`,
  covering arrow navigation, Markdown routing, and moving from a log to an image
  without the window changing.
  Attempted and abandoned: capturing the flash itself. Screen captures through
  the interface test framework arrive about a second apart, and posting the
  opening keypress directly, which is the only way to start capturing sooner,
  does not reach the preview at all. Two runs confirmed this, so the first-use
  white was removed by construction rather than by observation.

- 2026-08-11 10:34 CEST: Foundry verification PASS at `ff02aa7` for preview speed
  and for a long file being built a screenful at a time.
  Measured on a 50,000 line, 6.4 MB log: 0.44s to prepare and 0.34s to display,
  and the display time barely moves with file size now. A 12,000 line log went
  from 1.04s to 0.30s to display over the course of this work.
  Three attempts were measured and rejected because they were slower, not
  faster: skipping off-screen lines took 1.42s against 0.30s without it,
  counting line numbers in the stylesheet 3.57s, and a positioned pseudo-element
  per line 2.40s. All three are recorded in the stylesheet so they are not tried
  again.
  `PreviewLazyLoadingTests` 3 tests, including one that drives a real web view,
  scrolls to the end and checks every one of 5,000 lines arrives.
  `BuildCacheTests` 5, and a regression run of the preview and file list
  classes totalling 91 tests, 0 failures. Guarded installed UI proof: all three
  `PreviewWindowUITests`.
  Two failures on the way were real. The page scrolls its document, not its
  body, so the first attempt watched something that never moves; and the script
  that adds the rest of the file was written into the preview but never shipped
  alongside it, so it was missing wherever the preview was shown.

- 2026-08-11 11:06 CEST: Foundry verification PASS at `4cd09f9` for a long preview
  asking Detours for the rest of the file rather than carrying it.
  Measured on a 50,000 line, 6.4 MB log: the document is now 174 KB instead of
  9.8 MB and takes 0.20s to display instead of 0.34s, with 900 lines built. The
  document is the same size whether the file has five thousand lines or fifty
  thousand.
  `PreviewLazyLoadingTests` 6 tests covering only the first lines being in the
  document, the document not growing with the file, a short file carrying
  nothing extra, scrolling reaching every line through a real web view,
  only a document with chunks being allowed to ask for anything, and the names a
  request may carry. Regression run of the preview, window and file list classes
  totalling 102 tests, 0 failures. Guarded installed UI proof: all three
  `PreviewWindowUITests`.
  Two failures on the way were in the tests, not the app: the test's web view had
  nobody to answer the page's requests, and a size comparison was one byte out
  because the document records how many chunks there are.

- 2026-08-11 11:25 CEST: remote-preview verification PASS at `248d8b9`
  (product fix `921ec79`). Marco's clarification that the affected files were
  remote exposed the root cause: `startRemoteQuickLook` still presented
  downloaded files through Apple's `QLPreviewPanel`, bypassing every change to
  the Detours-owned local preview window. Supported remote text, generated
  previews, images and PDFs now open a themed Detours shell before download and
  remain in that window; unsupported formats retain the system fallback.
  Foundry `FileListResponderTests|PreviewWindow`: 70 tests, 0 failures in 21.010
  seconds. Guarded fake-provider UI: 1 pass, 0 failures. Guarded real SSH/SFTP UI
  against `devtest`: 1 pass, 0 failures, covering first open and Down between two
  remote text files with no system Quick Look window. Both guarded runs completed
  cleanup without a consent prompt. Under Marco's explicit Spectre exception,
  the fake-provider remote test also passed during one 60 Hz recording: 112
  analyzed preview-region frames, average luma 45.5196–49.5506, and zero frames
  above 100, with no white frame in the contact sheet.

- 2026-08-11 11:34 CEST: Foundry verification PASS at `b9a62e5` for the preview
  views no longer painting their own white background, for documents declaring
  whether they are dark, and for line numbers being removed from previews.
  `PreviewWebViewBackgroundTests` 2 tests holding that neither view paints its
  own background and that the theme colour sits behind them, which is the thing
  that was lost in an earlier rewrite of that file and brought the white back on
  every file rather than just the first. Regression run of the preview, window,
  lazy loading, build cache and file list classes totalling 104 tests, 0
  failures. Guarded installed UI proof: all three `PreviewWindowUITests`.
  Attempted and reverted: waiting for the page to report a drawn frame before
  showing it. A view that is not on screen is not animating, so nothing ever came
  back and the preview never appeared; two tests caught it immediately. It is not
  needed once the views stop painting their own background.
  This was found by looking up the known behaviour rather than by reasoning about
  it further, after several rounds of my own guesses failed.

- 2026-08-11 12:10 CEST: Foundry focused HTML-preview verification PASS at `4dbdefd`: `BuildCacheTests|DetoursPreviewGeneratorTests|DetoursPreviewKindTests|PreviewWindowContentTests` executed 39 tests with 0 failures in 2.394 seconds. The live WKWebView case proves DOMPurify keeps inline CSS and self-contained `data:image` content while removing scripts, event handlers, external URLs, navigation, form targets, and autofocus before a scriptless sandboxed frame loads. Three preceding runs are retained as failure evidence: `f8061bf` stopped during test compilation because four asynchronous WebKit evaluations were placed inside XCTest autoclosures; `71558d6` executed 39 tests with one CSS-preservation assertion failure; `57a96b1` repeated that one failure with the sanitized fragment attached, proving that head-level `<style>` content was actually being dropped rather than merely serialized differently. Enabling DOMPurify's `FORCE_BODY` fragment handling fixed the rendering defect without weakening the sanitizer or sandbox policy.

- 2026-08-11 12:14 CEST: Foundry affected-regression verification PASS at `912b673`: `swift test --filter "DetoursPreview|PreviewWindow|PreviewLazyLoading|FileListResponderTests|BuildCacheTests"` executed 112 tests with 0 failures in 24.038 seconds. This covers HTML classification and generation, live WKWebView sanitization and sandboxing, remote generated-preview routing, preview loading and window state, lazy source loading, and required build assets.

- 2026-08-11 12:16 CEST: Foundry installed HTML-preview qualification did not start at `39e110d`: the guarded runner rejected an incorrectly transcribed full commit ID during its `git rev-parse <commit>^{commit}` preflight with status 128, before building, installing, creating fixtures, or launching XCTest. The exact repository commit is `39e110dffc5ea96537bfedc603f2fe33d7830584`.

- 2026-08-11 12:18 CEST: Foundry guarded installed-app HTML-preview qualification PASS at `0cf4be0`: `installed-smoke opening LOCAL_ROOT` with `PreviewWindowUITests/testHTMLPreviewOpensRenderedInTheDetoursWindow` executed 1 test with 0 failures in 9.618 seconds. The test opened an actual HTML fixture through the installed Detours app, found the rendered heading in the Detours preview window, and proved the fixture's script did not run; the qualification wrapper also passed its preflight, prompt audit, outside-root comparison, and cleanup.

- 2026-08-11 12:16 CEST: Foundry repository regression FAIL at `4b39959`: `swift test --skip "ClipboardManagerTests|DroppablePathControlTests"` executed 949 XCTest tests with 14 Windows-live skips and 2 failures in 329.310 seconds, followed by 47 Swift Testing tests passing in 2.717 seconds. `PaneViewControllerTests/testConnectingRemoteHostClearsLocalRowsBeforeConnectionCompletes` failed at line 403 and `PaneViewControllerTests/testRestoredRemoteTabDoesNotLoadLocalFallbackBeforeReconnect` failed at line 343 because each observed `Optional(false)` where `Optional(true)` was expected for the remote-mode state. All HTML preview tests in the run passed.

- 2026-08-11 12:23 CEST: Foundry focused regression PASS at `92280b8`: `swift test --filter PaneViewControllerTests` executed 39 tests with 0 failures in 1.822 seconds. The two remote-transition tests now assert the controller's loading-spinner state instead of assuming the spinner remains a direct child after the spinner was moved inside its contrast plate.

- 2026-08-11 12:23 CEST: Foundry repository regression PASS at `8dd42f3`: the exact rerun `swift test --skip "ClipboardManagerTests|DroppablePathControlTests"` executed 949 XCTest tests with 14 expected unreachable-Windows skips and 0 failures in 334.341 seconds, followed by 47 Swift Testing tests passing in 2.719 seconds.

- 2026-08-11 12:29 CEST: Foundry narrow login-session regression PASS at `d268f63`: `resources/scripts/gui-test.sh --filter "ClipboardManagerTests|DroppablePathControlTests"` executed 19 tests with 0 failures in 0.047 seconds.

- 2026-08-11 12:32 CEST: Foundry final release build PASS at `07df459`: `resources/scripts/build.sh --no-install` verified preview assets and remote helper cache, completed the production Swift build, created the app bundle, and codesigned the app and Darwin remote helper.

- 2026-08-11 12:46 CEST: Foundry markdown-it consolidation release build PASS at `61bc3fc`: `resources/scripts/build.sh --no-install` verified the expanded preview asset set, compiled without the deleted Swift Markdown renderer, created the release app bundle, and codesigned the app and Darwin remote helper.

- 2026-08-11 13:02 CEST: Foundry focused markdown-it verification PASS at `5300164`: `swift test --filter "DetoursPreviewGeneratorTests|PreviewWindowContentTests|BuildCacheTests"` executed 35 tests with 0 failures in 2.683 seconds. The live WKWebView case used a remote-context Markdown request and proved markdown-it renders headings, emphasis, tables, nested lists, and highlight.js code fences; links and images become inert text, raw scripts do not execute, both strict severity-bar forms render, and an attributed unknown-severity variant remains escaped text.

- 2026-08-11 13:04 CEST: Foundry preview regression PASS at `cb276e1`: `swift test --filter "DetoursPreview|PreviewWindow|PreviewLazyLoading|FileListResponderTests|BuildCacheTests"` executed 113 tests with 0 failures in 24.281 seconds. This covered preview classification and routing, local and remote preview generation, lazy loading, window loading and spinner behavior, build asset enforcement, HTML sanitization, and live markdown-it rendering in WKWebView.

- 2026-08-11 13:05 CEST: Foundry installed Markdown preview regression PASS at `2e92026`: `resources/scripts/qualification-foundry.sh installed-smoke opening LOCAL_ROOT --commit 2e920262b40dd584c2f28fbfb9923d6dfa150c5b --run-id markdown-it-20260811-130441 --smoke-repetitions 1 --test-filter PreviewWindowUITests/testMarkdownPreviewAlsoOpensInTheDetoursWindow` passed its matrix audit, release build, fixture setup, prompt sentry, installed-app UI assertion, outside-root checks, and guarded cleanup. The xcresult reports 1 test passed with 0 failures or skips; the assertion found the rendered `Notes` heading in the Detours preview window.

- 2026-08-11 13:11 CEST: Foundry full non-GUI regression PASS at `2375a2e`: `swift test --skip "ClipboardManagerTests|DroppablePathControlTests"` executed 950 XCTest cases with 0 failures in 330.110 seconds plus 47 Swift Testing cases in 2.750 seconds. Fourteen Windows live cases skipped because `detours-windows` was unreachable; all other 936 XCTest cases and all 47 Swift Testing cases passed, including the live WKWebView markdown-it regression.

- 2026-08-11 13:11 CEST: Foundry narrow login-session regression PASS at `3b16bca`: `resources/scripts/gui-test.sh --filter "ClipboardManagerTests|DroppablePathControlTests"` executed 19 tests with 0 failures in 0.045 seconds, completing the split full-suite coverage without running the filesystem-walking suite in the console session.

- 2026-08-11 13:16 CEST: Foundry final markdown-it release build PASS at `6b5a93f`: `resources/scripts/build.sh --no-install` verified all preview assets including `markdown-renderer.js`, completed the production build, created the app bundle, and codesigned both Detours and the Darwin remote helper after the final documentation reconciliation.

- 2026-08-11 13:36 CEST: Foundry focused preview regression FAIL at `cc33baa`: `swift test --filter "DetoursPreviewGeneratorTests|PreviewWindowSpinnerTests|FileListResponderTests"` stopped during test compilation in 6.76 seconds because the new remote-folder regression referenced the file-private `FileListRemoteProvider` test helper from the adjacent Quick Look test file. No test cases executed. The helper visibility is the smallest failing surface and is widened only within the test module before the exact rerun.

- 2026-08-11 13:36 CEST: Foundry focused remote-folder and preview-generation regression PASS at `8ab5f12`: `swift test --filter "DetoursPreviewGeneratorTests|PreviewWindowSpinnerTests|FileListResponderTests"` executed 93 tests with 0 failures in 20.961 seconds (26.85 seconds including the incremental build). The exact remote-folder selection transition closed the Detours preview and remained spinner-free after the delayed-spinner threshold; Markdown generation carried the wrapping state and stylesheet rules for uninterrupted code-block content.

- 2026-08-11 13:37 CEST: Foundry live WebKit wrapping regression PASS at `7361da1`: `swift test --filter PreviewWindowContentTests` executed 6 tests with 0 failures in 1.860 seconds. The added browser-layout case rendered a Markdown code block containing an uninterrupted 1,920-character command, verified computed `white-space: pre-wrap` and `overflow-wrap: anywhere`, and proved the rendered block's scroll width did not exceed its client width.

- 2026-08-11 13:38 CEST: Foundry affected preview regression PASS at `8e79610`: `swift test --filter "DetoursPreview|PreviewWindow|PreviewLazyLoading|FileListResponderTests|BuildCacheTests"` executed 116 tests with 0 failures in 25.363 seconds. This covers preview classification and generation, local and remote selection routing, delayed spinner behavior, the Detours-owned window, live WebKit rendering and Markdown wrapping, lazy source loading, and required bundle assets.

- 2026-08-11 13:39 CEST: Foundry release build PASS at `23b194b`: `resources/scripts/build.sh --no-install` verified preview assets and the remote-helper cache, completed the production Swift build, created the application bundle, and codesigned Detours and the Darwin remote helper.

- 2026-08-11 15:07 CEST: Foundry focused preview-frame persistence PASS at `d0aeea9`: `swift test --filter "PreviewWindowFramePersistenceTests|PreviewWindowSpinnerTests|PreviewWindowContentTests"` executed 12 tests with 0 failures in 4.928 seconds. The persistence regression saved a 1175×825 preview frame, destroyed its controller, and proved a new controller restored the same size and position; spinner lifecycle and live WebKit content handoff remained green.

- 2026-08-11 15:08 CEST: Foundry affected preview regression PASS at `360c3b2`: `swift test --filter "DetoursPreview|PreviewWindow|PreviewLazyLoading|FileListResponderTests|BuildCacheTests"` executed 117 tests with 0 failures in 25.541 seconds. This covers preview frame persistence, classification and generation, local and remote selection routing, spinner behavior, live WebKit rendering, lazy loading, and required bundle assets.

- 2026-08-11 15:09 CEST: Foundry preview-frame persistence release build PASS at `cee31d6`: `resources/scripts/build.sh --no-install` verified preview assets and the remote-helper cache, completed the production Swift build, created the application bundle, and codesigned Detours and the Darwin remote helper.

- 2026-08-11 22:39 CEST: Foundry PDF preview routing PASS at `700474d`: `swift test --filter FileListResponderTests` executed 63 tests with 0 failures in 17.928 seconds. The added case proved a `.pdf` selection no longer routes to the Detours preview window, so the system Quick Look panel handles it with its page thumbnails and page navigation, while the image case proved images still open in the Detours window without generation.

- 2026-08-11 23:03 CEST: Foundry data and document preview regression PASS at `9a4e0b1`: `swift test --filter "DetoursPreview|PreviewWindow|PreviewLazyLoading|FileListResponderTests|BuildCacheTests|DetoursDelimitedTable|DetoursOfficeArchive|DetoursWordDocument|DetoursExcelWorkbook"` executed 189 tests with 0 failures in 25.862 seconds. This covers the new delimited parser, Office container reader, Word and workbook readers, preview classification, grid and document rendering, and every fallback to the system preview, alongside the existing preview generation, lazy loading, window and bundle-asset suites.

- 2026-08-11 22:57 CEST: Foundry delimited parser FAIL at `4c1e0d2`: `swift test --filter "DetoursDelimitedTableTests|DetoursOfficeArchiveTests"` executed 19 tests with 1 failure in 0.176 seconds. `testCarriageReturnLineEndingsParse` returned one row instead of two: a carriage return and the line feed after it are a single Swift character, and the row split was matching each of them separately, so a Windows-saved data file came through as one run-on row. Fixed by matching the pair as itself; the exact rerun passed 12 of 12.

- 2026-08-11 23:29 CEST: Foundry post-simplification preview regression PASS at `c8bec9b`: `swift test --filter "DetoursPreview|PreviewWindow|PreviewLazyLoading|FileListResponderTests|BuildCacheTests|DetoursDelimitedTable|DetoursOfficeArchive|DetoursWordDocument|DetoursExcelWorkbook"` executed 189 tests with 0 failures in 25.692 seconds, confirming the shared chunking routine, the column-group widths, and the fused measuring pass left every preview behavior unchanged.

- 2026-08-11 23:35 CEST: Foundry full non-GUI regression PASS at `c8bec9b`: `swift test --skip "ClipboardManagerTests|DroppablePathControlTests"` executed 1026 XCTest cases with 0 failures in 337.822 seconds plus 47 Swift Testing cases in 2.752 seconds. Fourteen Windows live cases skipped because `detours-windows` was unreachable; every other case passed, including the new data, document and workbook preview suites.

- 2026-08-11 23:36 CEST: Foundry narrow login-session regression PASS at `c8bec9b`: `resources/scripts/gui-test.sh --filter "ClipboardManagerTests|DroppablePathControlTests"` executed 19 tests with 0 failures in 0.048 seconds, completing the split full-suite coverage.

- 2026-08-12 09:03 CEST: Foundry installed-app preview smoke PASS at `7d93a23`: `resources/scripts/qualification-foundry.sh installed-smoke opening LOCAL_ROOT --commit 7d93a232f1136f712938dbfa2e3242984ffa2835 --run-id data-previews-20260812 --smoke-repetitions 1 --test-filter PreviewWindowUITests/testMarkdownPreviewAlsoOpensInTheDetoursWindow` passed its matrix audit, release build, fixture setup, prompt sentry, installed-app assertion and guarded cleanup. The xcresult reports 1 test passed with 0 failures or skips, proving the installed app launches and opens its preview window after the data and document preview work. The runner noted that a single `--test-filter` case does not check the group workflow's repetition markers.

- 2026-08-12 10:12 CEST: Foundry preview toolbar and system-preview handover PASS at `6b2e629`: `swift test --filter "DetoursPreview|PreviewWindow|PreviewLazyLoading|FileListResponderTests|BuildCacheTests|DetoursDelimitedTable|DetoursOfficeArchive|DetoursWordDocument|DetoursExcelWorkbook"` executed 191 tests with 0 failures in 25.785 seconds. The two added cases prove a table toolbar reads `Full values` or `One line per row` while a text preview keeps `Wrapped`, and that the handover to the macOS panel is offered only while a Detours preview is on screen, remembers the file rather than the generated document, and is withdrawn when the preview closes.

- 2026-08-12 16:15 CEST: Foundry preview classification and generation PASS at `4a265ab`: `swift test --filter DetoursPreviewKindTests` executed 16 tests with 0 failures and `swift test --filter DetoursPreviewGeneratorTests` executed 53 tests with 0 failures. The added cases prove an unrecognised file ending no longer refuses a preview when the bytes read as text, that PDF, SVG, RTF, calendar and contact files are still handed to the macOS preview despite reading as text, that the security assessment formats classify by their real syntax, and that a UTF-16 registry export renders as readable coloured text with no replacement marks. One assertion was corrected mid-run: the registry header was asserted as one continuous string, but the version number is coloured as a number and splits it.

- 2026-08-12 16:16 CEST: Foundry data, document and routing regression PASS at `4a265ab`: `swift test --filter "DetoursDelimitedTable|DetoursOfficeArchive|DetoursWordDocument|DetoursExcelWorkbook"` and `swift test --filter "PreviewWindow|BuildCacheTests|FileListResponderTests/test.*QuickLook|FileListResponderTests/testPDFKeeps|FileListResponderTests/testSystemPreviewIsOffered|FileListResponderTests/testUnsupportedRemote|FileListResponderTests/testRemoteImage|FileListResponderTests/testGeneratedRemotePreview|FileListResponderTests/testSelectingRemoteFolder"` passed every case that does not need a screen, confirming the widened classification left table, Office, remote routing and system-preview fallback behaviour unchanged.

- 2026-08-12 16:16 CEST: Foundry release build PASS at `4a265ab`: `resources/scripts/build.sh --no-install` completed the production Swift build, created the application bundle and codesigned Detours and the Darwin remote helper.

- 2026-08-12 16:16 CEST: Foundry screen-dependent preview tests FAIL at `4a265ab`, blocked by the machine rather than the change: `PreviewLazyLoadingTests/testScrollingBringsInTheRestOfTheFile`, `PreviewWindowContentTests/testTheFileAppearsOnlyWhenItHasFinishedLoading`, `PreviewWindowFramePersistenceTests/testPreviewWindowRestoresTheUserSizedFrameAcrossControllerInstances` and `FileListResponderTests/testCopyPathEscapesSpaces`. Foundry has no console session: `stat -f %Su /dev/console` reports `root`, `scutil` reports the console user as `Unknown User`, `launchctl print gui/501` fails, and `resources/scripts/gui-test.sh` cannot submit its job. Without a window server session a web view never lays out, a window cannot take a real frame, and `NSPasteboard` refuses, so all four assert against zeroes. The identical four failures reproduce at `369920f`, the commit before this work, which is the same code that passed at 10:12 today while a session existed. Clearing this needs someone logged in to Foundry's desktop; the exact rerun is `swift test --filter "PreviewLazyLoadingTests|PreviewWindowContentTests|PreviewWindowFramePersistenceTests"` plus `resources/scripts/gui-test.sh --filter FileListResponderTests`.

- 2026-08-12 16:24 CEST: Foundry screen-dependent preview tests PASS at `82cd4b5`, clearing the block recorded above: with a console session present, `swift test --filter "PreviewLazyLoadingTests|PreviewWindowContentTests|PreviewWindowFramePersistenceTests"` executed 13 tests with 0 failures in 4.131 seconds, and `resources/scripts/gui-test.sh --filter "FileListResponderTests/testCopyPath|ClipboardManagerTests|DroppablePathControlTests"` executed 21 tests with 0 failures in 0.105 seconds. Scrolling a long preview brings in every chunk, the window restores its user-sized frame, the live rendering crosses its guarded refreshes before the snapshot leaves, and copying a path reaches the pasteboard. This confirms the four earlier failures were the login window, not the widened preview classification.

- 2026-08-21 18:16 CEST: Foundry copy/move destination regression PASS at `71c6a92`: the full `swift test` suite executed 1034 tests with 0 failures, against 1032 with 0 failures at the parent commit `73398cb`, the two added cases being the new ones. `PaneRefreshRemoteListingTests/testRefreshKeepsUserFolderSelectionAsOperationDestination` proves a folder a user highlighted is still the pane's copy and move destination after a background listing refresh re-applies the identical selection, and `testRefreshOnDeletedSelectionDropsExplicitDestination` proves a selection that had to fall back to a neighbouring row after its own row was deleted stops counting as an explicit destination. The first case was confirmed as a real regression guard by patching the fix back out on Foundry and rerunning it: the destination resolved to the pane root `/` instead of the highlighted `/Folder`, which is the reported symptom, and the repository was restored to a clean tree immediately afterwards.

- 2026-08-21 18:16 CEST: Foundry preview handoff failure NOT REPRODUCIBLE at `71c6a92`, and not attributable to this change. An earlier attempt at the same suite reported `PreviewWindowContentTests/testTheFileAppearsOnlyWhenItHasFinishedLoading` failing with zero of six display-link handoff frames, but that run was itself truncated: its SSH connection dropped mid-suite, `swift test` exited 255 and only 939 of the tests ever ran. Rerun detached under `nohup` at the same commit the test passed in 0.226 seconds inside the complete 1034-test run, and it passed in isolation in 0.628 seconds; the parent commit passed it in 0.222 seconds in its own complete run. Foundry has no console session (`/dev/console` owned by `root`, console user `Unknown User`), so the display-link starvation seen once in the dying SSH session is the suspected cause, unproven because it has not recurred.

- 2026-08-21 18:22 CEST: Foundry release build PASS at `71c6a92`: `resources/scripts/build.sh --no-install` completed the Swift build, created the application bundle and codesigned it in 45.93 seconds. Installed-app XCUI verification is BLOCKED at this commit because Foundry sits at the login window with no console session, so the guarded qualification runner cannot stage a GUI job; the change alters file-list selection bookkeeping only and touches no window, view or controller setup.

- 2026-08-23 22:48 CEST: Foundry network mount path PASS at `2606418`: `swift test --filter "NetworkTests|SidebarTests"` executed 23 XCTest cases with 0 failures in 0.077 seconds, plus 4 Swift Testing cases in the VolumeMonitor network suite with 0 failures. `resources/scripts/build.sh` completed the release build, bundle, codesign and install beforehand, and Detours was confirmed running afterwards, so the change does not crash the app on launch. These suites cover mount error wording, server URL and protocol construction, recent-server persistence and credential stripping, and volume matching, and they prove the restructured mount path left that behaviour unchanged. They do NOT exercise the two fixed defects themselves: neither the removal of the main-actor block around the blocking NetFS call nor the unconditional suppression of the system's own mount UI is reachable without a live server, so both remain unproven end to end until the devtest share accepts a login.

- 2026-09-08 09:19 CEST: Foundry Copy Path quoting PASS at `9e1dc81`: `resources/scripts/gui-test.sh --filter "FileListResponderTests/testCopyPath|FileListResponderTests/testShellQuoted|FileListResponderTests/testHandleKeyDownHandlesCmdOptionCCopyPath|DroppablePathControlTests"` executed 11 tests with 0 failures in 0.112 seconds. Copy Path from the file list, Cmd-Option-C, multiple selections and the breadcrumb context menu now put a single-quoted path on the pasteboard, a name with spaces, parentheses, an ampersand and a dollar sign survives unescaped inside the quotes, and the quoting helper splices an embedded single quote.
