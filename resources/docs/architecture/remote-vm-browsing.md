# Remote VM Browsing

Detours remote panes connect over the system `/usr/bin/ssh` to x86_64 Linux, Intel macOS, and Windows OpenSSH hosts whose default shell is Windows PowerShell. Detours does not mount SMB, NFS, sshfs, or a Finder-visible volume. It browses macOS and Linux through its own helper and uses a PowerShell backend on Windows.

The Linux helper requires x86_64, glibc 2.34 or later and libgcc_s. Detours includes the C++ runtime in the helper. The host tests cover Ubuntu 22.04, Debian 12 and Rocky Linux 9.

Find in Files searches the current folder on the host. The helper streams matches and progress over a separate SSH channel. Windows uses PowerShell. After the initial listing, Detours prepares the PDF reader and its text tables on Linux. The first search waits for them if necessary. Windows receives the reader when a search first needs it. Mac hosts use PDFKit.

## SSH Configuration

Add a host in Detours with a single SSH target, such as `build-linux`, `intel-mac`, or `user@example-host`. The target is the label shown in the sidebar and breadcrumb. Authentication is delegated to OpenSSH and the running SSH agent. Detours does not ask for a display name, password, key path, or private key passphrase.

The Add SSH Server sheet suggests entries from `~/.ssh/config`. Suggestions come from top-level `Host` blocks only. Literal aliases and wildcard host patterns are suggested. `Match` blocks and conditional `Include` files are not used for suggestions. Adding a host immediately connects it in the active pane and persists it under SSH servers for later reconnects.

The actual connection is still made by OpenSSH, so the SSH target may use the directives your terminal SSH already supports, including:

- `HostName`
- `User`
- `Port`
- `IdentityFile`
- `IdentitiesOnly`
- `ProxyJump`
- `ProxyCommand`
- `ForwardAgent`
- `ServerAliveInterval`
- `ServerAliveCountMax`
- `ControlMaster`
- `ControlPath`

Host-key trust uses OpenSSH. Before saving a new host, Detours displays the scanned key's fingerprint and asks the user to confirm it with the server administrator. Only an accepted key is recorded in the user's known-hosts file. Subsequent helper, transfer, and search SSH processes run with `StrictHostKeyChecking=yes`, public-key authentication, and no password prompts. If SSH rejects the target, Detours surfaces that failure instead of prompting for credentials inside the app.

## Remote Workflows

Remote panes are normal Detours panes for the commands that have been routed through provider-backed `Location` values:

- Browse folders, tabs, breadcrumbs, sorting, hidden-file toggling, and folder expansion
- Copy, cut, paste, F5 copy-to-other-pane, and F6 move-to-other-pane between the Mac and remote hosts
- Symbolic links on macOS and Linux hosts: a copy within one host keeps the link with its target text, a move within one host renames the link, and a transfer to another host carries the file or folder the link points at under the link's name. Inside a transferred folder, a link pointing within the folder is recreated relative to its copied counterpart; a link pointing outside becomes a copy of its target. A missing target or a link back into a folder already being copied fails that one item by name and the rest of the transfer continues. Windows hosts keep their existing behaviour.
- Drag files and folders within one remote host, across remote hosts, and in both
  directions between local and remote panes; valid targets highlight without
  opening folders during hover
- Move to Trash
- Undo and Redo for each tab, including files moved to the server Trash
- New Folder and New File
- Rename
- Get Info and Copy Path
- Quick Look, native remote editor opening and downloaded-document editing round trips
- Drag files out to Finder or other apps
- Archive and Extract Here, with a bundled library on macOS/Linux hosts and tool-dependent formats on Windows
- Git status markers
- Automatic listing updates, including recovery from missed notifications, replaced folders, reconnects, and transient listing failures

Current remote exceptions:

- Duplicate and Duplicate Structure are local-only because those commands still operate on local URL selections.
- Reveal in Finder and Share are local-only because Finder and macOS sharing services require local files. Drag-out and Open With's downloaded-document workflow are the supported materialization paths for remote files.
- Delete Immediately permanently removes remote items after the same explicit,
  non-recoverable confirmation used for local items.
- Password-protected ZIP, 7Z and RAR extraction work through the bundled helper on supported macOS and Linux hosts; ZIP and 7Z creation also supports passwords. Windows remote hosts support password-protected RAR extraction with compatible free 7-Zip installed, but not password-protected ZIP or 7Z.
- Helper deployment accepts only x86_64 Linux and Intel macOS. Apple Silicon macOS, ARM Linux, BSD, and embedded sshd remotes are unsupported.

## Connection Readiness and Operation Results

A remote host is shown as connected only after Detours completes the helper or PowerShell handshake and confirms the version, required capabilities, account identity and journal epoch, so the pane waits rather than loading against a host that cannot answer. During reconnection the last listing stays visible and is marked as possibly out of date, and the banner reads "Reconnecting to {host}... Some files may have changed."

Recovery uses one bounded sequence per host: attempts wait 1, 2, 4, 8 and 16 seconds and stop at a 60-second deadline measured from the first failure, including handshake time. An authentication rejection, a changed host key or an incompatible helper stops automatic recovery. When the budget is exhausted, the banner names the host with the reason and offers Reconnect, or Try Again if the tab never loaded; reconnecting establishes readiness and checks unfinished work, and never repeats a file change.

Each change on a server has a result for each item. The status bar shows the current change. Window > Server Activity lists saved results even after the tab closes. Detours counts completed, skipped, failed and unconfirmed items separately. You can undo a completed change even when another item failed.

- **Cancel** asks the host to stop, keeps confirming what already finished, and reports "Cancelled. No files changed." only once the files and any required cleanup are known to be unchanged.
- **Unknown results** read "Couldn’t confirm whether “{item}” was {action}. Check the files before trying again." Server Activity offers Check Result and never repeats the change.
- **Check Result** performs status and read-only filesystem checks. It never copies, renames, trashes or resumes work.
- **Restore Original** returns a retained original to a free name; if the name is already occupied it reports the conflict without overwriting it.
- **A source retained after a move copy** reports "Copied “{item}” but kept the original. Compare both copies before removing either one." rather than a completed move.

At startup, Detours checks unfinished changes once. If a server doesn’t answer, Server Activity shows “Some changes may be unfinished. Select a change and click Check Result.” Detours saves unconfirmed results across tabs and never repeats a change to check its result.

## Automatic Remote Updates

On supported macOS and Linux hosts, the helper watches the pane's root and expanded folders. It also compares directory identity and immediate-child metadata once per second on the remote host, catching in-place edits and missed native notifications without sending unchanged listings across SSH. Replacing a watched folder reattaches its native watch. Two panes watching the same folder keep independent subscriptions, so closing one does not stop updates in the other.

Open remote tabs keep their connection active, including tabs restored from a saved session and tabs waiting to reconnect. They acquire connection ownership before the listing loads and release it when closed or navigated to another host or a local folder. The Unix connection's five-minute idle timeout applies only when no tab, operation, or counted watch keeps it active.

Native events are collected on a 20 ms loop, then watcher-only refreshes wait for a 100 ms quiet period before requesting a listing. A missed event can add about one second before detection. These are scheduling intervals, not an end-to-end guarantee: listing time, network latency, ongoing operations, and continuing changes can add delay.

Files that disappear during enumeration are skipped. If an expanded folder disappears, its parent is refreshed and the stale branch is removed. When a connection returns, loaded tabs for that host restore their watches and reload their visible directories. Transient listing failures retry automatically after 0.5, 1, and 2 seconds; navigation or a successful refresh cancels outstanding retries. Reads may retry while the connection generation is current; a sent file change is never retried automatically. An error that remains appears as a short, single-line banner above the listing, with Try Again available. If the pane's root no longer exists, the banner directs the user to its parent; recreating the watched root can trigger recovery.

Windows uses its separate PowerShell watcher. The helper's one-second metadata check applies only to successfully registered Unix watches. If the host refuses watch allocation, such as when Linux reaches its inotify limit, automatic updates for that directory are unavailable until a watch can be restored. A ten-second client polling implementation exists but is not connected to production watch setup.

On quit, Detours disconnects remote connections asynchronously alongside cleanup of Finder Get Info windows opened through Detours. Cleanup has a shared two-second deadline and does not block the main thread; exceeding the deadline logs an error and allows termination to finish. Finder is not contacted when Detours has no tracked Get Info windows.

## Remote Quick Open

Command-P follows the active tab and never falls back to searching the Mac from a remote tab. On macOS and Linux hosts, Quick Open searches the remote home folder and `/opt` first and then the rest of the host through the helper, and streams results as they arrive. On Windows hosts, it searches from the active folder through PowerShell. Recent places remain scoped to the active host, and a disconnected remote tab shows a Reconnect action.

## Remote Quick Look

On first opening, Quick Look shows its themed Detours preview window while downloading a remote file, with a delayed spinner for transfers that are not immediate. Up and Down select the previous and next file, keeping the current preview visible until the next file is ready. Supported text, Markdown, safely rendered HTML, images, PDFs, delimited tables, Word documents and Excel workbooks use the Detours window. PDFs have a native reader with page thumbnails and zoom. Unsupported types use the system Quick Look panel after download. Switching viewers preserves the preview's position and size. Files over 100 MB are rejected before transfer. A symbolic link previews the file it points at, under that file's name; a link to a folder closes the preview, as selecting a folder does.

## Remote Open With

Open With acts on the complete document or folder selection. Installed Redmargin, Visual Studio Code, Cursor and Zed editors receive native remote URLs without downloading the items. Redmargin receives a folder as a folder. Other applications use the downloaded-document workflow for documents; choosing one for a remote folder shows an explanatory error without downloading or opening it. Cancelling the application picker opens nothing. Ordinary Open still enters folders inside Detours.

## Unix Helper and Windows Backend

On first connect to supported macOS and Linux hosts, Detours installs the helper binary here:

```text
~/.detours-server/detours-server
```

The install writes a temporary file first and then renames it into place. On later connects, Detours compares the bundled helper hash with the installed helper and silently redeploys when the bundled helper is newer or different.

Bundled helper names:

- `detours-server-x86_64-linux` for `Linux x86_64`
- `detours-server-x86_64-darwin` for `Darwin x86_64`; the file is universal arm64/x86_64 so Foundry can verify it natively, but deployment still rejects `Darwin arm64` hosts

Apple Silicon macOS hosts (`Darwin arm64`) are not supported in this release.

Windows hosts do not receive a helper binary. Detours detects Windows automatically and keeps one PowerShell process for browsing and one for changes on each connection, so a long copy does not block browsing. It ends a process after a failed request and starts a new one for the next. A separate PowerShell watcher per folder provides live updates and ends when its connection closes. Detours checks SFTP availability once per connection. A large transfer uses SFTP; a transfer up to 1 MiB uses the bounded PowerShell fallback only when that check reports SFTP unavailable. After a transfer error it is used only for a path that Windows OpenSSH rejects as too long.

## Password-Protected Archives

Mac and Linux servers create and extract password-protected ZIP and 7Z archives. They create ZIP files with AES-256. Before creating a ZIP, Detours and the helper check that the password contains at most 99 printable ASCII characters. Only the older ZIP option on the Mac has an 80-byte limit. Neither limit applies to 7Z or to extraction.

ZIP and 7Z operations use the helper's bundled archive library. Encrypted ZIP archives use AES-256, and encrypted 7Z archives encrypt their headers so filenames are hidden. The password is absent from command-line arguments, environment values, progress frames, and error text. Incorrect passwords return to the Detours password sheet, and failed extraction removes the helper-created temporary output before retrying. This does not claim protection from privileged memory inspection.

RAR extraction is built in on macOS and Linux helper hosts, including password-protected and split archives. Windows hosts do not use the helper and require compatible free 7-Zip with its included `7z.dll` for RAR extraction. Windows supports password-protected RAR extraction, but not password-protected ZIP or 7Z creation or extraction.

## Server Trash

Remote deletes do not use the Mac Trash. On macOS and Linux hosts, files on the home Trash filesystem move into the remote user's FreeDesktop trash location:

```text
~/.local/share/Trash/
```

The trashed file is stored below:

```text
~/.local/share/Trash/files/
```

Its restore metadata is stored below:

```text
~/.local/share/Trash/info/
```

Files on other mounted filesystems use a private Trash on that filesystem: `.Trash/<uid>` beneath a valid shared sticky Trash directory, or `.Trash-<uid>` at the mount root. Both contain `files` and `info` directories. The account's Trash root and its two subdirectories must belong to that account with permissions `0700`. This keeps deletion a same-filesystem move and preserves Undo. An unusable Trash leaves the source in place and reports the reason.

Home Trash metadata records the original absolute path. Volume Trash metadata records a path relative to the mount root. Undo uses the saved operation receipt to restore from the recorded Trash location, then removes the matching `.trashinfo` entry. It never overwrites a name that is already occupied. Window > Server Activity shows the recorded location and any failure reason. Failure dialogs also name the affected item and show that reason.

Windows hosts use a Detours-managed `.detours-trash` folder below the signed-in user's profile. Restore tokens remain inside Detours; Undo moves the item back to its original Windows path.

Detours does not offer an Empty Server Trash action. Review the contents on the remote host before deliberately emptying its trash; doing so removes the items needed by Undo.

## Connection Notes

Unix helper deployment supports x86_64 Linux and x86_64 macOS. Windows OpenSSH hosts are supported separately when their default shell is Windows PowerShell; Detours detects them before Unix helper deployment. Unsupported Unix architectures and Windows hosts with a Unix-style default shell are refused.

Large transfers use a second SSH channel so directory listings, git status, and watch events can continue on the metadata channel. Temporary paths keep incomplete files away from final destinations, and each item of a multi-item copy reports its own confirmed, failed or unknown outcome; an interrupted item is never resent automatically. A transfer the host refuses fails with the host's own message, leaves nothing at the destination, and is not counted as copied.

Remote mutation refreshes reconcile the affected folder in place. Expanded branches, selection, scrolling, keyboard focus, sorting, and active filters stay stable, while a completed transfer into a selected closed folder expands it and reveals the result.

Remote directory listings complete before git status markers arrive. Git status runs asynchronously after the list refresh and the helper gives each git command a five-second timeout, so a slow or wedged repository should not leave a remote tab spinning indefinitely.

With Git indicators enabled, every successful remote listing refresh requests fresh Git status, including unchanged listings and expanded folders. Each directory keeps status only for its immediate children on the same host, so an older parent or sibling result cannot retain a modified marker after that file becomes clean. Cmd-R refreshes these markers after an external commit even when file sizes and modification dates stay unchanged.

After a Git command stops, the helper calls Foundation's `Process.waitUntilExit()` to release its process bookkeeping and output pipe. Polling `isRunning` alone retained those resources on Linux: each repository refresh leaked two handles until the helper reached its open-file limit, causing repeated "Could not refresh" banners. The cleanup preserves the five-second command timeout and one-second termination grace period. It runs only after the child has stopped; it does not force-kill a child that ignores termination. The focused regression and its verification limits are documented in the [testing runbook](../testing/testing-runbook.md#coverage-model).
