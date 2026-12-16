<!-- lint-ignore: max-lines -- one complete user manual feeds the single-page HTML guide and its navigation. -->

# Detours User Guide

Find files, inspect their contents, and work across folders and SSH hosts without leaving your file manager.

This guide covers Detours version 1.18.1, reviewed on 8 December 2026. Shortcuts below are the defaults. Preferences lets you change the main actions.

---

## Interface Overview

Detours shows two file panes side-by-side, each with independent tabs. One pane is always "active" (indicated by the accent-colored tab underline). The active pane receives keyboard input.

![Detours screenshot](assets/screenshot.png)

### Panes

- **Switch pane**: Press `Tab` (without modifiers)
- **Active pane**: Has accent-colored underline on selected tab
- **Inactive pane**: No underline; its selection turns grey

### Tabs

Each pane can have multiple tabs, each showing a different directory:

| Action | Shortcut |
| ------ | -------- |
| New tab | Cmd-T |
| Close tab | Cmd-W |
| Next tab | Ctrl-Tab |
| Previous tab | Ctrl-Shift-Tab |
| Select tab 1-9 | Cmd-1 through Cmd-9 |
| Open folder in new tab | Cmd-Shift-Down |

Tabs can be reordered by dragging, and moved between panes by dragging to the other pane's tab bar.

### Path Bar

Below the tabs, the path bar shows:

- **Back and Forward buttons**: At the right of the breadcrumbs, go back and forward in the tab's history
- **Home button**: Go to home directory
- **iCloud button**: Go to iCloud Drive
- **Path**: Click any segment to navigate; the current folder is shown in a heavier weight

**Path bar tips:**

- Click a segment to navigate there
- Drag a segment to terminal or another app to insert the path
- Right-click a segment to copy its path

### Status Bar

One line at the bottom of each pane (toggle with View menu):

- Host name, for a remote pane
- Item count and selection count
- Size of selected items
- Hidden file count (if any hidden)
- Available disk space
- While a file operation runs, its progress, transfer speed, completion and error states appear at the right end

### Sidebar

The sidebar shows remote hosts, mounted volumes, network shares, and favorite folders:

| Action | How |
| ------ | -------- |
| Navigate to item | Click it |
| Add favorite | Drag folder from file list |
| Reorder favorites | Drag to new position |
| Remove favorite | Right-click → Remove from Favorites |
| Eject volume | Right-click → Eject, or click eject button |
| Add SSH remote host | File → Add Remote Host... (Cmd-K) |
| Connect to network share | File → Connect to Network Share... |
| Toggle sidebar | Cmd-0 |

**Remote hosts:** The sidebar has a dedicated Remote hosts section for SSH targets added in Detours. Selecting a connected host opens that host in the active pane. Unreachable hosts remain visible with a reconnect state.

**Network shares:** The sidebar has a dedicated File servers section showing servers discovered via Bonjour. Servers group their mounted volumes underneath. Offline servers appear dimmed. Use File → Connect to Network Share... with an `smb://` or `nfs://` address to connect manually. Connecting runs in the background, so the window stays usable while the server answers, and a failed attempt shows one message. When a sidebar server asks for a name and password, macOS shows its share picker after the login so you can choose the share to mount.

---

## Navigation

### Keyboard Navigation

| Action | Shortcut |
| ------ | -------- |
| Move selection | Arrow keys |
| Move one page | Page Up/Page Down |
| Extend selection one page | Shift-Page Up/Shift-Page Down |
| Open selected items or focused folder | Enter, Cmd-O, or Cmd-Down |
| Go to parent folder | Cmd-Up |
| Go back | Cmd-Left |
| Go forward | Cmd-Right |
| Type-to-select | Start typing filename |
| Refresh | Cmd-R |

### Quick Open (Cmd-P)

Quick Open follows the active tab:

- Local tabs search the Mac with Spotlight plus Detours' active-pane folder search.
- Remote tabs search the active SSH host by file and folder name through the Detours helper on macOS and Linux, or PowerShell on Windows.
- Disconnected remote tabs show a Reconnect action instead of silently searching the Mac.

1. Press **Cmd-P**. With no query, recent places appear.
2. Type part of a file or folder name, then use the arrow keys to choose a result.
3. Press **Enter** to enter a folder. A local file opens in its default app; a remote file is revealed in its remote parent folder.
4. Press **Cmd-Enter** to reveal a result in its enclosing folder instead of opening it.

Recent places take both frequency and recency into account. Each result shows its filename and path, with matching characters underlined only in the path. Remote results also name their host. Local recent places can include connected remote locations; use a tab on the relevant remote host to search that host.

![Quick Open showing recent folders on the Mac and connected devtest host](assets/quick-open.png)

Press **Ctrl-R** to search previous queries for the Mac or the current remote host. Type to filter them, choose one with the arrows and press Return to use it. The panel stays open so you can choose a destination. Escape cancels history and restores your original text, text selection and selected result; Escape from file results closes the panel. The latest twenty distinct queries are remembered separately for each context, including after restarting Detours.

Press **Cmd-C** with a collapsed caret to copy the selected destination's full, unquoted path. Local paths use the absolute home path rather than `~`; remote paths retain their host format. Selected text copies normally. Copy keeps the query and panel open. Tab moves focus normally and does not complete a path.

**Tip:** Local Quick Open combines Spotlight with a search of the active folder. "Include hidden files in Quick Open" applies to local search; it does not enable hidden folders in remote search.

Remote Quick Open keeps recent places scoped to the active host and searches names case-insensitively. On macOS and Linux helper hosts, it searches the remote home folder and `/opt` first, then the rest of the host with hidden folders, `node_modules`, pseudo filesystems and external mounts left out, and streams results as the helper finds them. On Windows hosts, it searches from the active folder through the PowerShell backend.

![Remote Quick Open results with matching paths and devtest host badges](assets/quick-open-remote.png)

### Selection

| Action | Shortcut |
| ------ | -------- |
| Select item | Click or arrow keys |
| Extend selection | Shift-Up/Down |
| Select all | Cmd-A |
| Clear multi-selection | Click empty space |

Open acts on every selected ordinary file in the order shown. Folders, archives, and disk images in a mixed selection remain untouched. When the selection has no ordinary files, Open keeps the focused item's normal behavior, such as entering a folder, extracting an archive, or mounting a disk image. Opening more than five ordinary files requires confirmation first.

---

## File Operations

### Basic Operations

| Action | Shortcut |
| ------ | -------- |
| Copy | Cmd-C |
| Cut | Cmd-X |
| Paste | Cmd-V |
| Duplicate | Cmd-D |
| Duplicate Structure | Right-click folder → Duplicate Structure... |
| Rename | F2 or Shift-Enter |
| Move to Trash | Cmd-Delete or F8 |
| Delete Immediately | Cmd-Option-Delete |
| New Folder | Cmd-Shift-N or F7 |
| New Text File | Cmd-Option-N |

The File menu and context menu also include New File choices for Text File, Markdown File, and Empty File.

The inline Rename field grows as you type or paste a longer name, up to the visible edge of the Name column.

A new folder or file starts as "Folder" or "Text File", or the next free number when that name is in use. If the name you type is already taken, Detours says so and returns you to the name field; type another name, or press Escape to discard the new item.

**Duplicate Structure** creates a copy of a folder's entire directory hierarchy without copying files. Useful for year-based folder templates (e.g., `Clients/2026/` → `Clients/2027/`). Auto-detects years in folder names and offers to substitute them. Duplicate and Duplicate Structure are local-only.

### Cross-Pane Operations

Move or copy files directly to the other pane:

| Action | Shortcut |
| ------ | -------- |
| Copy to other pane | F5 |
| Move to other pane | F6 |

After the operation, the moved/copied files are automatically selected in the destination pane.

If the destination is a deliberately selected closed folder, a completed F5 copy opens that folder and reveals the copied item. Paste also uses exactly one deliberately selected folder; automatic or multiple-folder selections paste into the directory shown by the tab.

When exactly one file is selected in the destination pane, copy, move and paste use that file's containing folder. This includes files inside expanded folders and selections restored from a session or left by an earlier operation, so successive copies stay in the same folder. With no selection or multiple selected items, the destination is the directory shown by the tab.

Cross-pane copy and move work between local panes, a local pane and a remote pane, and remote panes. Transfers that cross providers are staged through Detours' operation queue with progress and cancellation.

**Symbolic links** follow one rule. Within one machine, a copied link stays a link with the same target, and a moved link is renamed without touching what it points at. Across machines, a selected link travels as the file or folder it points at, under the link's name, and a chain of links is followed to its end. Inside a folder copied across machines, a link pointing within that folder arrives as a link adjusted to the copied counterpart, while a link pointing outside arrives as a copy of what it points at. A link whose target is missing, or one that leads back into a folder already being copied, fails that one item with a message naming the link; the other items still copy, and a moved folder with such a failure stays whole at the source. Trashing a link removes the link and leaves its target in place, on the Mac and on remote hosts.

### Operation Progress

Longer file operations show progress directly in both pane status bars. Progress includes the operation state, item counts, byte counts when available, transfer speed, completion messages, and errors.

Small independent operations such as rename, new file, new folder, move to Trash, and small copies can run while unrelated large operations continue in the background.

An item a running copy is still writing cannot be renamed; Detours refuses with a message to wait for the copy to finish, so a half-written folder is never moved out from under the copy. The system log records which operation holds the path, for the case where the refusal is unexpected.

### Other Actions

| Action | Shortcut |
| ------ | -------- |
| Quick Look preview | Space |
| Get Info | Cmd-I |
| Copy Path | Cmd-Option-C |
| Open local file in Editor | F4 (opens in TextEdit) |
| Reveal in Finder | File menu → Reveal in Finder |
| Show Package Contents | File menu (for .app bundles etc.) |

Copy Path puts the selected paths on the clipboard wrapped in single quotes, one per line, so they paste into a terminal as they are whatever characters the names contain. The path bar's right-click Copy Path does the same for that folder.

On remote selections, Get Info opens a Detours info window with host, path, kind, size, modified date, hidden/readable state, and symlink target when applicable. Reveal in Finder and Share are local-only because Finder and macOS sharing services require local files.

Local Get Info opens Finder's information windows. Detours attempts to close the windows it opened when you quit.

### Open With

Right-click one or more documents, packages or folders and choose Open With. The local submenu lists applications that support every selected item, with a shared default first. Other lets you choose an application even when there are no common choices. Both actions open the complete selection; cancelling the application picker opens nothing.

Application choices show line icons in Detours' current highlight colour, with transparent interiors.

Remote selections offer installed Redmargin, Visual Studio Code, Cursor and Zed editors using their remote opening support. Redmargin receives folders as folders. Other applications use the downloaded-document workflow for remote documents; remote folders require an editor with remote folder support. Ordinary Open continues to enter folders inside Detours.

## Previews (Space)

Select a file and press **Space** to inspect it without opening another app. Supported files appear in a Detours window using the active theme. Press **Up** or **Down** to preview the previous or next file in the listing, and **Space** or **Escape** to close the preview. Switching to another app closes the preview. Switching between Markdown, images and PDFs keeps the preview in the same position and size.

### Text, Markdown and HTML

Text previews include syntax colouring for source code and specialist formats such as nmap output, Nessus reports, certificates and wordlists. Detours can recognise text by its contents rather than its extension, including UTF-16 files such as Windows registry exports.

Markdown and HTML offer **Rendered** and **Source** views. Rendered HTML keeps inline styling and self-contained images, but removes scripts, forms, navigation, external resources and other active content.

![Rendered Markdown in the dark Detours preview](assets/preview-markdown.png)

### Tables and Office documents

CSV, semicolon-separated and tab-separated data appear as tables with column names and row numbers held in place while scrolling.

![Invoice data preview with column headings and readable amounts](assets/preview-data.png)

Excel **.xlsx** previews show the first non-hidden worksheet, or the first sheet when all are hidden. Formula cells use their saved results; the preview does not recalculate formulas or edit the workbook. Word **.docx** previews show text, headings, lists and tables. Pictures and embedded objects are placeholders, and links are plain text. These are reading views, not full Office layouts. Older binary Office formats, presentations, encrypted documents and unsupported files use the system viewer.

### Preview controls and limits

PDFs open at the top of the first page in a native reader with continuous scrolling and zoom. Multipage documents have a thumbnail sidebar. Press **Tab** or click a thumbnail to move to the thumbnails, where **Up** and **Down** turn pages. An accent-coloured outline around the current page shows that the arrow keys turn pages. Press **Tab** or **Shift-Tab**, or click the page, to return to moving through files. Choosing another file does the same. Notes and signatures scale with the page without changing the original file.

![A two-page financial report in the native PDF reader with page thumbnails](assets/preview-pdf.png)

While the preview stays open, Detours keeps up to three recent PDFs ready within a combined 32 MiB source-file limit. Returning to one reuses its prepared pages, including after viewing a text file or image. Changed files reload, and closing the preview clears these retained documents. A first visit still needs to prepare the page.

- **Option-W** or View → Wrap Lines in Preview changes wrapping. In tables, it switches between full values and one-line rows.
- **Option-P** or View → Open in System Preview hands the current file to macOS Quick Look. Moving to another file returns to its usual viewer.
- Images use the Detours window. RTF uses the system viewer.
- Remote previews download before display, with a **100 MB** limit per file. The first download shows a loading window; moving between files keeps the current preview visible until the next one is ready.
- A symbolic link previews its target under the target's name. A folder, or a link to a folder, closes the preview.

## Archives and encryption

### Archives

Create and extract **ZIP, 7Z, TAR.GZ, TAR.BZ2 and TAR.XZ** directly from the file list. Detours also extracts **RAR4 and RAR5**, including solid, password-protected and split archives. RAR is extraction-only; it is not offered in the Archive dialog.

| Action | Shortcut |
| ------ | -------- |
| Archive selected items | Cmd-Shift-A |
| Extract archive | Cmd-Shift-E or double-click |

**Creating archives:**

- Select files/folders, then File > Archive... (or right-click > Archive...)
- Choose a name and one of the five supported formats
- Formats requiring unavailable tools, such as 7z or xz, are shown dimmed
- For ZIP or 7Z, enable **Encrypt with password**, enter a password, then create the archive. TAR formats do not support passwords.
- ZIP passwords may contain up to 80 UTF-8 bytes. 7Z passwords do not have this Detours limit.
- Last-used format is remembered between sessions

**Extracting archives:**

- Select an archive, then File > Extract Here (or right-click > Extract Here, or double-click)
- ZIP, 7Z and RAR archives ask for a password when needed. A confirmed incorrect password opens another prompt and leaves no partial extracted items.
- ZIP passwords longer than 80 UTF-8 bytes remain in the prompt with a validation message and do not start extraction.
- Conflict dialog when extracting over existing items (Skip/Replace/Keep Both)

Archive and Extract Here work locally and on supported remote hosts. Password-protected ZIP and 7Z work locally and through the bundled helper on supported macOS and Linux hosts. Windows remote hosts support password-protected RAR extraction, but not password-protected ZIP or 7Z. Windows can always create and extract unencrypted ZIP through its built-in PowerShell backend. Local formats other than RAR depend on installed tools; macOS and Linux helpers use the bundled archive library. Windows formats other than ZIP depend on installed tools.

### Extracting RAR archives

Open a RAR file by double-clicking it or choosing **Extract Here**. RAR4 and RAR5 support includes ordinary and solid archives, encrypted contents and concealed filenames. Enter the password when asked. RAR passwords do not have the ZIP password length limit.

For split archives, keep every part in the same folder. Detours recognizes numbered names such as `photos.part1.rar`, `photos.part2.rar`, and the older `photos.rar`, `photos.r00`, `photos.r01` scheme. Open any recognized part to extract the complete set. Selecting several parts and choosing Extract Here still extracts the set only once. The limit is **1,024 parts per archive**.

If a part is missing, the message names it when possible and asks you to put every part together. A damaged archive is reported separately from a confirmed wrong password. When encrypted data cannot distinguish a wrong password from damage, the message explains both possibilities; check the password and obtain a complete archive before trying again.

Extraction uses the usual progress, conflict handling and result selection. **Cmd-Z** undoes the extraction. Missing, changed or unsafe parts do not publish a partial result.

No separate RAR tool is needed on your Mac or supported remote macOS/Linux hosts. On a Windows host, install compatible **free [7-Zip](https://www.7-zip.org/download.html)** with its included `7z.dll`; no paid RAR software is needed. If Detours reports that the installation cannot read RAR or safely identify Unix file types, update 7-Zip on that Windows host and try again. The Windows RAR checks passed with 7-Zip 26.02.

### Encryption: which format to choose

**Choose 7Z for stronger encryption on your Mac.** It uses AES-256 and encrypts the archive headers, hiding filenames as well as file contents. Local 7Z operations require an installed 7-Zip command-line tool.

**Local ZIP password protection is not AES-256.** It uses the legacy encryption supplied by macOS's `zip` tool. Do not treat it as equivalent to encrypted 7Z. ZIP archives created by the helper on supported remote macOS and Linux hosts use AES-256 instead; ZIP filenames remain visible. Windows remote hosts support password-protected RAR extraction only.

Local command-line archive tools receive passwords through their terminal prompts, not command-line arguments. Remote helper archives receive passwords through the SSH request and use the bundled archive library. RAR extraction passes passwords directly to the reader, including the installed Windows reader. Passwords are not saved in operation records or included in progress text or diagnostics.

### Share

Share files via AirDrop and other system sharing services:

- File > Share (or right-click > Share)
- AirDrop is listed first for quick access
- Available sharing services depend on the selected file types

### Disk Images

Opening `.dmg`, `.sparsebundle`, `.sparseimage`, or `.iso` files (via Cmd-P, double-click, or Enter) mounts them and navigates the pane to the mounted volume. For encrypted disk images, the pane navigates after the password dialog completes.

Click the eject button beside a mounted disk in the sidebar to eject it. If ejection fails, Detours explains the reported reason and suggests what to try next. When macOS supplies no specific reason, the dialog suggests Disk Utility for more information.

Drag an app onto the mounted image's Applications link to copy it into Applications. Detours uses the link's destination to choose copy or move, so a normal drag from a read-only image leaves the source app on the image untouched.

### Conflict Resolution

When pasting files that already exist at the destination, a dialog offers:

- **Skip**: Don't copy this file
- **Replace**: Overwrite existing file
- **Keep Both**: Rename the new file (adds number suffix)

### Undo and Redo

Most file operations can be undone with **Cmd-Z** and redone with **Cmd-Shift-Z**:

- Undo delete (restores from Trash), copy, move, duplicate, rename, and new folder/file
- Each tab has its own independent undo history
- Edit menu shows the operation name (e.g., "Undo Delete", "Undo Move")
- Delete Immediately cannot be undone

### Delete Immediately

**Cmd-Option-Delete** permanently deletes files without using the Trash. A confirmation dialog appears:

> "filename" will be deleted immediately. You can't undo this action.

Use with caution - this bypasses the Trash completely.

---

## Remote Hosts

Detours can browse supported remote machines directly over SSH without mounting SMB, NFS, sshfs, or a Finder-visible volume.

### Adding a Remote Host

1. Choose File → Add Remote Host... or press Cmd-K.
2. Enter an SSH target such as `build-linux`, `intel-mac`, or `user@example-host`.
3. Confirm the host. Detours connects with the system `/usr/bin/ssh`, using the same SSH config, known-hosts files, and agent as Terminal.

The Add Remote Host sheet suggests entries from `~/.ssh/config`. Adding a host saves it in the Remote hosts section and opens it in the active pane.

![Cmd-K suggests hosts from SSH configuration](assets/add-remote-host.png)

### Supported Remote Hosts

This release supports:

- x86_64 Linux
- Intel macOS (`Darwin x86_64`)
- Windows OpenSSH hosts whose default shell is Windows PowerShell

Apple Silicon macOS hosts, ARM Linux hosts, BSD hosts, embedded sshd targets, and Windows SSH hosts configured with a Unix-style default shell are unsupported.

### Remote Helper

On first connect to a supported macOS or Linux host, Detours installs a small helper:

```text
~/.detours-server/detours-server
```

The helper powers remote listings, file operations, folder sizes, git status, watching, Quick Open search, and transfers. Detours silently redeploys it when the bundled helper changes. Windows hosts use PowerShell over SSH instead and do not receive a helper binary.

### Remote File Workflows

Remote panes support normal Detours workflows:

- Browse folders, tabs, breadcrumbs, and folder expansion
- Copy, cut, paste, F5 copy-to-other-pane, and F6 move-to-other-pane across Mac and remote panes
- Symbolic links: kept as links within one host, carried as what they point at across hosts (see Cross-Pane Operations)
- Move to Trash and Undo restore
- New Folder and New File, with the same taken-name message as local folders
- Rename
- Get Info and Copy Path
- Quick Look, native remote editor opening and downloaded-document editing round trips
- Drag files and folders within a remote host, across remote hosts, and between
  local and remote panes
- Drag remote files out to Finder or other apps
- Archive and Extract Here, with a bundled library on macOS/Linux hosts and tool-dependent formats on Windows
- Git status markers
- Automatic updates after external changes, replaced folders, reconnects, and transient listing failures

Current remote exceptions:

- Duplicate and Duplicate Structure are local-only because those commands still operate on local URL selections.
- Reveal in Finder and Share are local-only because Finder and macOS sharing services need local files. Use drag-out or Open With's downloaded-document workflow when you need a local materialized copy.
- Delete Immediately permanently removes remote items after the same explicit,
  non-recoverable confirmation used for local items.
- Windows remote hosts support password-protected RAR extraction with compatible free 7-Zip installed; password-protected ZIP and 7Z remain unsupported there. Supported macOS and Linux helper hosts support password-protected ZIP, 7Z and RAR without placing passwords in process arguments.
- Helper deployment accepts only x86_64 Linux and Intel macOS. Apple Silicon macOS, ARM Linux, BSD, and embedded sshd remotes are unsupported.

Large transfers use a second SSH channel so listings, git status, Quick Open search, and watch events can continue on the metadata channel. A transfer the host refuses fails with the host's own message and leaves nothing at the destination. Remote git status runs after the directory listing completes; a slow repository should not block the list refresh.

### Remote Operation Results

Detours shows a remote host as connected only once it can answer requests. While it reconnects, the last listing stays visible and is marked as possibly out of date, and the banner names the host. Recovery is bounded: attempts stop after a 60-second deadline from the first failure, and an authentication or compatibility failure stops automatic recovery. "Couldn't reconnect to {host}." means Reconnect is available; reconnecting checks unfinished work and never repeats a change.

Each remote change reports its own per-item result. Confirmed items, skipped items, known failures and unknown items are counted separately, and a confirmed item keeps its own Undo even when another item failed. Cancel asks the host to stop and then reports only what is known: "Cancelled. No files changed." once the files are confirmed untouched, a partial count when some items finished, or "Couldn't confirm whether '{item}' was {action} on {host}." when the outcome is unknown.

Window > Remote Operations lists every saved result independently of the open tabs. Open it to see the host, recorded source and destination, confirmed locations, retained originals and recovery locations, and to use Check Result (status and filesystem reads only) or Restore Original (returns a retained original to a free name). Details stay available after you navigate away, close a tab or complete later work, and Detours never repeats a change to resolve an unfinished one.

When a remote change fails, the dialog names each affected item and shows its recorded failure reason. The same reason remains available in Window > Remote Operations, alongside whether the item was unchanged, partly completed or could not be confirmed.

### Automatic Remote Updates

Remote listings update automatically. On supported macOS and Linux hosts, native notifications normally trigger a refresh after a 100 ms quiet period; a once-per-second check catches missed changes and in-place edits. Network and listing time add to that delay. Reconnects restore watches and reload visible folders, and transient failures retry automatically. Persistent errors use a compact banner above the list. See [Automatic Remote Updates](architecture/remote-vm-browsing.md#automatic-remote-updates) for timing and platform details.

An open remote tab keeps its connection active even when you are not interacting with it. This also applies to tabs restored when Detours starts, so the idle timeout does not silently stop their updates.

### Remote Trash

Remote deletes do not use the Mac Trash. On macOS and Linux hosts, Detours uses `~/.local/share/Trash` for files on that filesystem and a private Trash folder on the file's own volume for other mounted filesystems. If that volume cannot provide writable, private Trash storage, the file stays in place and Detours reports the reason. On Windows hosts, Detours uses a `.detours-trash` folder in the user's profile.

Undo restores items from the recorded host-side Trash location and never overwrites an occupied name. Window > Remote Operations shows that location. Emptying Trash on the remote host removes the files needed by Undo; Detours has no Empty Remote Trash action. The first remote delete shows an explainer, also available from Help → About Remote Trash.

---

## Filter-in-Place

Press `/` or `Cmd-F` to filter the current file list without leaving the directory.

- Case-insensitive substring matching filters in real-time as you type
- Auto-expands folders to reveal matching nested files
- Match count shows visible items (e.g., "12 of 347")
- Escape clears filter text; second press closes the filter bar
- Down arrow moves focus from filter field to file list

---

## Folder Expansion

Folders can be expanded inline to show their contents without navigating into them (like Finder's list view).

### Mouse

- Click the disclosure triangle (▶) to expand/collapse
- **Option-click** to expand/collapse recursively (all nested folders)

### Keyboard

| Action | Shortcut |
| ------ | -------- |
| Expand folder | Right Arrow (when folder selected) |
| Collapse folder | Left Arrow (when expanded folder selected) |
| Move to first child | Right Arrow (when already expanded) |
| Move to parent | Left Arrow (when collapsed or on child item) |
| Expand recursively | Option-Right |
| Collapse recursively | Option-Left |

### Behavior

- Expansion state is preserved per tab
- Expansion state persists across app restarts
- When collapsing a folder, if selection was inside it, selection moves to the folder
- Each pane's tabs have independent expansion states

### Disabling

To disable folder expansion (removes disclosure triangles), open Preferences → General and uncheck "Enable folder expansion".

---

## Git Status Indicators

When viewing a Git repository, a small mark after a file's name shows its git state. Each state has its own shape, so the marks can be told apart without colour:

| Mark | Status |
| ------ | -------- |
| Amber filled circle | Modified (changed since last commit) |
| Green filled rounded square | Staged (added to the index) |
| Grey hollow ring | Untracked (new file, not in git) |
| Red filled diamond | Conflict (merge conflict) |

Clean files have no mark. Hover over a mark to see its state; VoiceOver reads it as part of the file name. Git status indicators work for files inside expanded folders too.

In a local repository, a symbolic link and the file it points to each show their own Git status.

Press Cmd-R after committing changes outside Detours to refresh the marks. Remote refresh also updates marks in expanded folders when file sizes and modification dates have not changed.

### Configuration

Preferences → Git:

- Toggle git status indicators on/off
- A legend of the four marks

---

## Themes and Appearance

Detours uses calm warm-grey surfaces and keeps colour for meaning: the selection, the active pane, git marks, warnings and errors.

### Appearance

Preferences → Appearance offers **System**, **Light** and **Dark**. System follows macOS dark and light mode. The choice applies to the whole app at once, including right-click menus, alerts, Preferences and Quick Look. The menus in the menu bar follow macOS's own light or dark mode.

Earlier versions offered Foolscap, Drafting and a custom theme editor. Those are gone: Foolscap and Drafting open as Light, a custom theme opens as System, and every other preference is kept.

### Accent Colour

Selections, focus rings and the active tab's underline use the accent colour chosen in System Settings → Appearance. With **Multicolor**, Detours uses its own teal, the same teal as its app icon.

### Row Stripes

File lists have no stripes by default. Turn on **Row stripes** in Preferences → Appearance to shade every other file row.

### Dock Icon

Detours uses its teal “d” icon in Finder, Launchpad, Spotlight, the Dock and the app switcher.

### Date Formats

Customize how dates appear in the file list:

- **Current year format**: e.g., "d. MMM H:mm" → "21. Jan 14:30"
- **Other years format**: e.g., "d.M.yy" → "21.1.25"

Uses standard date format patterns (see Apple's date formatting guide).

---

## Preferences

Open with **Cmd-,** (or Detours menu → Preferences)

### General

- **Restore session on launch**: Reopen tabs from last session
- **Show hidden files by default**: New tabs show hidden files
- **Include hidden files in Quick Open**: Local search includes hidden files
- **Enable folder expansion**: Show disclosure triangles
- **Folders on top**: List folders before files whatever the sort column
- **Wrap long lines**: Wrap long lines in Detours text previews

### Appearance

- Appearance: System, Light or Dark
- Font size
- File-list density: Compact, Comfortable, or Spacious
- Row stripes
- Date format customization

### Shortcuts

Customize keyboard shortcuts for 15 actions:

- Quick Look, Open in Editor
- Copy/Move to Other Pane
- New Folder, Delete to Trash, Delete Immediately, Rename
- Open in New Tab
- Toggle Hidden Files
- Quick Open, Filter, Refresh, Toggle Sidebar, Add Remote Host

Click a shortcut field and press your desired key combination. Click the reset button (↺) to restore the default.

### Git

- Enable/disable git status indicators

---

## Working with Files and Panes

### Split Pane Divider

- **Drag** the divider between panes to resize
- **Equal-width indicator**: A brief accent-coloured line on the divider shows the moment the panes are equal width while dragging; it does not move the divider
- **Equalize panes**: Press Ctrl-Cmd-= or choose View → Equalize Panes

### iCloud Drive

- iCloud app folders show friendly names (e.g., "Pages" instead of "com~apple~Pages")
- Navigating into an iCloud app container automatically skips to its Documents subfolder
- iCloud root uses a Finder-like top-level list (Documents, Downloads, app folders, etc.)
- Top-level shared items are split into a dedicated `Shared` folder
- `Shared` shows one combined list for items shared to you and by you
- Shared labels show `Shared by <owner>` or `Shared by me`
- Hidden-files toggle applies to both iCloud root and `Shared` view
- A stray hidden flag left by an interrupted sync is cleared from anything Detours has just duplicated or renamed

### Packages

- .app bundles, .sparsebundle, and other packages open on Enter (not navigate into)
- Use "Show Package Contents" to navigate inside a package

### Hidden Files

- Toggle hidden files for current tab: **Cmd-Shift-.**
- Hidden file count shown in status bar

### Session Persistence

With "Restore session" enabled:

- All tabs restore on launch
- Selection within each tab restores
- Active pane restores
- Folder expansion states restore
- Sidebar visibility restores

### Drag and Drop

- A normal drag moves within one local volume or remote host and copies across
  volumes, remote hosts, or a local/remote boundary
- Hold Option to force a copy or Command to force a cross-boundary move; Option
  takes priority when both are held
- Valid folder and pane-background destinations highlight during the drag;
  hovering never opens folders
- Drag files to Finder to copy
- Drag files to other apps (e.g., attach to email)
- Drop files from Mail attachments (and other apps using file promises) into panes
- Drag folders to sidebar to add as favorites
- Drag path bar segments to terminal to insert path

---

## Keyboard Shortcuts Reference

### Navigation Shortcuts

| Action | Shortcut |
| ------ | -------- |
| Quick Open | Cmd-P |
| Filter in place | / or Cmd-F |
| Move one page | Page Up/Page Down |
| Extend selection one page | Shift-Page Up/Shift-Page Down |
| Go back | Cmd-Left |
| Go forward | Cmd-Right |
| Go to parent | Cmd-Up |
| Refresh | Cmd-R |
| Switch pane | Tab |
| Next tab | Ctrl-Tab |
| Previous tab | Ctrl-Shift-Tab |
| Select tab 1-9 | Cmd-1 through Cmd-9 |
| Add Remote Host | Cmd-K |

### Files

| Action | Shortcut |
| ------ | -------- |
| Open | Enter, Cmd-O, or Cmd-Down |
| Quick Look | Space |
| Open local file in TextEdit | F4 |
| Get Info | Cmd-I |
| Copy Path | Cmd-Option-C |
| Show Package Contents | (menu only) |
| Reveal in Finder | (menu only) |

### Editing

| Action | Shortcut |
| ------ | -------- |
| Cut | Cmd-X |
| Copy | Cmd-C |
| Paste | Cmd-V |
| Duplicate | Cmd-D |
| Rename | F2 or Shift-Enter |
| Move to Trash | Cmd-Delete or F8 |
| Delete Immediately | Cmd-Option-Delete |
| New Folder | Cmd-Shift-N or F7 |
| New Text File | Cmd-Option-N |
| Archive | Cmd-Shift-A |
| Extract Here | Cmd-Shift-E |
| Undo | Cmd-Z |
| Redo | Cmd-Shift-Z |

### Cross-Pane

| Action | Shortcut |
| ------ | -------- |
| Copy to other pane | F5 |
| Move to other pane | F6 |

### Folder Expansion Shortcuts

| Action | Shortcut |
| ------ | -------- |
| Expand folder | Right Arrow |
| Collapse folder | Left Arrow |
| Expand recursively | Option-Right |
| Collapse recursively | Option-Left |

### View

| Action | Shortcut |
| ------ | -------- |
| Toggle hidden files | Cmd-Shift-. |
| Toggle sidebar | Cmd-0 |
| Toggle status bar | (View menu) |
| Wrap lines in preview | Option-W |
| Open in System Preview | Option-P |
| New tab | Cmd-T |
| Close tab | Cmd-W |
| Close window | Cmd-Shift-W |
| Open in new tab | Cmd-Shift-Down |

### App

| Action | Shortcut |
| ------ | -------- |
| Preferences | Cmd-, |
| Quit | Cmd-Q |
| Minimize | Cmd-M |

---

## Requirements

- macOS 14.0 (Sonoma) or later
- Apple Silicon or Intel Mac
