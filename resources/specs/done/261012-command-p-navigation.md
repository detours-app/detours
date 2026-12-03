# Command-P Interface and Keyboard Interaction

## Meta

- Status: Implemented
- Branch: feature/command-p-navigation
- Scope: Cmd-P interface and interaction only; retain existing search behavior.
- Prototype: [Command-P](261012-command-p-navigation.proto.html)

---

## Business

### Goal

Make Command-P a fast, keyboard-first way to find destinations, reuse previous searches and copy paths.

### Proposal

Use the reviewed panel design with clearer matches and Ctrl-R search history. Return uses a previous search or opens a destination, Escape cancels or closes, and Cmd-C copies the selected destination's full path.

### Behaviors

- Command-P opens the panel with an empty search field and frequently visited folders. Previous searches appear only after Ctrl-R.
- The active tab determines where searches run. There is no location header, scope switch or file-type filter inside the panel.
- Typing uses the existing local and remote searches, with their current matching, ranking, roots and limits.
- Every file result shows a plain filename and its path beneath it. Matching characters are underlined only in the path, including a matching parent folder or the filename portion of that path.
- Remote results show the host's display name beside the filename. They have no operating-system badge. Local results have no host badge.
- Up and Down navigate the current list and stop at its boundaries. They never change the query or enter history.
- Ctrl-R opens previous searches for the current Mac or remote host with an empty history filter. Typing narrows that list; Return or clicking a query uses it and shows file matches without opening a destination.
- Escape in history returns to the original search text, cursor or text selection, and selected destination. Escape in file results closes the panel. Repeating Ctrl-R while history is open does nothing.
- The latest twenty distinct searches are remembered for the Mac and separately for each remote host, survive reopening and restarting Detours, and remain attached to the host when it is renamed. Blank searches and history-filter text are not remembered.
- A typed or edited search is remembered when used or when the panel closes. Closing an unchanged recalled search does not move it to the top; opening one of its file results does.
- New matches appear as they arrive. Once the user navigates the results, new matches append without moving existing rows or the selected destination. Results from an earlier query do not appear in a newer search.
- Return enters a folder, opens a local file in its usual app, or shows a remote file in its containing folder. Clicking a file result performs the same action. Cmd-Return reveals the selected file or folder in its containing folder.
- Cmd-C copies the selected file result's full path while keeping the panel and query unchanged. Local home paths are copied as absolute paths, without a tilde, a home variable, quotation marks or a host label. Remote paths retain their host's path format. Selected search text copies normally; history leaves normal Copy behavior alone.
- Tab moves focus normally and never fills the search field with a path. Modified editing keys and text composition keep their ordinary behavior.
- Existing path searches retain their current behavior. This interface change adds no path-resolution or folder-listing behavior.
- With no visited folders, the panel invites typing a name or path. Empty history says "No previous searches"; an unmatched history filter says no previous searches match. A search without results shows "No matches". A disconnected host retains its existing explicit reconnect action.
- The footer advertises the available keyboard actions. History uses "Esc cancel" and "Return Use search". There is no history button, Tab-completion hint or "Search unavailable" screen.

### Acceptance Criteria

- [x] **A1** Command-P opens directly into visited folders, with the search field ready for typing and no scope header or filters.
- [x] **A2** Existing searches supply results in their current order, and matching characters are underlined only in the displayed path.
- [x] **A3** Identically named destinations remain distinguishable by their paths and remote host names.
- [x] **A4** Ctrl-R finds and reuses previous searches for the current Mac or host; the first Return shows file matches and keeps the panel open.
- [x] **A5** Escape from history restores the original text, text selection and selected destination; empty history says "No previous searches" and an unmatched history filter says no previous searches match it.
- [x] **A6** Twenty distinct searches per Mac or host survive restarting, without remembering blanks, history filters or an unchanged recalled query merely dismissed.
- [x] **A7** Arrows navigate only the active list, and arriving matches do not displace the destination the user selected.
- [x] **A8** Cmd-C copies the selected destination's full, unquoted path without changing the query or closing the panel; selected search text copies normally.
- [x] **A9** Tab never completes a path, while ordinary text editing and keyboard focus remain usable.
- [x] **A10** Return and Cmd-Return perform their stated file, folder and reveal actions for local and remote destinations.
- [x] **A11** Existing local and remote search scopes, discovery, path behavior and limits remain unchanged.
- [x] **A12** The panel follows the prototype in light and dark appearance, including legible path underlines, list headings and keyboard hints.

### Out of scope

- Finder-style scope switches, file-type filters, command execution and file-content search.
- History buttons, history-management controls, operating-system badges and Tab completion.
- Search-engine work: matching or ranking changes, discovery predicates, remote helper changes, new path resolution, new search roots or indexes, and provider changes.
- New failure demonstrations or a generic unavailable-search screen.
- Open With for multiple documents and folders, including folder-capable apps such as Redmargin, is a separate change after this interface work is on main, as agreed on 12 October 2026.

---

## Technical

### Approach

The visual and interaction contract is the existing HTML companion. Translate its panel into the native SwiftUI/AppKit implementation; retain the HTML's filename and do not copy HTML into the native app. The scenario controls and explanatory review text outside the panel are not app controls. Keep the current floating-panel position and theme roles from `resources/docs/design-system.md`.

Keep existing local frecency, current-folder traversal, Spotlight and remote provider searches unchanged. Preserve their matching, candidate order, roots, debounce, caps, pruning and time budgets. The panel consumes their existing results. Do not change `SpotlightSearch`, local traversal, POSIX find, Windows find, connection resources or path resolution.

#### Path presentation

Use an app-local `QuickNavPathHighlight` helper only to mark characters in a returned result's displayed path. Case/accent-folded literal tokens underline all their occurrences; a token without a literal occurrence may underline its first ordered filename characters. Map ranges back to original grapheme boundaries, preserving composed characters, emoji and original case. Plain filenames remain unstyled. This helper must not discover, exclude or rank results and must not enter the shared helper module.

#### History and selection

Add `src/Navigation/QuickNavHistoryStore.swift`, following the existing application-support persistence pattern. Persist a versioned local history and remote histories keyed by host UUID in `quick-nav-history.json`. Keep twenty entries per context, trim outer whitespace and deduplicate using case/accent folding while retaining the latest original spelling. Removed hosts lose their query history; renamed hosts retain it. Prune removed hosts the way `FrecencyStore.pruneUnknownRemoteHosts(knownHostIDs:)` is pruned when the panel opens. Storage failures log through the store's own `Logger`, as `FrecencyStore` does. An unreadable history file is never overwritten: rename it aside with a timestamp suffix, log an error naming both paths, and start a new empty history that records and saves normally. Tests inject isolated storage.

Add `src/Navigation/QuickNavSessionState.swift` for query mode, visible rows, selected identity, whether the user has navigated, history filter and the saved file-search state. File selections use `Location`; history selections use stable query identity. A new query selects the first result supplied by the existing search; incoming updates retain the existing source order until the user navigates. After navigation, retain existing row order and append genuinely new rows, updating duplicates in place. A vanished selected location clears selection instead of activating a different row. Keep the display cap without dropping the currently selected visible row to make room for arrivals.

Entering history saves the exact query, UTF-16 field-editor selection, visible row order, selected location and navigation state. Cancel outstanding discovery and ignore its late callbacks using the query generation. History filtering performs no filesystem search. Escape restores the saved rows and field selection, then resumes discovery for that original query without moving its selection. Return uses the chosen history query as a fresh file search. With no selected row, Return does nothing. Dismissal during history saves only the original edited search, never the filter. Record an accepted destination's query once; copying alone does not change history order. Distinguish an unchanged recalled query from an edited one.

#### Native keyboard handling and layout

Route Ctrl-R and Cmd-C through `QuickNavController` only while its panel owns the focused search field. Inspect the native field editor's text selection before Copy: a nonempty selection continues to ordinary text Copy; a collapsed caret and selected file result write that result's underlying `Location.path` to `NSPasteboard.general` as plain text. Do not reuse the pane's shell-quoted Copy Path handler, `subtitle`, file-URL clipboard types or the HTML clipboard API. Ignore Copy interception in history, during composition or with extra modifiers. Restore the field-editor selection after the SwiftUI query update on history cancellation. Remove `autocomplete()` and its Tab interception.

Translate the prototype's 600-point panel, 12-point corner radius, 16-point search padding, 20-point query text, 354-point fixed list area, 58-point file rows and 44-point history rows. File rows have a plain 15-point name, a 12-point path with 18-point line height, the usual file/folder icon and a Return mark on the selected row. Remove the frequency star. Use the existing theme roles and accent, including selected-row text colors. Keep the fixed area across file, history and empty states. Use headings "Frequently visited", "Matches", "Path matches" and "Search history"; history's placeholder is "Search previous queries...". Keep the clear-field control conditional on nonempty text.

The file footer reads arrows navigate, Cmd-C copy path, Ctrl-R search history, Cmd-Return reveal and Esc close, with the selected row's Return action at the right: "Enter folder", "Open file" locally or "Show in pane" remotely. The history footer reads arrows navigate, Esc cancel and Return Use search. The status line reads "N frequently visited folders", "N matches", or "N previous searches" in history; while discovery is still running it reads "N matches so far · Searching…". Successful Copy says "Path copied" and a failed pasteboard write says "Could not copy path", either until the next search or selection update. Remove the scope-header view and the generic `remoteSearchFailed` presentation; preserve genuine provider diagnostics through the app's existing error handling and never substitute a local search for a remote one.

Keep existing local Return behavior. Fix remote Cmd-Return to reveal a folder in its parent rather than entering it, using the existing parent-and-selection path in `MainSplitViewController.revealRemoteLocationInActivePane`. Use existing Windows drive-parent handling for returned Windows destinations; do not add share-path support or alter provider path handling. Preserve the existing explicit reconnect action and no automatic reconnect on opening.

### Approach Validation

- Research and interactive review on 12 October 2026 selected explicit Ctrl-R history instead of hidden Up-at-the-boundary recall. [fzf shell integration](https://junegunn.github.io/fzf/shell-integration/) provides the precedent for selecting a previous query and placing it back into an editable search without immediately activating a result. [Raycast keyboard shortcuts](https://manual.raycast.com/keyboard-shortcuts) document the competing boundary-history behavior that Marco rejected.
- [WAI-ARIA combobox guidance](https://www.w3.org/WAI/ARIA/apg/patterns/combobox/) supports arrows selecting results and retaining ordinary text editing. It informs interaction design; the implementation remains native AppKit/SwiftUI.
- [Zsh quoting guidance](https://zsh.sourceforge.io/Guide/zshguide05.html) explains why quoted home abbreviations can remain literal. [Apple's Go to Folder guidance](https://support.apple.com/en-euro/guide/mac-help/mchlp1236/mac) explicitly supports tilde paths in that particular destination. The chosen general clipboard output is the actual absolute path, rather than relying on the receiving program to expand a tilde or home variable.
- User-feedback research included [Raycast search-reset complaints](https://www.reddit.com/r/raycastapp/comments/1q0nmh7/stop_clearing_the_search_bar_automatically/). These are reports of user experience, not evidence of the current application's exact behavior. Restoring the original input on cancellation addresses that friction.
- The UI and test specialists reviewed the final companion and native code. They identified the native Copy distinction, remote-folder reveal difference and header-dependent UI helpers included below. The prototype is the reviewed design, not evidence that the native feature is implemented.

### Risks

| Risk | Mitigation |
| --- | --- |
| Interface changes accidentally alter discovery. | Confirm the existing local, Spotlight, POSIX, Windows and connection-scope sources are unchanged. |
| Arriving results change the destination under a numeric selection. | Keep row and selection identity by location and ignore callbacks from an earlier query. |
| The native field editor consumes Copy or Ctrl-R before the panel handles it. | Route only the panel's focused-field actions and exercise actual keys in installed-app checks. |
| Existing UI helpers require the removed header. | Wait for search-field and panel readiness and update every assertion referring to that header. |

### Implementation Plan

- [x] **C1** Replace the out-of-scope shared matcher with app-local `QuickNavPathHighlight`, used only for displayed-path ranges and history folding.
- [x] **C2** Keep the panel's per-context query-history store and isolated persistence coverage for Ctrl-R.
- [x] **C3** Keep history transitions and location-based selection in `QuickNavSessionState`, removing result matching/ranking so existing source results pass through unchanged.
- [x] **C4** Remove the out-of-scope discovery work and retain existing local traversal, Spotlight, POSIX find, Windows find, connection scope and path behavior.
- [x] **C5** Wire Ctrl-R, plain-path Cmd-C and text-selection restoration through the native controller; remove Tab completion and preserve ordinary editing/composition.
- [x] **C6** Translate the reviewed panel, rows, path-only underlines, headings, status and footer into native views; remove the scope header and frequency star and make remote Cmd-Return reveal the returned item in its existing parent.
- [x] **C7** Update the affected UI helpers, focused interface tests and Quick Open guide; regenerate the HTML guide.

---

## Testing

This section describes implementation verification; no app tests run while creating this spec. Follow `AGENTS.md` and `resources/docs/testing/testing-runbook.md`: source and commits on Spectre, signed builds and every app check on Foundry, one named method per iteration. Record implementation runs in `Tests/TEST_LOG.md`. Native changes use `resources/scripts/build.sh` on Foundry; after verification, deliver the intact signed app to Spectre once without rebuilding. The signed build and installed-app launch checks on Foundry are mandatory. Announce the final Spectre relaunch before running it.

Pure checks inject query histories, candidate rows and Copy actions without real preferences or clipboard access. Persistence, real discovery and actual keyboard/pasteboard checks use isolated Foundry fixtures through the established guarded boundaries. Installed cases run individually through `resources/scripts/qualification-foundry.sh installed-smoke opening LOCAL_ROOT` with one repetition, the exact `--test-filter`, the verified commit and a unique run ID. Genuine Ctrl-R and Cmd-C checks use actual keystrokes, not `sendQuickNavCommand` as proof of key handling. There are no shared remote or provider changes and no full-suite campaign in this interface spec.

### Pure checks and unchanged search sources

- [x] **T1** (C1) `QuickNavHighlightTests/testPathUnderlineRangesPreserveOriginalCharacters` covers literal/repeated tokens, parent paths, accents, composed characters, emoji, ordered filename characters and punctuation without discovering or ranking results.
- [x] **T2** (C2) `QuickNavHistoryTests/testHistoryKeepsTwentyDeduplicatedQueriesPerContext` covers trimming, deduplication, context separation, limits, rename/removal, persistence and preserving unreadable storage.
- [x] **T3** (C2, C3) `QuickNavHistoryTests/testHistoryRecordsOnlyUsedOrDismissedEditedSearches` excludes blanks/filters, leaves unchanged recalled dismissal out of recency changes and records acceptance once.
- [x] **T4** (C3) `QuickNavHistoryTests/testReturnUsesHistoryQueryWithoutOpeningAResult` covers filtering, boundaries, empty/unmatched history and recall without navigation.
- [x] **T5** (C3) `QuickNavHistoryTests/testEscapeRestoresDraftAndSelectedResult` covers the draft, UTF-16 selection, row order, selected identity and stale discovery.
- [x] **T6** (C3) `QuickNavSearchStateTests/testStreamedBatchesPreserveOrderAndSelectedLocation` proves source order passes through, duplicate updates do not move selection, arrivals append after navigation, and stale queries or vanished selections do not activate another row.
- [x] **T7** (C4) Compare local traversal and Spotlight sources with the reviewed baseline and confirm no discovery changes remain.
- [x] **T8** (C4) Compare POSIX find sources with the reviewed baseline and confirm no helper changes remain.
- [x] **T9** (C4) Compare Windows find sources with the reviewed baseline and confirm no script changes remain.
- [x] **T10** (C4) Compare the connection registry and existing scope-building code with the reviewed baseline and confirm no new connection or path-resolution work remains.
- [x] **T11** (C5) `QuickNavCopyTests/testCommandCopyPreservesSelectedTextCopy` covers native editing/composition guards, history, missing results and Copy status using an injected writer.
- [x] **T12** (C5) `QuickNavCopyTests/testCopiedPathIsAbsoluteAndUnquoted` covers displayed home abbreviations, spaces/quotes and returned remote paths using the underlying location.

### Installed-app tests and visual inspection

- [x] **T13** (C2, C3, C5, C6, C7) `QuickNavUITests/testControlRUsesQueryAndEscapeRestoresDraft` exercises actual Ctrl-R, filtering, arrows, Return and Escape, panel continuity, restored selection and reopening history.
- [x] **T14** (C5, C6, C7) `QuickNavUITests/testCommandCCopiesPathAndSelectedSearchText` exercises actual Cmd-C and pastes through the focused app field to prove absolute-path Copy and ordinary selected-text Copy.
- [x] **T15** (C1, C5, C6, C7) `QuickNavUITests/testPanelHasPathUnderlinesWithoutScopeHeaderOrTabCompletion` proves header absence, Tab leaving the query unchanged and the footer; inspect selected/unselected and local/remote captures in light and dark against the companion.
- [x] **T16** (C6, C7) `QuickNavCmdEnterUITests/testCmdEnterSelectsSearchedItem` retains local reveal behavior after the panel changes.
- [x] **T17** (C6, C7) `QuickNavCmdEnterUITests/testEnterVsCmdEnter` covers entering versus revealing returned folders without changing remote search or provider behavior.
- [x] **T18** (C6, C7) `RemoteQuickOpenUITests/testLocalPanelIsReadyWithoutScopeHeader` proves query readiness without a header through the updated shared helper, replacing `testLocalTabScopeHeader` and its `scopeText` helper.
- [x] **T19** (C1, C2, C3, C4, C5, C6, C7) Complete the signed Spectre install after the named Foundry checks and visual inspection are green; no full-suite campaign is included.
- [x] **T20** (C5, C7) `QuickNavUITests/testArrowKeysMoveSelectedResult` uses native Up and Down keys and asserts the selected destination changes and returns without changing the query.

---

## Build Log

- **Completion checks, 2026-10-12** All C1–C7, T1–T19 and A1–A12 boxes are complete. The implemented-spec census passes its 102-row audit and SwiftLint is green. Foundry's task-created scripts, logs, prototype staging and exported captures were removed by literal path; the final scratch inventory is empty. Original qualification evidence remains in its run roots.

- **T19** Spectre at `2d9ee854`: PASS: normal build compiled in 80.11s, reused unchanged helpers, created and signed the bundle, installed to Applications and relaunched Detours. Installed signature verification passed. Delivery followed all named Foundry checks and four native capture inspections. No Spectre runtime tests or fixtures ran.

- **T20 / A7, 2026-10-15** Foundry at `fe2c52df`: one installed pass, zero failures/skips/runtime warnings; native Down selects another destination and Up restores the original. Inspected the capture showing FolderB selected beneath FolderA. Signed build, zero-prompt sentries and cleanup passed. The final Spectre install compiled in 63.91s, passed signature and executable-identity checks and relaunched Detours. Earlier process-posted arrow checks did not reach the panel and provide no verification evidence. Evidence: `command-p-arrows-native-261015` and `Tests/TEST_LOG.md`.

- **C6 / C7 / A1–A12, 2026-10-12** The six named installed-app cases passed individually on Foundry, with zero prompts, skips or runtime warnings and clean teardown. Four native light/dark local/remote captures were inspected against the companion. The generated guide passed freshness/link/image validation and desktop/narrow browser inspection. Search-engine and connection sources remain byte-identical to `22c07f32`; navigation changes only the existing returned-item reveal action. Qualification census now includes this spec and its UI checks; the 102-row audit passes. Open With for multiple documents and folders was held for the [separate Open With spec](261012-open-with-selection.md), now completed.

- **T18** Foundry at `d61fc300`: PASS: RemoteQuickOpenUITests/testLocalPanelIsReadyWithoutScopeHeader, one installed test, zero failures/skips/runtime warnings. The shared helper waits for the search field, typing works without clicking it, and the panel stays header-free. Zero-prompt sentries and cleanup passed. Evidence: command-p-ready-ui-261012.

- **T17** Foundry at `d61fc300`: PASS: QuickNavCmdEnterUITests/testEnterVsCmdEnter, one installed test, zero failures/skips/runtime warnings. Local Enter versus reveal passed; actual remote Cmd-Return stayed in the parent with FolderB selected, and Return entered FolderB. Zero-prompt sentries and cleanup passed. Evidence: command-p-folder-ui-261012.

- **T16** Foundry at `d61fc300`: PASS: QuickNavCmdEnterUITests/testCmdEnterSelectsSearchedItem, one installed test, zero failures/skips/runtime warnings, 10.852s result interval. Cmd-Return reveals the searched local file in its parent and selects that exact item. Zero-prompt sentries and cleanup passed. Evidence: command-p-reveal-ui-261012.

- **T15** Foundry at `d61fc300`: PASS: one installed test, zero failures/skips/runtime warnings, 28.001s result interval; zero-prompt sentries and cleanup passed. Inspected all four native captures against the companion: selected/unselected rows, plain filenames, path-only underlines including parent components, local/remote icons, host badges, headings and footer fit in light/dark. The selected-icon contrast defect is fixed. Evidence: command-p-layout-ui-261012b.

- **T15 corrected installed** Foundry at `d61fc300`: PASS: QuickNavUITests/testPanelHasPathUnderlinesWithoutScopeHeaderOrTabCompletion, one installed test, zero failures/skips/runtime warnings. Signed build passed in 49.72s, all local/remote light/dark assertions passed; corrected-icon captures await inspection. Evidence: command-p-layout-ui-261012b.

- **T15 installed** Foundry at `b2f69a2d`: PASS: QuickNavUITests/testPanelHasPathUnderlinesWithoutScopeHeaderOrTabCompletion, one installed test, zero failures/skips/runtime warnings. Local/remote light/dark, header absence, path rows, host badges, footer and unchanged query after Tab passed. Visual capture inspection follows. Evidence: command-p-layout-ui-261012.

- **T14** Foundry at `b2f69a2d`: PASS: QuickNavUITests/testCommandCCopiesPathAndSelectedSearchText, one installed test, zero failures/skips/runtime warnings, 18.569s result interval. Actual Cmd-C and Paste prove an absolute unquoted path, unchanged query/panel and ordinary selected-text Copy in files and history. Zero-prompt sentries and cleanup passed. Evidence: command-p-copy-ui-261012.

- **T13** Foundry at `b2f69a2d`: PASS: QuickNavUITests/testControlRUsesQueryAndEscapeRestoresDraft, one installed test, zero failures/skips/runtime warnings, 25.578s result interval. Actual Ctrl-R recall, filtering, boundaries, repeated Ctrl-R, draft and native text selection, destination selection, single-key replacement and restart persistence passed. Zero-prompt sentries and cleanup passed. Evidence: command-p-history-ui-261012e.

- **C6 build** Foundry at `43ec0895`: PASS: signed Foundry app compiled in 74.76s; QuickNavCopyTests/testCommandCopyPreservesSelectedTextCopy passed, one test, zero failures, 0.001s. The old row-icon initializer was corrected and test compilation is green. Guide generation and desktop/narrow browser inspection passed.

- **T12** Foundry at `92f6ac50`: PASS: QuickNavCopyTests/testCopiedPathIsAbsoluteAndUnquoted, one test, zero failures, 0.001s. Displayed home abbreviation, spaces, quotation marks and returned POSIX/Windows locations copy their underlying paths unchanged.

- **T11** Foundry at `92f6ac50`: PASS: QuickNavCopyTests/testCommandCopyPreservesSelectedTextCopy, one test, zero failures, 0.001s. Native editing guards, history, missing selection and Copy status passed. Signed release build compiled in 63.40s.

- **C3 / C4 / T7–T10 / A7 / A11** At `708c9656`, the revised state checks pass and the baseline comparison against `22c07f32` is empty for Shared, Server, local traversal, Spotlight, Windows find, the connection registry and navigation scope building. The panel does no matching or ranking.

- **T6** Foundry at `708c9656`: PASS: QuickNavSearchStateTests/testStreamedBatchesPreserveOrderAndSelectedLocation, one test, zero failures, 0.005s. Existing source order, duplicate updates, appended arrivals, selected-row retention, vanished selection and stale-query rejection passed.

- **T5** Foundry at `708c9656`: PASS: QuickNavHistoryTests/testEscapeRestoresDraftAndSelectedResult, one test, zero failures, 0.001s. Exact draft, UTF-16 selection, row order, selected destination and stale-callback guards passed.

- **T3** Foundry at `708c9656`: PASS: QuickNavHistoryTests/testHistoryRecordsOnlyUsedOrDismissedEditedSearches, one test, zero failures, 0.001s. Edited dismissal and acceptance record once; blanks and history filters remain excluded.

- **T4** Foundry at `708c9656`: PASS: QuickNavHistoryTests/testReturnUsesHistoryQueryWithoutOpeningAResult, one test, zero failures, 0.001s. History filtering, boundaries, repeated entry and recall without navigation passed.

- **C1 / T1** Display-only path highlights passed on Foundry at `708c9656`, one test in 0.002s; the signed build compiled in 60.77s using unchanged cached helpers.

- **Scope correction** Marco directed this work to remain a Cmd-P interface change on 12 October 2026. Matching, ranking, discovery, helper and path-resolution changes are excluded. Earlier shared-matcher work is being removed; the query-history and panel-state checks below establish the interface support already verified.
- **C2 / T2** History persistence passed on Foundry at `d0660ea2` in 0.024s with isolated storage, two host contexts, limits, rename/removal, a round-trip and unreadable bytes preserved beside a new history.
- **T3–T6** The earlier history and selection checks passed at `6ddf6856`; rerun the revised checks after removing result matching/ranking.
- **Launch proof** The installed reveal check passed at `a60a5c30` with a signed build, isolated history, zero prompts, no skips/runtime warnings and clean teardown. Final interface changes require their own installed checks.
- **Qualification census** Added the missing completed RAR spec to the required source census after it stopped preflight; the 102-row audit passes.
