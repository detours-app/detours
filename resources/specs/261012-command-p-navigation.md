# Command-P Navigation and Search History

## Meta

- Status: Reviewed
- Branch: feature/command-p-navigation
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
- Typing finds files and folders by name or path, including shortened names whose letters appear in order. Exact names rank ahead of less direct matches; frequent visits break ties.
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
- Entering a path shows that destination or matching immediate children. A trailing separator lists that folder's children. Home and relative paths refer to the current Mac or host, never a different machine.
- With no visited folders, the panel invites typing a name or path. Empty history says "No previous searches"; an unmatched history filter says no previous searches match. An entered path that does not exist shows "Path not found"; any other search without results shows "No matches". A disconnected host retains its existing explicit reconnect action.
- The footer advertises the available keyboard actions. History uses "Esc cancel" and "Return Use search". There is no history button, Tab-completion hint or "Search unavailable" screen.

### Acceptance Criteria

- [ ] **A1** Command-P opens directly into visited folders, with the search field ready for typing and no scope header or filters.
- [ ] **A2** Exact, partial, path and shortened-name matches appear in the order described in Behaviors, and underlines identify their matching characters only in the path.
- [ ] **A3** Identically named destinations remain distinguishable by their paths and remote host names.
- [ ] **A4** Ctrl-R finds and reuses previous searches for the current Mac or host; the first Return shows file matches and keeps the panel open.
- [ ] **A5** Escape from history restores the original text, text selection and selected destination; empty history says "No previous searches" and an unmatched history filter says no previous searches match it.
- [ ] **A6** Twenty distinct searches per Mac or host survive restarting, without remembering blanks, history filters or an unchanged recalled query merely dismissed.
- [ ] **A7** Arrows navigate only the active list, and arriving matches do not displace the destination the user selected.
- [ ] **A8** Cmd-C copies the selected destination's full, unquoted path without changing the query or closing the panel; selected search text copies normally.
- [ ] **A9** Tab never completes a path, while ordinary text editing and keyboard focus remain usable.
- [ ] **A10** Return and Cmd-Return perform their stated file, folder and reveal actions for local and remote destinations.
- [ ] **A11** Entered home, absolute and relative paths resolve on the correct machine and show the destination or its immediate children.
- [ ] **A12** The panel follows the prototype in light and dark appearance, including legible path underlines, list headings and keyboard hints.

### Out of scope

- Finder-style scope switches, file-type filters, command execution and file-content search.
- History buttons, history-management controls, operating-system badges and Tab completion.
- New search roots, new indexes, changes to the visited-folder scoring formula and unrelated provider behavior.
- New failure demonstrations or a generic unavailable-search screen.

---

## Technical

### Approach

The visual and interaction contract is the existing HTML companion. Translate its panel into the native SwiftUI/AppKit implementation; retain the HTML's filename and do not copy HTML into the native app. The scenario controls and explanatory review text outside the panel are not app controls. Keep the current floating-panel position and theme roles from `resources/docs/design-system.md`.

Keep the current search sources and their boundaries: local frecency, current-folder traversal and Spotlight; POSIX remote traversal through the existing helper; Windows traversal under the captured active root. Change matching and ranking within those boundaries, not the roots. Preserve the 150 ms debounce, 50 displayed file results, 12 empty-query results, remote cap of 1,000 and existing traversal budgets and exclusions. Use the existing `DetoursProcess` module for the Foundation-only matcher shared by the app and POSIX helper. Query history has its own store and panel state, separate from `FrecencyStore`.

#### Matching and path entry

`Shared/QuickNavMatcher.swift` defines literal matching with case and accent folding and maps matched folded characters back to original character boundaries. Trim the query for matching and split ordinary queries on whitespace. Rank by exact filename, whole-query filename prefix, every token contained in the filename, every token contained in the full path, then every token's characters appearing in order within the filename. All tokens must match within the chosen tier. Break ties by existing visit score descending, then full path ascending. Host labels do not create matches. Underline all contiguous literal occurrences of each matching token in the displayed path; for shortened-name matches, underline the first left-to-right matching filename characters in its path component. Plain filenames remain unstyled. Preserve composed characters, emoji and original case.

Discovery must supply candidates for these rules, rather than applying them only after an older substring search has excluded candidates. Update `QuickNavView.localMatches`, `SpotlightSearch.search`, `FindOperations.find` and `WindowsFindScripts.find` accordingly. Keep POSIX traversal in the OS find process and apply the shared matcher before counting matches toward its result cap. Windows applies the equivalent folded token and ordered-character rules before its cap. Spotlight predicates cover filename and full-path tokens plus shortened-name candidates; literal query punctuation never becomes wildcard or command syntax. Apply final matching before the existing Spotlight candidate limit. Preserve cancellation, pruning and time limits.

Recognize absolute POSIX paths, local or remote home paths, relative paths beginning with dot separators, Windows drive paths and Windows share paths. Resolve relative paths against the tab location captured when the panel opens. Resolve home paths from `FileManager.homeDirectoryForCurrentUser` locally and the existing connection's recorded home path remotely. `RemoteConnectionRegistry` is an actor, so add an async read-only lookup that returns `RemoteConnectionResources.homePath` only for an already registered connection, never calling `resources(for:create:)`; await it while building the scope in `MainSplitViewController.quickNavScope(for:)` before presenting the panel, and carry it into `QuickNavScope.remote`. Opening the panel must not establish a connection. Use `FileProvider.stat` and `list` for remote path entry and filesystem metadata/listing locally. Without a trailing separator, an exact destination appears as one result; otherwise list immediate children whose names begin with the final typed component, alphabetically. Normalize Windows separators through `WindowsPath`. Do not expand arbitrary environment variables or execute query text.

#### History and selection

Add `src/Navigation/QuickNavHistoryStore.swift`, following the existing application-support persistence pattern. Persist a versioned local history and remote histories keyed by host UUID in `quick-nav-history.json`. Keep twenty entries per context, trim outer whitespace and deduplicate using the same case/accent folding as matching while retaining the latest original spelling. Removed hosts lose their query history; renamed hosts retain it. Prune removed hosts the way `FrecencyStore.pruneUnknownRemoteHosts(knownHostIDs:)` is pruned when the panel opens. Storage failures log through the store's own `Logger`, as `FrecencyStore` does. An unreadable history file is never overwritten: rename it aside with a timestamp suffix, log an error naming both paths, and start a new empty history that records and saves normally. Tests inject isolated storage.

Add `src/Navigation/QuickNavSessionState.swift` for query mode, visible rows, selected identity, whether the user has navigated, history filter and the saved file-search state. File selections use `Location`; history selections use stable query identity. A new query selects its first ranked match and may rerank until the user navigates. After navigation, retain existing row order and append genuinely new rows, updating duplicates in place. A vanished selected location clears selection instead of activating a different row. Keep the display cap without dropping the currently selected visible row to make room for arrivals.

Entering history saves the exact query, UTF-16 field-editor selection, visible row order, selected location and navigation state. Cancel outstanding discovery and ignore its late callbacks using the query generation. History filtering performs no filesystem search. Escape restores the saved rows and field selection, then resumes discovery for that original query without moving its selection. Return uses the chosen history query as a fresh file search. With no selected row, Return does nothing. Dismissal during history saves only the original edited search, never the filter. Record an accepted destination's query once; copying alone does not change history order. Distinguish an unchanged recalled query from an edited one.

#### Native keyboard handling and layout

Route Ctrl-R and Cmd-C through `QuickNavController` only while its panel owns the focused search field. Inspect the native field editor's text selection before Copy: a nonempty selection continues to ordinary text Copy; a collapsed caret and selected file result write that result's underlying `Location.path` to `NSPasteboard.general` as plain text. Do not reuse the pane's shell-quoted Copy Path handler, `subtitle`, file-URL clipboard types or the HTML clipboard API. Ignore Copy interception in history, during composition or with extra modifiers. Restore the field-editor selection after the SwiftUI query update on history cancellation. Remove `autocomplete()` and its Tab interception.

Translate the prototype's 600-point panel, 12-point corner radius, 16-point search padding, 20-point query text, 354-point fixed list area, 58-point file rows and 44-point history rows. File rows have a plain 15-point name, a 12-point path with 18-point line height, the usual file/folder icon and a Return mark on the selected row. Remove the frequency star. Use the existing theme roles and accent, including selected-row text colors. Keep the fixed area across file, history and empty states. Use headings "Frequently visited", "Matches", "Path matches" and "Search history"; history's placeholder is "Search previous queries...". Keep the clear-field control conditional on nonempty text.

The file footer reads arrows navigate, Cmd-C copy path, Ctrl-R search history, Cmd-Return reveal and Esc close, with the selected row's Return action at the right: "Enter folder", "Open file" locally or "Show in pane" remotely. The history footer reads arrows navigate, Esc cancel and Return Use search. The status line reads "N frequently visited folders", "N matches", or "N previous searches" in history; while discovery is still running it reads "N matches so far · Searching…". Successful Copy says "Path copied" and a failed pasteboard write says "Could not copy path", either until the next search or selection update. Remove the scope-header view and the generic `remoteSearchFailed` presentation; preserve genuine provider diagnostics through the app's existing error handling and never substitute a local search for a remote one.

Keep existing local Return behavior. Fix remote Cmd-Return to reveal a folder in its parent rather than entering it, using the existing parent-and-selection path in `MainSplitViewController.revealRemoteLocationInActivePane`. Remote parent handling must use `WindowsPath` for drive/share locations instead of POSIX-only component handling. Preserve the existing explicit reconnect action and no automatic reconnect on opening.

### Approach Validation

- Research and interactive review on 12 October 2026 selected explicit Ctrl-R history instead of hidden Up-at-the-boundary recall. [fzf shell integration](https://junegunn.github.io/fzf/shell-integration/) provides the precedent for selecting a previous query and placing it back into an editable search without immediately activating a result. [Raycast keyboard shortcuts](https://manual.raycast.com/keyboard-shortcuts) document the competing boundary-history behavior that Marco rejected.
- [WAI-ARIA combobox guidance](https://www.w3.org/WAI/ARIA/apg/patterns/combobox/) supports arrows selecting results and retaining ordinary text editing. It informs interaction design; the implementation remains native AppKit/SwiftUI.
- [Zsh quoting guidance](https://zsh.sourceforge.io/Guide/zshguide05.html) explains why quoted home abbreviations can remain literal. [Apple's Go to Folder guidance](https://support.apple.com/en-euro/guide/mac-help/mchlp1236/mac) explicitly supports tilde paths in that particular destination. The chosen general clipboard output is the actual absolute path, rather than relying on the receiving program to expand a tilde or home variable.
- User-feedback research included [Raycast search-reset complaints](https://www.reddit.com/r/raycastapp/comments/1q0nmh7/stop_clearing_the_search_bar_automatically/). These are reports of user experience, not evidence of the current application's exact behavior. Restoring the original input on cancellation addresses that friction.
- The UI and test specialists reviewed the final companion and native code. They identified the native Copy distinction, remote-folder reveal difference and header-dependent UI helpers included below. The prototype is the reviewed design, not evidence that the native feature is implemented.

### Risks

| Risk | Mitigation |
| --- | --- |
| Existing discovery filters exclude path and shortened-name candidates before ranking. | Apply the agreed rules at discovery boundaries and prove candidate coverage in focused local, POSIX and Windows checks. |
| Arriving results change the destination under a numeric selection. | Keep row and selection identity by location and ignore callbacks from an earlier query. |
| The native field editor consumes Copy or Ctrl-R before the panel handles it. | Route only the panel's focused-field actions and exercise actual keys in installed-app checks. |
| Existing UI helpers require the removed header. | Wait for search-field and panel readiness and update every assertion referring to that header. |

### Implementation Plan

- [x] **C1** Add `Shared/QuickNavMatcher.swift` with the decided tiers, folded comparisons and original-character path ranges, exported through the existing shared module.
- [x] **C2** Add `src/Navigation/QuickNavHistoryStore.swift` with per-context persistence, deduplication, twenty-query limits, removed-host pruning and setting aside an unreadable file.
- [x] **C3** Add `src/Navigation/QuickNavSessionState.swift` and wire `QuickNavView` to history transitions, query generations and location-based selection.
- [ ] **C4** Wire the matcher and path-entry rules into frecency candidates, `QuickNavView+LocalMatches.swift`, `SpotlightSearch.swift`, `Server/FindOperations.swift`, `WindowsFindScripts.swift` and existing-connection home-path lookup, preserving source boundaries and limits.
- [ ] **C5** Translate the companion's keyboard contract into `QuickNavController.swift` and `QuickNavView.swift`, including plain absolute-path Copy, field-selection restoration and removal of Tab completion.
- [ ] **C6** Translate the companion's panel and rows into native views, remove the scope header and frequency star, add path-only underlines and the agreed headings, status line and footer, and correct remote-folder Cmd-Return in `MainSplitViewController+Navigation.swift`.
- [ ] **C7** Update Quick Open UI helpers and capture expectations in `Tests/UITests/DetoursUITests/DetoursUITests`, plus the Quick Open section of `resources/docs/USER_GUIDE.md` (regenerating `USER_GUIDE.html` with `node resources/scripts/render-user-guide.mjs`), to match the new field, header absence and shortcuts.

---

## Testing

This section describes implementation verification; no app tests run while creating this spec. Follow `AGENTS.md` and `resources/docs/testing-runbook.md`: source and commits on Spectre, signed builds and every app check on Foundry, one named method per iteration. Record implementation runs in `Tests/TEST_LOG.md`. Native changes use `resources/scripts/build.sh` on Foundry and, after verification, the normal final build/install on Spectre. The signed build and installed-app launch checks are mandatory. Announce the final Spectre relaunch before running it.

Pure checks inject query histories, candidate rows and Copy actions without real preferences or clipboard access. Persistence, real discovery and actual keyboard/pasteboard checks use isolated Foundry fixtures through the established guarded boundaries. Installed cases run individually through `resources/scripts/qualification-foundry.sh installed-smoke opening LOCAL_ROOT` with one repetition, the exact `--test-filter`, the verified commit and a unique run ID. Genuine Ctrl-R and Cmd-C checks use actual keystrokes, not `sendQuickNavCommand` as proof of key handling. The final full-suite confirmation required for shared remote changes needs Marco's explicit approval after all named checks pass.

### Pure and focused provider tests

- [x] **T1** (C1) `QuickNavMatchingTests/testMatchTiersAndPathUnderlineRanges` covers every tier, parent-folder matches, repeated tokens, accents, composed characters, shortened names and literal punctuation; titles remain plain.
- [x] **T2** (C2) `QuickNavHistoryTests/testHistoryKeepsTwentyDeduplicatedQueriesPerContext` covers trimming, folded deduplication, ordering, limits, separate Mac/two-host histories, host rename/removal, isolated persistence round-trip and an unreadable file set aside with a new history saved beside it.
- [x] **T3** (C2, C3) `QuickNavHistoryTests/testHistoryRecordsOnlyUsedOrDismissedEditedSearches` excludes blanks and filters, keeps unchanged recalled dismissal out of recency changes and records accepted destinations once.
- [x] **T4** (C3) `QuickNavHistoryTests/testReturnUsesHistoryQueryWithoutOpeningAResult` covers filtering, arrows, empty/no-match history and Return returning to file matches without navigation.
- [x] **T5** (C3) `QuickNavHistoryTests/testEscapeRestoresDraftAndSelectedResult` covers input, UTF-16 text selection, selected identity, row order and late discovery events during history.
- [x] **T6** (C3) `QuickNavSearchStateTests/testStreamedBatchesPreserveOrderAndSelectedLocation` covers duplicates, stronger late matches, disappearing selection, the display cap and earlier-query callbacks.
- [ ] **T7** (C4) `QuickNavDiscoveryTests/testLocalSourcesSupplyPathAndShortenedNameCandidates` covers traversal and Spotlight candidate predicates with parent-folder, multi-token, accent and shortened-name matches.
- [ ] **T8** (C4) `FindOperationsTests/testFindSuppliesPathAndShortenedNameCandidates` covers POSIX discovery using isolated paths, real find traversal, folded names, punctuation and match-before-cap behavior.
- [ ] **T9** (C4) `WindowsRemoteLiveTests/testFindSuppliesPathAndShortenedNameCandidates` covers the real Windows script's equivalent matching under the captured root, including limits and concurrent listings.
- [ ] **T10** (C4) `QuickNavPathTests/testPathsResolveAndListOnTheirOwnMachine` covers local/remote home, relative paths, exact files/folders, child-prefix lists, missing paths and Windows drive/share separators.
- [ ] **T11** (C5) `QuickNavCopyTests/testCommandCopyPreservesSelectedTextCopy` covers collapsed/selected text, history, missing result, extra modifiers, text composition and the "Path copied"/"Could not copy path" status without writing the real clipboard.
- [ ] **T12** (C5) `QuickNavCopyTests/testCopiedPathIsAbsoluteAndUnquoted` covers home-abbreviated display text, filenames with spaces/quotes, remote POSIX paths and Windows drive/share paths using the underlying location.

### Installed-app tests and visual inspection

- [ ] **T13** (C2, C3, C5, C6, C7) `QuickNavUITests/testControlRUsesQueryAndEscapeRestoresDraft` exercises actual Ctrl-R, filtering, arrows, Return and Escape, panel continuity, restored selection and reopening history.
- [ ] **T14** (C5, C6, C7) `QuickNavUITests/testCommandCCopiesPathAndSelectedSearchText` exercises actual Cmd-C and pastes through the focused app field to prove absolute-path Copy and ordinary selected-text Copy.
- [ ] **T15** (C1, C4, C5, C6, C7) `QuickNavUITests/testPanelHasPathUnderlinesWithoutScopeHeaderOrTabCompletion` proves header absence, Tab leaving the query unchanged and the footer; inspect selected/unselected and local/remote captures in light and dark against the companion.
- [ ] **T16** (C6, C7) `QuickNavCmdEnterUITests/testCmdEnterSelectsSearchedItem` retains local reveal behavior after the panel changes.
- [ ] **T17** (C6, C7) `QuickNavCmdEnterUITests/testEnterVsCmdEnter` covers entering versus revealing folders, extended to POSIX and Windows remote parents.
- [ ] **T18** (C6, C7) `RemoteQuickOpenUITests/testLocalPanelIsReadyWithoutScopeHeader` proves query readiness without a header through the updated shared helper, replacing `testLocalTabScopeHeader` and its `scopeText` helper.
- [ ] **T19** (C1, C2, C3, C4, C5, C6, C7) Obtain Marco's full-suite approval after the named checks pass, run the approved final Foundry confirmation, and complete the signed Spectre install after Foundry evidence is green.

---

## Build Log

- **C1** Added the Foundation-only shared matcher with five tiers, folded token comparisons and UTF-16 path ranges mapped to original graphemes. Foundry signed release build passed at `2aa1fca1`; Linux and universal Mac helpers rebuilt. Filename styling remains the C6 view task.
- **T1** The named matcher test passed on Foundry in 0.003s and in the Linux helper's 22-test process check. The helper's 127 archive and operation checks also passed; no build warnings or errors were reported.
- **C2** Added versioned history storage with twenty folded-distinct queries per Mac/host context, UUID-based host identity and removed-host pruning. Unreadable storage is moved aside before new saves; failed preservation prevents overwriting and logs the storage error. Foundry signed build passed at `d0660ea2`.
- **T2** The named persistence test passed on Foundry in 0.024s with isolated storage, two hosts, rename/removal, a round-trip and unreadable bytes preserved beside a new saved history.
- **T3** The named pure recording test passed on Foundry at `6ddf6856` in 0.002s. Blank searches and history filters are excluded; an unchanged recall is not reordered on dismissal, edited searches are remembered and accepted destinations record once.
- **T4** The named pure history-transition test passed on Foundry at `6ddf6856` in 0.001s, including empty/unmatched history, boundary arrows, repeated history entry and Return recalling without a selected destination.
- **T5** The named pure cancellation test passed on Foundry at `6ddf6856` in 0.002s. It restores the exact draft, composed-character UTF-16 selection, rows, selected location and navigation state, and rejects superseded callbacks.
- **T6** The named streamed-selection test passed on Foundry at `6ddf6856` in 0.011s with duplicates, stronger arrivals, disappearance, the fifty-row cap and old generations.
- **C3** Added panel session state and wired query generations, stable destination selection, history transitions and once-only recording into the native panel. Discovery lives in a view extension to keep the view within the file limit. T3–T6 passed; guarded `QuickNavCmdEnterUITests/testCmdEnterSelectsSearchedItem` passed at `a60a5c30` with isolated test history, a signed build, zero prompts, no skips/runtime warnings and clean teardown. The missing RAR census entry that stopped the first preflight is corrected and its 102-row audit passes.
