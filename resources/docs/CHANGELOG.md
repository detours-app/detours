# Changelog

## 1.23.3 - 2027-01-01

### Fixes

- When you open a server file on your Mac, the app shows the file's real name. "Annual report.pdf" used to appear as "Annual-report.pdf".

## 1.23.2 - 2026-12-31

### Improvements

- **One name for each thing** - Detours says server, preview and Try Again everywhere, where it also used to say remote, Quick Look and Retry.
- If a file has changed on the server while you edited it, the question explains what each answer does. Keep Remote is now called Keep Server Copy.
- The user guide starts with the keyboard, and the menu command follows in brackets.

### Fixes

- When Detours can't check for updates or install one, it says why and what you can do. It used to say "Update Error!" with a Cancel Update button.
- Sizes and dates in the file list are no longer cut off when you choose a larger font.

## 1.23.1 - 2026-12-31

### Improvements

- **New user guide** - It is shorter, starts with a first copy and shows the menu command for each task. You open it with Help > Detours User Guide.

### Fixes

- The button beside an SSH server looked like Eject but removed the server from the sidebar. It now shows a minus sign, and the menu says Remove from Sidebar.
- The shortcut settings say correctly that Delete restores the original shortcut.

## 1.23.0 - 2026-12-31

### Improvements

- **One window for network shares** - You sign in, choose a share and see any problem in the same Detours window. The separate macOS window for choosing a share no longer appears. A server with a single share opens it directly.
- If a share is already connected, Detours opens it and shows no error.

## 1.22.1 - 2026-12-30

### Improvements

- The introduction on GitHub shows the current app, with a clip of twelve things it does.

## 1.22.0 - 2026-12-30

### Features

- **Updates inside Detours** - On its second start, Detours asks whether it may look for new versions once a day. It shows what changed and installs a new version when you agree. You can also choose Check for Updates in the Detours menu, or let new versions install when you quit.

### Improvements

- If you quit while files are being copied, Detours asks. It can finish and then quit, stop and quit, or stay open.

### Fixes

- Stopping the copy of a folder takes effect at once. Detours used to go on through all remaining files before it stopped.
- Quitting during a copy no longer leaves a hidden, half-finished folder in the target.
- The time left is right again when you copy a folder with many small files. Detours used to show hours for a copy of one minute.

## 1.21.1 - 2026-12-30

### Fixes

- The preview no longer goes blank for a moment when you step through files on a server with the arrow keys. The last file stays in view until the next one is ready, for up to half a second.

## 1.21.0 - 2026-12-30

### Features

- **7Z without another app** - Detours now includes 7-Zip. You can create and open 7Z archives, with a password too, and TAR.XZ archives without installing anything.
- **Choose how a ZIP is protected** - Strong protection opens on a Mac and with apps such as 7-Zip. The older kind works on older systems, but the password is easy to crack. Detours remembers your choice.

### Improvements

- Messages say what happened, to which file and what to do next. Error codes and internal program text no longer appear.
- If Detours cannot tell whether a change on a server was made, it asks you to check the files before you try again.
- Menus and settings use plainer names. Server Operations is now Server Activity, and Restore session on launch is now Reopen tabs when Detours starts.

### Fixes

- If a network share has no Trash, Detours now explains why it cannot undo a copy.

## 1.20.1 - 2026-12-30

### Improvements

- Windows servers respond much faster. A rename or a small copy took six to seven seconds and now takes less than one. You can keep browsing the server during a long copy.
- During a long copy to, from or on a server, the status bar shows the file name, the size copied so far, a progress bar and a Cancel button.
- Copying a single file to or from a server keeps its modification date.
- You can open, preview and rename files on a Windows server when their path is longer than 260 characters.
- Get Info and Quick Open tell you when they could not read every folder on a Windows server.
- If the preview cannot show a file, it gives the reason inside its window, and you can go on with the arrow keys.
- The path bar always shows the name of the current folder.

### Fixes

- Cmd-Z during a running change now waits for that change and undoes it. It used to undo the change before it.
- A backslash in a new name no longer moves the file into another folder on a Windows server. Detours explains which names Windows does not allow and lets you correct them.
- When you cancel a copy to a server, Detours removes the partial file and tells you that nothing was changed.
- You can move read-only files on a Windows server to the Trash, and change only the capital letters of a name.
- Detours says why it cannot open a folder, file or archive on a Windows server, for example because another program is using the file. It used to show internal error text.
- Expanding a folder that you may not read now tells you so. It used to look empty.
- On Linux and Mac servers, you can undo a rename even if you moved the file to the Trash and back in between.
- After a crash, Detours closes its old server connections the next time it starts.
- If a network share refuses your new password, the login window explains that macOS may still be sending the old one.

## 1.20.0 - 2026-12-30

### Features

- **Find in Files searches as you type** - Matches appear after two characters. Press Down to move into the list and Space to read a document beside it, with the phrase highlighted. Return opens the document, on a server too, and Cmd-Return shows it in its folder.
- **Find text in a preview** - Press Cmd-F while a PDF, Word document, spreadsheet, web page or text file is open in the preview. Use Cmd-G and Shift-Cmd-G to move between matches, or Shift-Cmd-F to search the whole folder for the same words.

### Improvements

- The sidebar headings are now SSH servers and Network shares instead of Remote hosts and File servers. You log in to an SSH server, and Detours works on it directly. A network share is a folder on another computer that macOS mounts like a disk. Menus and dialogs use the same names.
- You can redo a copy, move, rename, duplicate or new item after undoing it, on the Mac and on servers. Redo used to work only for files you had moved to the Trash.
- When an item already exists, press Escape or choose Stop to end the operation. You keep the files Detours has already copied.
- Press Cmd-Delete or F8 to move files to the Trash. Delete on its own no longer does it.
- You can enter the address of a network share without `smb://`. Recent Shares lists only addresses that worked.
- If macOS does not let Detours look for servers on your network, the sidebar tells you. Click the message to open Privacy & Security in System Settings.
- The preview tells you when a file is empty or damaged, and you can go on to the next file with the arrow keys.
- You can close messages and dialogs with Escape, and the cursor starts in the field you need first.
- Archive and Extract Here are now in the right-click menu on servers.
- About Detours says why the app exists and links to the project.

### Fixes

- You can connect to a network share with a username and password again. Detours used to drop what you typed without a word. If the password is wrong, it now tells you and lets you try again.
- Detours now saves the password for a network share when you ask it to, which never worked before. It asks for Touch ID or your Mac password each time it uses a saved one.
- You can switch to another app while renaming a file and come back to it. When a name is not allowed, Detours says why and lets you correct it.
- Detours could show the files of the wrong account when your SSH configuration had two entries for the same computer with different keys.
- You can correct the name of an SSH server after a failed attempt. The message explains the problem in plain words.
- If Detours cannot open a server, the pane gives the reason. It used to load forever.
- Choosing the same dialog twice from the menu no longer leaves you with a dialog you cannot close.
- Detours explains what is wrong with damaged archives and disk images, broken links and files you may not read. It used to ignore a damaged disk image.
- Ejecting a disk no longer closes the folder of another disk with a similar name.
- After you go back from a disk image, the image is selected again.
- The result of an operation leaves the status bar when you select something or open another folder, so you can see the item count again. After a change on a server, it used to stay.

## 1.19.1 - 2026-12-29

### Fixes

- Back and Forward now follow the folders you visit on a server, including folders opened from Quick Open and Find in Files. When you go back to a parent folder, Detours selects the folder or symbolic link you opened.
- Quick Open and Find in Files now open below the top edge of shorter windows, so the menu bar no longer covers the search field.

## 1.19.0 - 2026-12-29

### Features

- **Find in Files** - Press Cmd-Shift-F to search inside text files, PDFs, Word documents, Excel workbooks and PowerPoint presentations. You can also start from Quick Open or right-click a folder. Detours shows the first match in each file and how many times the phrase appears. On a server, the search runs there without downloading the files to your Mac.

### Fixes

- You can open folders on older Linux servers again, including Ubuntu 22.04, Debian 12 and Rocky Linux 9. The previous version required newer system libraries than these servers provide.

## 1.18.11 - 2026-12-29

### Improvements

- Git marks keep their colour on a selected row. They used to turn white, so you could not tell a changed file from a new or staged one by colour.

## 1.18.10 - 2026-12-29

### Fixes

- The preview in Settings > Appearance shows folders in the same colour as the file list. It used to show the blue macOS folders.

## 1.18.9 - 2026-12-29

### Fixes

- When you save a server file in a Mac editor, the file stays selected in Detours. The selection could jump to the file below it.

## 1.18.8 - 2026-12-29

### Fixes

- After you copy a folder structure, the status bar now reports that copy. It used to repeat the message of the operation before it, such as "Trashed 1 item".
- The filter's counter includes the contents of open folders in the total. It could show more matches than items, such as "4 of 3".

## 1.18.7 - 2026-12-28

### Fixes

- You can create and open encrypted 7Z archives again with the current version of 7-Zip. Detours used to wait ten seconds and give up.
- When a connection drops during a copy to a server, Detours now says that the transfer stopped before the whole file arrived. The message used to end with an internal code word.
- Clicking a folder in a server's path bar now updates the name on the tab.
- After you drag a tab to the other pane, that pane becomes active. The keyboard and the highlight used to end up on different sides.

## 1.18.6 - 2026-12-23

### Fixes

- F5, F6 and Paste now use the selected folder even when you just created it or Detours restored the selection.
- New File and New Folder follow the same rule. With several items selected, all five commands use the open folder.

## 1.18.5 - 2026-12-20

### Keyboard shortcuts

- In the file list, press Option-Left for the previous tab or Option-Right for the next tab in the active pane. Ctrl-Shift-Tab and Ctrl-Tab still work.
- To expand a folder and all its subfolders, press Shift-Option-Right. To collapse them, press Shift-Option-Left.

## 1.18.4 - 2026-12-17

### Fixes

- Ejecting a file server unmounts every share the sidebar lists under it. Before, a share whose host name carried an underscore suffix, such as vancouver_smb, stayed mounted.

## 1.18.3 - 2026-12-16

### Fixes

- Switching to another app closes the preview, both the Detours preview window and the macOS Quick Look panel. It no longer floats over the other app, and a preview still being prepared does not appear later.
- In a multipage PDF, Tab or a click on a thumbnail lets Up and Down turn pages instead of moving to the next file. An accent outline marks the current page while they do. Tab, Shift-Tab, a click on the page or choosing another file returns to moving through files.

## 1.18.2 - 2026-12-15

### Fixes

- The path bar settles cleanly when a tab switches to or from a remote host, without a brief layout conflict.
- The status bar settles cleanly when an operation's progress disappears, without a brief layout conflict.
- Copy and move to the other pane share one flow, and one module handles disk ejection. Both work as before.

## 1.18.1 - 2026-12-08

### Fixes

- Eject failures explain when a disk is busy, space is insufficient or access is denied, with advice on what to try next.
- Disk images use the current macOS eject command. Failed ejects retain diagnostic details for troubleshooting.

## 1.18.0 - 2026-12-03

Detours 1.18.0 adds a native PDF reader, improves Quick Open and makes file restoration and remote tabs more reliable.

### Read PDFs without leaving Detours

Press Space on a PDF to read it in place, with page thumbnails, continuous scrolling and zoom. Notes and signatures remain sharp when enlarged, and scanned pages retain their full resolution. Move between PDFs and other previews without changing the window's position or size. Recently viewed PDFs stay ready while the preview is open, and the original file is unchanged.

### Return to a search

Quick Open now remembers your recent queries separately for your Mac and each remote host. Press Ctrl-R to find an earlier query and use it again. Cmd-C copies the selected destination's full path while keeping the panel open. Results show matching text underlined in their paths, with host badges for remote files.

### Open the whole selection

Select several files and choose Open With to see apps that can open every selected item. Choose Other to use an app that isn't listed. Supported remote editors receive the full selection, including folders.

### More dependable file work

Restoring a trashed file when its old name is occupied now chooses an unused name. Redo acts on that restored file and preserves the competing item. On Mac and Linux hosts, deleted files use recoverable Trash on their own volume, including separate mounted filesystems.

Remote tabs keep their host and folder when moved between panes or restored after a restart. Copies to the other pane use the selected file's containing folder. Installing an app through a disk image's Applications link works without a false read-only error.

Git markers refresh after commits and overlapping checks. ZIP timestamps remain correct across daylight saving changes. Document previews apply stricter size and path checks.

### A new icon

The teal "d" is now the app icon throughout macOS. Appearance no longer includes an icon picker. Finder, the Dock and the app switcher use the same artwork.

## 1.17.4 - 2026-11-04

### Fixes

- **Open With uses line icons** - Application choices show outlines in Detours' current highlight colour, with transparent interiors and a lighter accent on selected rows. Fine contours stay distinct at menu size in both local and remote menus.

## 1.17.3 - 2026-11-04

### Fixes

- **Open With shows application icons again** - Offered apps show recognisable icons in shades of Detours' current highlight colour, including on macOS versions that hide menu images by default.
- **Remote deletion works on separate volumes** - Files on mounted macOS and Linux filesystems use private Trash on their own volume, so deletion and replacement backups remain recoverable through Undo. If safe Trash storage is unavailable, the source stays in place.
- **Remote failures explain which file failed and why** - Failure dialogs and saved operation details show the affected item and recorded reason, with a direct menu route to Remote Operations. Unknown results remain marked as unconfirmed.
- **Remote Git marks clear after a commit** - Refresh updates Git status even when file sizes and modification dates are unchanged, including files inside expanded folders.

## 1.17.2 - 2026-10-23

### Fixes

- **Copies stay in the selected file's folder** - Copying to the other pane uses the selected file's containing folder, including inside expanded folders and after a restored selection or previous copy. Successive copies no longer fall back to the pane's root folder.
- **Install apps from disk images without a false read-only error** - Dragging an app onto the Applications link resolves the link's destination before choosing copy or move, so the app copies successfully and the source stays on the disk image.

## 1.17.1 - 2026-10-16

### Fixes

- **Quick Look stays open between remote documents** - Up and Down move through consecutive PDFs and Markdown files without closing the preview while the next file downloads.
- **PDF and Markdown previews stay in the same place** - Switching file types preserves the preview's position and size, including after moving the window. New Detours previews open over the file manager instead of restoring an independent position elsewhere on the screen.
- **Quit without the fixed pause** - Remote connections can finish closing without the app blocking their cleanup. Finder cleanup runs asynchronously and only closes local Get Info windows requested through Detours. Unresponsive cleanup remains bounded.

## 1.17.0 - 2026-10-15

### Features

- **Find and reuse previous Quick Open searches** - Ctrl-R searches the latest twenty distinct queries, remembered separately for your Mac and each remote host. Return uses a query without opening a destination; Escape restores the text, text selection and destination you had selected.
- **Copy a Quick Open destination's full path** - Cmd-C copies the selected result's absolute, unquoted path while keeping the panel open. Selected search text still copies normally.
- **Open complete document and folder selections in another app** - Open With lists applications shared by every selected local item and keeps Other available. Supported remote editors receive the complete remote selection, including folders; applications without remote folder support show an explanation.

### Changes

- **A clearer Quick Open panel** - Results show plain filenames, matching characters underlined in paths and remote host badges. Later results keep the chosen destination in place. Tab moves focus normally instead of completing a path.

### Fixes

- **Arrow keys navigate Quick Open results again** - Down selects the next result and Up returns to the previous result without changing the query.

## 1.16.0 - 2026-10-11

### Features

- **Extract RAR archives locally and on remote hosts** - Open RAR4 and RAR5 archives, including solid archives, encrypted contents and concealed filenames. Extraction is built in on your Mac and supported macOS and Linux hosts; Windows hosts need compatible free 7-Zip. RAR creation is not offered.
- **Open split RAR archives from any recognized part** - Keep every part in one folder and open a numbered or legacy continuation part to extract the set. Selecting several parts extracts the archive once, with a limit of 1,024 parts. Existing conflict choices and Undo apply to the extracted result.

### Fixes

- **Mac hosts connect with the current file service** - The app now bundles the helper produced by the current build instead of an older cached executable. Incompatible services stop retrying and show a readable explanation; connection failures include recovery guidance instead of raw protocol errors.
- **RAR failures explain what needs attention** - Missing parts, changed archives, damaged data and password failures show readable guidance. Windows errors no longer expose PowerShell exception wrappers.

### Changes

- **Refreshed screenshots and user guide** - The GitHub introduction and formatted guide show the current interface and describe RAR passwords, split archives and Windows prerequisites.

## 1.15.0 - 2026-10-03

### Features

- **A calmer, more professional look throughout** - Detours is restyled in light and dark mode with warm neutral surfaces and colour used only where it means something: the selected row, the active pane, git status, warnings and errors. Selected rows are rounded and inset and turn grey in the inactive pane, the active pane's tab carries a thin accent underline, tabs are compact and steady, back and forward sit at the start of the path bar, and the status bar is one slim line with activity shown only while something runs. File and folder icons are the standard macOS icons, and Quick Open is a quiet floating panel.
- **The accent follows macOS** - Selections, focus and the active tab use the accent chosen in System Settings, and Detours teal when macOS is set to Multicolor.
- **One appearance setting for the whole app** - Preferences offer System, Light and Dark, applied at once to windows, right-click menus, alerts, Preferences and previews.
- **Git status you can read without colour** - Each git state is a small mark after the file name with its own shape, stays visible on a selected row, and is read aloud by VoiceOver.
- **A new app icon and an optional deep-sea Dock icon** - The new icon shows two overlapping panes on charcoal and adapts to the macOS dark, clear and tinted icon styles. Preferences can show a deep-sea icon in the Dock and app switcher while Detours runs.

### Changes

- **Foolscap, Drafting and the custom colour editor are gone** - Anyone who used Foolscap or Drafting now gets Light and anyone with a custom theme gets System; all other preferences are kept. Row stripes are off by default and remain available in Preferences.

## 1.14.0 - 2026-09-27

### Features

- **Interrupted remote work keeps its results, its recovery and its undo** - Remote copies, moves, deletes, archives, extractions and editor saves now run as accepted operations that are written down before they touch the host, so a lost reply can no longer produce a duplicate change or report that nothing happened. A new Remote Operations window, opened from the Window menu, lists the saved operations and each item's outcome, with confirmed, skipped, failed and still unknown reported separately, along with the confirmed and recovery locations. An operation keeps its details after the tab closes, after you navigate elsewhere and after Detours restarts. From the details you can check an interrupted operation without changing anything, undo the changes it confirmed, or restore a retained original without overwriting a file that took its place.
- **Cancelling remote work stops it cleanly and says what finished** - Cancellation now stops further work, records what had already committed and leaves anything it could not confirm as unknown rather than guessing. The operation says when it is cancelling and checking what finished, and the result keeps every confirmed change and its undo. A move that kept its source says so, and a failure reports where the retained or temporary files are.
- **Connecting and recovering a host reads as what it is doing** - A host is shown as connected only once it can answer, automatic recovery works within a bounded budget, and the connection banner distinguishes readiness, recovery and exhaustion. Unrelated local work stays usable while a host recovers.

### Fixes

- **Remote browsing stays usable on a busy host** - Git status checks left their processes behind, and enough of them could exhaust the helper and stall the host. Completed Git processes are released again.
- **Copying to an existing remote name never overwrites it unasked** - A replacement only happens when you choose it, including when the destination appears while the copy is still running, and a copy that cannot publish its result leaves the earlier item intact.

## 1.13.1 - 2026-09-22

### Features

- **Symbolic links copy and move the way you would expect** - Within one machine a copied link stays a link and a moved link is renamed, on the Mac and on Linux and macOS hosts. Across machines a link travels as the file or folder it points at, under the link's name. Inside a folder that crosses machines, a link pointing within the folder is recreated to point at its copied counterpart, and a link pointing outside becomes a copy of its target. A link whose target is missing, or one that leads back into a folder already being copied, fails only that item with a message naming the link; a moved folder with such a failure stays whole at the source. Trashing a link on a remote host now removes the link alone, where before the helper moved the file it pointed at.

### Fixes

- **Remote folders update without manual refresh** - Changes made by other programs, in-place edits, and replaced folders are detected automatically on supported macOS and Linux hosts. Reconnecting restores watches and reloads remote tabs, transient listing failures retry automatically, and closing one pane no longer stops another pane watching the same folder. Files that disappear during a listing no longer fail the whole refresh; deleted expanded folders are removed through a parent refresh. Errors that remain use a short banner above the listing instead of raw system text overlapping the files.
- **The window keeps the size you gave it** - Detours resized the window to fit the screen whenever it opened one, and saved the result, so a window sized to fill the screen came back at a smaller default the next time it started, and a window opened on a laptop screen lost its size for good even after the larger display came back. The size is now left exactly as set, whatever screen it lands on, and a window larger than the current screen keeps its size and hangs off the edge rather than being cut down. Position is still corrected, and only when a window would otherwise open with no title bar to grab.
- **Deleting a folder together with something inside it works** - Selecting a folder and a file within it and pressing Delete reported the file as no longer found, because the folder went to the Trash first and took the file with it before its turn came. The contained item is now recognised as already covered and the folder is deleted once. Copying and moving such a selection failed the same way and are fixed alongside it, so the contained item arrives inside its folder rather than being attempted a second time next to it.
- **Clicking a pane's breadcrumb or empty tab space activates that pane** - Clicking the chrome around a file list left the other pane active, so the next keystroke went to the wrong side.
- **Naming a new folder after one that already exists now says so** - Pressing Enter on a taken name only beeped, and clicking away then left the half-finished editor stuck over the row, so the list appeared to show the folder twice until Detours was relaunched. A taken name now brings up a message naming the conflict, and the cursor returns to the name field so another name can be typed or Escape can discard the new folder. The same message appears on remote hosts, which before also beeped.
- **A new folder under /private or /tmp is named "Folder" again, not "Folder 2"** - Running operations reserve their destination so name picks and renames do not collide with them. The reservation was keyed on a form of the path that macOS rewrites once the item exists, so under /private and /tmp a reservation taken before creation was never matched by its release and stayed behind for the life of the app. Every later New Folder in that directory skipped to the next free number, and a rename could be refused with "still being copied" for no visible reason. Reservations are now keyed on a path form the disk cannot change, and a refused rename records which operation holds the path so the next report can name it.
- **A busy disk no longer freezes the window while a remote folder is open** - With a remote folder showing, every change notice for a folder inside it made Detours check whether that folder was still on screen, and the check asked the local disk a question it never needed answering. While a backup tool or Spotlight was working the disk hard, each of those questions took long enough that the interface stopped responding until the disk went quiet. The check now works on the path text and no longer asks the disk whether the folder exists.
- **Connecting to a server from the sidebar reaches its shares again** - Picking a server such as a NAS in the sidebar, then entering the right name and password, ended in a bare "error code -6003" or nothing at all, and the share never appeared. The connection names the server but no share, and with the system's own dialogs switched off there was nothing to choose one. Detours now lets macOS show its share picker for that one step, so a login is followed by the list of shares and the chosen one opens in the pane.
- **A copied path pastes into the terminal whatever the folder is called** - Copy Path escaped only spaces, so a folder with parentheses, an ampersand or a dollar sign in its name pasted into zsh as a pattern the shell refused with "no matches found". The path is now wrapped in single quotes, which every shell reads literally, from the Edit menu, the context menu, Command-Option-C and the path bar alike. Several selected items still copy one path per line.

## 1.13.0 - 2026-09-02

### Features

- **An unfamiliar file ending no longer blocks a preview** - A file whose contents are text now previews as text whatever its name ends in, so output from a tool Detours has never heard of is readable straight away instead of waiting for its extension to be added. Rendered formats that happen to be text underneath, such as PDF, SVG and RTF, still go to the macOS preview, and anything that reads as binary is untouched.
- **Security assessment files preview with the right colouring** - nmap output and scripts, Nessus reports, captured web sessions, registry exports, VPN profiles, directory dumps, detection rules, wordlists, hash lists, certificates and keys are now recognised by name and coloured as what they are.
- **Windows text files are readable** - Files written in the UTF-16 encoding Windows uses for registry exports and much tool output are now read correctly, where before they were mistaken for binary and refused.
- **Send the file you are previewing to the macOS preview** - View > Open in
  System Preview (`Option-P`) hands whatever is in the Detours preview window
  to the macOS panel, for the times its viewer suits the file better. It is a
  choice about that one file, not a mode: moving to another file previews it in
  the Detours window as usual.

### Fixes

- **Connecting to a network share no longer freezes the window** - Asking to connect to an SMB or NFS server locked the whole interface until the server answered or the attempt timed out. Against a server that was reachable by name but whose file sharing was blocked, that was a wait of over a minute with nothing responding, and twice that once Detours retried for credentials. The connection attempt now happens out of the way of the interface, so the window stays usable and can be worked in while it runs.
- **One error when a share cannot be connected, not two** - A failed connection raised a macOS dialog and a Detours dialog for the same attempt, because the system was only told to stay out of the way once a username was known, and the first attempt never has one. Detours now presents the only message.
- **Renaming an item that is still being copied is refused instead of corrupting it** - Renaming a duplicate while its copy was still running moved the half-written folder out from under the copy engine. The result was a partial folder left flagged hidden, so it vanished from Detours and Finder alike, and the interrupted copy could nest the folder into itself in a runaway loop. Rename now refuses anything a running operation is still writing, with a message saying to wait for the copy to finish.
- **Stray hidden flags from interrupted iCloud syncs are cleared** - An item duplicated or renamed in an iCloud-synced folder while the upload was in flight could be left flagged hidden by the system. Detours now clears that stray flag on anything it has just duplicated or renamed in a synced folder. Deliberately hidden items, such as dot-named files, keep their state.
- **Copying files over 1 MB to a Linux host works again** - Every large copy to a Linux host failed inside the remote helper, which created its temporary file through a Foundation call that opens an empty path on the static Linux build. Files under 1 MB take a different route and were unaffected, which is why small copies kept working. The helper now creates the file with a plain system call and reports the real system error when it cannot, such as a folder that no longer exists. Detours redeploys the helper to each host on the next connection.
- **A failed remote copy reports the host's error alone** - After a failed upload, Detours tried to remove a file it never wrote, and the dialog added "The original item could not be restored" while still counting the item as copied. A failed upload now shows only the host's message and counts nothing as copied.
- **A refused remote copy shows an error instead of quitting Detours** - Copying a file over 1 MB to a remote host streamed it into the SSH connection with a write that could not fail. When the host refused the upload, for example because the destination folder no longer existed, the connection closed first and the next write ended Detours on the spot, with no dialog and no crash report. The copy now fails with a dialog carrying the host's own message, and the same protection covers the remote command and search connections.
- **Quick Look on a remote symlink shows the file it points at** - Pressing Space on a symbolic link in a remote folder did nothing, because links were left out of the remote preview path and there was no local file to fall back to. The link is now resolved on the host and the file it points at is downloaded and previewed under its own name, so the colouring matches the real file even when the link's name has no extension. A link to a folder closes the preview, as selecting a folder does.
- **Copy and move land in the folder you picked** - Selecting a folder in the other pane and pressing F5 or F6 sometimes dropped the files at the top of that pane instead of inside the folder. A background listing refresh of that pane, from a change on disk or an earlier operation, quietly stopped the still-highlighted folder from counting as an explicit choice. The highlighted folder now stays the destination for as long as it is highlighted.

### Changes

- **The preview toolbar says what the setting does to a table** - A table
  showed "Wrapped", which is text-preview wording for folding a long line and
  describes nothing you can see in a table. It now reads "Full values" or "One
  line per row", which is what the setting decides there. Text previews keep
  the old wording.

## 1.12.0 - 2026-08-12

### Security

- **Archives can no longer write outside where you put them** - Local ZIP and
  7Z extraction now lists an archive's contents up front and refuses any entry
  with an absolute path or a dot-dot segment, the protection TAR extraction
  already had. The remote helper applies the same check for every format, so a
  hostile archive on a server cannot write outside its destination either.
- **Helper deployment verifies the server it is talking to** - Uploading and
  running the remote helper, and the probe that decides which kind of host a
  server is, now pin the same known-hosts file every other connection uses, so
  both fail closed on an unknown or changed host key instead of proceeding.

### Features

- **Files preview in a Detours window of their own** - Quick Look now opens
  supported files in a themed Detours window rather than handing them to the
  system panel. Markdown renders with its headings, tables, lists and
  highlighted code; HTML renders sanitized offline, with scripts, forms,
  navigation, external resources and other active content removed, and a Source
  view alongside it. Long lines wrap by default, and long files build a
  screenful at a time and fill in the rest as you scroll rather than being read
  whole. The window remembers the size and position you gave it.
- **Around forty more file types preview** - Go, Rust, Kotlin, C#, Dart, Lua,
  Terraform, GraphQL, Vue, Svelte, SCSS, LESS, the C family, Java, PHP, Ruby,
  Perl, R, Protobuf, Gradle, PowerShell, Elixir and Haskell previewed as
  nothing at all, because neither Detours nor macOS recognised them. They now
  open as source. JSON Lines files, `.jsonl` and `.ndjson`, preview with the
  same JSON colouring as ordinary JSON.
- **Remote files preview in the same window** - A remote file downloads into
  the Detours preview window, with a spinner for transfers that are not
  immediate. Selecting a remote folder closes the preview instead of leaving a
  spinner behind.
- **Data files preview as tables** - Pressing Space on a `.csv`, `.tsv` or
  `.tab` file shows it as a table with aligned columns in the Detours theme.
  The separator is detected from the file's own content, so European exports
  that use semicolons line up as columns instead of reading as one run-on
  line, and files written in the Windows European encoding show their accented
  characters correctly. Column names stay in place while scrolling down and row
  numbers while scrolling sideways. Values appear exactly as stored, so long
  identifiers and leading zeros are never reformatted or rounded, and a large
  export fills in further rows as you scroll.
- **Word documents preview in the Detours theme** - A `.docx` file shows its
  headings, paragraphs, bulleted and numbered lists, tables and emphasised
  words. Pictures and embedded objects appear as a labelled placeholder,
  nothing from inside the file is loaded or run, and links read as plain text.
- **Excel workbooks preview as a grid** - An `.xlsx` file shows its first
  visible sheet with the sheet's own column letters and row numbers. Dates show
  as dates rather than serial numbers, matching what Excel shows for that file,
  calculations show their last result, and empty trailing rows and columns are
  left out.

- **Drag and drop works in remote panes** - Remote folders and files can start
  a drag, other Detours panes accept the drop directly, and a remote folder
  dragged out of the app downloads on the way.
- **Undo and redo show you what came back** - Reversing an operation now
  expands, selects and activates the restored items the same way a forward
  operation does, instead of restoring them silently out of sight.
- **A server that stops answering turns red** - A host with no open tabs used
  to keep a green dot forever, because it had dropped its idle session. Idle
  hosts are now re-checked every two minutes; one that stops answering turns
  red, and recovers on its own when it comes back.

### Changes

- **PDFs open in the system preview** - Pressing Space on a PDF now opens the
  macOS preview panel, which offers page thumbnails and page-by-page
  navigation. Images and every generated text preview still open in the Detours
  window.

### Bug Fixes

- **A long error message no longer stretches the window off screen** - A remote
  error reported its full unwrapped width as the pane's minimum, which AppKit
  applied to the whole window, pushing the resize edge beyond the screen and
  restoring that width on every later launch.
- **Skipping a file during a merge no longer trashes the folder it is in** -
  Moving a folder onto another on a Windows server trashed the source folder
  even when you chose Skip for a child still inside it, sweeping the kept file
  into the trash with it. The folder is now removed only once every child has
  moved out.
- **Archive failures explain themselves again** - Progress reading consumed the
  error output, so a failed archive collapsed to a bare exit code and a wrong
  password went undetected. Both now report what actually happened.

## 1.11.3 - 2026-07-22

### Bug Fixes

- **Back works across local and remote folders** - Navigating from a local
  folder to a remote folder in the same tab now records both destinations, so
  Back and Forward restore the correct local or remote location.
- **Remote trees stay current without collapsing** - Expanded remote branches
  are watched and refreshed by location while stale listing work is rejected,
  preserving expansion, selection, scrolling, and focus during updates.
- **Refreshes preserve what you are working on** - Clearing a filter restores
  selection by item instead of row number, app activation keeps the active
  pane stable, and unchanged SMB timestamps no longer trigger false redraws.
- **Replacement failures recover without relying on Trash** - Copy, move, and
  extraction replacements retain displaced local items in guarded fallback
  storage when a volume cannot use Trash, allowing rollback to restore data.

## 1.11.2 - 2026-07-17

### Bug Fixes

- **Every file operation ends in one predictable pane update** - Each pane now
  has a single owner for its list refreshes. Copying or moving files to the
  other pane leaves that pane active with the results selected and scrolled
  into view, in every timing, including into a still-loading or never-shown
  tab. Results placed inside an expanded folder are revealed and selected
  there.
- **Renaming updates the list once** - The renamed file stays selected under
  its new name, the inline editor never shows doubled text even when the row
  redraws mid-edit, and background refreshes wait until the naming session
  ends.
- **Creating files on a server keeps the tree open** - New remote files and
  folders refresh just the destination folder in place, with the naming field
  shown immediately; cancelling removes the item and refreshes the server
  folder.
- **Idle panes stop flickering** - Background activity that doesn't change
  what's on screen causes no redraw at all; real external changes appear as
  in-place row updates that keep the selection, scroll position, and keyboard
  focus exactly where they were. A background refresh can no longer steal
  focus from the pane you're working in.
- **Deleting picks a predictable neighbor** - When the selected file is gone
  after an operation, selection moves to the next surviving item, or the
  previous one at the end of the list, never to an unrelated file.
- **Operation results outrank the filter hiding them** - If the destination
  tab's filter conceals a copied or moved file, that tab clears its filter and
  selects the result; other tabs' filters are untouched.
- **Refresh regressions can't quietly return** - An architecture test suite
  fails the build if code bypasses the single refresh authority or runs a
  file operation outside its transaction.

## 1.11.1 - 2026-07-16

### Bug Fixes

- **Local file operations stay visually stable** - Creating, renaming, moving,
  pasting, and deleting items no longer cause repeated list flashes, lose the
  intended selection, or make a newly created folder disappear. New folders
  remain selected for inline rename, and completed transfers open the selected
  destination folder and reveal their result.
- **Remote refresh reloads the intended pane** - Command-R performs a real
  remote reload, delayed connection results return to the pane that initiated
  them, and stale watcher or refresh work cannot overwrite a newer navigation.
- **Replace, move, and extraction failures recover user data** - Local, Unix
  remote, and Windows operations retain displaced items, roll back partial
  work, and restore both sources and destinations through tab-scoped Undo,
  including cross-provider moves and multi-item archive extraction.
- **Remote deletion has consistent outcomes** - Multi-item Trash operations
  roll back earlier items when a later item fails, while Delete Immediately now
  performs the permanent deletion promised by its confirmation.
- **Remote Open With keeps the newest save** - A save received while an upload
  is active is queued and uploaded when the current transfer finishes instead
  of being dropped.
- **Archive creation handles every selected path safely** - Selections spanning
  expanded folders preserve their relative layout, local archive processes
  drain output without deadlocking, and option-like filenames are treated as
  filenames.
- **Directory loading and watching terminate reliably** - Local enumeration can
  time out even when filesystem metadata calls block, watcher setup cannot leak
  across navigation, and watcher teardown no longer races or crashes.

### Security

- **New SSH host keys require confirmation** - First-use connections display
  the discovered fingerprint for explicit approval instead of silently trusting
  unauthenticated key-scan output.
- **Remote protocol input is read exactly and bounded** - Fragmented SSH frames
  are reassembled, truncated uploads restore displaced destinations, and
  untrusted response counts are rejected before allocating excessive memory.
- **ZIP operands cannot become command options** - User-controlled filenames
  are separated from Info-ZIP options on local and remote archive paths.

## 1.11.0 - 2026-07-16

### Security

- **Password-protected ZIP and 7Z archives are private and retryable** - Local
  and supported macOS/Linux remote archive operations, including AES-encrypted
  ZIPs and current Homebrew `7zz`, deliver passwords through an echo-disabled
  terminal instead of process arguments, retry incorrect passwords without
  partial output, and enforce ZIP's 80-byte compatibility limit before
  launching a tool.

## 1.10.2 - 2026-07-15

### Bug Fixes

- **Open acts on the complete selection** - Enter, Command-O, Command-Down,
  double-click, and the Open menu now share one action classifier, open every
  selected ordinary file in pane order, confirm large batches, and summarize
  failures without stopping successful opens.
- **Remote panes stay stable during file work** - Copy, move, rename, paste,
  delete, and watcher updates reconcile affected folders in place while
  preserving expansion, selection, scrolling, focus, sorting, and filters.
- **Remote drag-and-drop works across panes and hosts** - Files and folders can
  move within a host or copy across local, remote, and host boundaries, with
  standard Option and Command overrides and visible valid drop targets, without
  opening every folder crossed during a drag.
- **Completed transfers reveal their result** - F5 uses the pane that owns
  keyboard focus, and a successful copy into a selected closed folder opens the
  destination and reveals the copied item.
- **Remote cut-and-paste is retryable** - Remote rows expose an accessible
  pending-move state, deliberate folder selections control paste destinations,
  and a failed paste keeps the cut available for another attempt.

## 1.10.1 - 2026-07-14

### Bug Fixes

- **Cloud-backed folders stay responsive** - Expanding iCloud Drive and other
  File Provider folders no longer blocks the app while macOS resolves remote
  metadata, and repeated background size or icon refreshes no longer trigger
  whole-list redraws.
- **Pasting into the same folder no longer risks the file** - Cutting a file and
  pasting it back into the folder it already lives in is now a no-op instead of
  a conflict with itself that could move the original to the Trash.
- **Remote hosts no longer stall on archive work** - The remote helper reads a
  running tool's output as it is produced, so a talkative archive or git command
  can no longer wedge the connection or report a false timeout.
- **Interrupted remote copies resume** - A copy interrupted by a dropped
  connection now continues with the items that never arrived, instead of
  restarting and duplicating the files it had already transferred.
- **Git status shows for every filename** - Files with accented, non-Latin, or
  quoted characters in their names now display their git status badge.
- **Remote rename declines a taken name quietly** - Renaming a remote file to a
  name already in use now refuses the same way local renames do, without an
  error alert.
- **Icon memory stays bounded** - Browsing large directory trees no longer
  accumulates icons for the lifetime of the app.
- **Interrupted remote mutations are not replayed** - When a connection drops
  after a remote rename, move, delete, or folder creation may have completed,
  Detours now waits for reconnection and reports the lost response instead of
  running the mutation a second time.
- **Replaced remote connections shut down cleanly** - Registering a new live
  connection for a host now closes the displaced connection and its watchers.

### Security

- **Archive passwords are never exposed on Windows hosts** - Password-protected
  archives are declined on Windows remote hosts, matching every other backend,
  so a password can no longer appear in the host's process list.
- **Archive extraction stays inside its destination** - TAR archives containing
  absolute or parent-traversal paths are rejected before extraction begins.
- **Remote renames accept basenames only** - Remote rename requests containing
  path separators or traversal components are rejected before reaching a host.
- **Invalid uploads preserve existing files** - Negative transfer lengths are
  rejected during the handshake, before an existing destination is moved.

## 1.10.0 - 2026-07-07

### Chrome Polish

- **File lists have adjustable density** - Appearance settings now include
  Compact, Comfortable, and Spacious file-list density options, with persisted
  row height, icon, accessory, and rename-editor spacing.
- **Pane chrome is clearer and more consistent** - Tabs, path controls,
  active-pane emphasis, selected rows, banded file-list rows, and status bars
  now use the Detours theme system consistently across light and dark themes.
- **Status bars have more breathing room** - Pane status text now sits in a
  roomier footer with clearer active/inactive treatment and remote host context.
- **Sidebar affordances are more native** - Mounted volumes, mounted file
  servers, and remote hosts now use eject affordances, while favorite rows keep
  a clean navigation-only presentation.

### Verification

- **Chrome polish screenshots are reproducible** - Added Foundry screenshot
  fixtures and captured dark/light, left-active/right-active reference images
  covering local, remote, mounted volume, and file-server surfaces.
- **Chrome layout coverage is broader** - Added UI and unit coverage for row
  density persistence, pane navigation, Quick Nav, sidebar eject controls,
  theme contrast, and text-overlap checks across densities, fonts, and themes.

### Bug Fixes

- **Remote directories stay expandable** - Remote folders that carry package-like
  metadata now keep their disclosure triangles, folder icons, and Folder info
  label instead of being presented like files.

## 1.9.0 - 2026-06-27

### Windows Remote Safety and Reliability

- **Windows file operations never overwrite silently** - Copying, moving, or
  uploading onto an existing same-name item on a Windows host now asks how to
  resolve it (Skip, Replace, or Keep Both), exactly as on Mac and Linux hosts.
- **Replace is undoable on Windows** - Choosing Replace and then undo restores
  the displaced original to its place, and a folder copied onto an existing
  folder merges instead of discarding the existing contents.
- **Interrupted Windows transfers are safe** - An interrupted copy, move, or
  download never loses the original or leaves a corrupted file behind, and a
  retry succeeds.
- **Both panes on one Windows host work together** - Operations and live folder
  updates in one pane no longer disrupt the other, even with both panes on the
  same Windows server.
- **Windows folders keep updating** - A Windows folder left open keeps
  refreshing automatically, even after a long quiet period.
- **Connection status reflects reality** - When a Windows host drops, the
  Connection lost banner and sidebar status show the real state and clear on a
  successful reconnect.

## 1.8.0 - 2026-06-25

### Remote Quick Open

- **Command-P searches the right place on remote tabs** - Quick Open now
  understands whether the active tab is local or remote. On a remote tab, it
  searches that remote host instead of falling back to the Mac.
- **Remote Quick Open shows its scope clearly** - The panel now shows whether
  results are coming from This Mac or a specific remote host, with reconnect
  handling when the host is offline.
- **Open remote results directly in the current tab** - Choosing a remote file
  reveals it in its containing folder and selects it; choosing a remote folder
  navigates into it.

### Remote File Management

- **Remote tabs now have full file-operation parity** - Remote hosts support
  the same core file actions as local Mac folders, including new files and
  folders, delete/trash flows, undoable remote operations, copy/cut/paste,
  duplicate structure, Get Info, and cross-pane transfers.
- **Transfer files between remote hosts and the Mac** - Copy and move workflows
  now cover remote-to-local, local-to-remote, and remote-to-remote paths through
  Detours' helper and transfer channel.
- **Remote refresh preserves your place** - Refreshing a remote pane now keeps
  focus, selection, and expansion state instead of dropping the active file and
  making keyboard navigation restart from the top.
- **Remote Open With uses real remote files** - Remote Markdown and editor
  handoff now use native remote editor URLs when supported, including RedMargin,
  so editing happens against the real remote file instead of exposing Detours
  cache paths.

### Keyboard and Menu Reliability

- **Filter shortcuts work consistently** - Command-F and slash now open the
  file-list filter from the active pane across normal app focus, menu dispatch,
  and window-level event handling.
- **Duplicate Structure closes correctly** - Escape and Cancel now dismiss the
  Duplicate Structure sheet reliably without leaving context menus or modal
  state behind.
- **Remote context menus expose the right actions** - Remote selections now
  enable the expected file-management actions instead of leaving most of the
  menu disabled.

## 1.7.0 - 2026-06-23

### New Features

- **Remote-aware Quick Open (Command-P)** - In a remote tab, Command-P now searches the whole remote server by file and folder name instead of the Mac, beginning with your home folder and `/opt`, with matches streaming in as the server finds them. A local tab searches the Mac exactly as before.
- **Search scope is always shown** - The Quick Open panel shows whether it is searching "This Mac" or a specific server, with a spinner while a remote search runs.
- **Open remote results in place** - Choosing a remote file moves the current tab to its containing folder and selects it; choosing a folder enters it; recent remote places for that server appear alongside live results.
- **Reconnect from Quick Open** - When the active tab's server connection has dropped, Command-P offers a single Reconnect action instead of searching, and never silently falls back to searching the Mac.

### Bug Fixes

- **Directory-load error no longer shows through to the list** - A failed directory load now cleanly covers the file list instead of floating its message over stale rows.

## 1.6.1 - 2026-06-22

### Bug Fixes

- **Quick Look no longer errors on folders** - Arrowing onto a folder while Quick
  Look is open now shows the native folder preview instead of failing with an
  operation error.
- **New tab keeps the remote connection** - Pressing Cmd-T on a tab connected to
  a remote host now opens the new tab on the same remote host and path, reusing
  the existing connection, instead of jumping to a local folder.

## 1.6.0 - 2026-06-22

### New Features

- **Native Detours previews for text assets** - Text, Markdown, code, and
  configuration files now render through Detours-owned preview HTML, including
  Markdown emphasis, source toggling, and asset classification for the supported
  preview types.
- **Quick Look uses the native preview pipeline** - Detours-generated previews
  are now wired into Quick Look so preview behavior is consistent between local
  browsing and the app's own preview assets.
- **Standard AppKit window and pane resizing is restored** - Main-window frame
  resizing, sidebar divider dragging, and pane divider resizing now use native
  AppKit behavior with persisted geometry.
- **Equalize Panes command and split marker** - Added a command for returning
  the two file panes to an even split and a transient theme-colored marker when
  the panes reach the same width.

### Bug Fixes

- **Main window launch no longer jumps wider after startup** - Removed the
  custom pane resize paths that could fight AppKit during launch, documented the
  permanent standard-AppKit replacement plan, and kept the installed app stable
  while the native resizing fix is implemented.
- **Pane geometry survives relaunch and resize workflows** - Window frame and
  split geometry persistence now sanitize AppKit autosave formats correctly and
  keep the dual-pane divider proportional when the window changes size.
- **Remote previews and editor entries are more reliable** - Remote Quick Look,
  remote host status refresh, and Open With entries now resolve through the
  expected helper-backed local materialization paths.
- **About Detours reflects the current app** - The About panel now describes
  the current dual-pane, SSH-host, Quick Open, native preview, and file-operation
  workflows instead of the older short summary.

### Testing

- **Window and pane geometry UI coverage is in place** - Added regression and
  UI coverage for window frame persistence, sidebar resizing, pane divider
  resizing, equal split detection, and the Equalize Panes command.
- **Foundry UI verification is warning-clean** - Hardened the UI test harness,
  Xcode scheme, launch state, and privacy-prompt handling so Foundry can run the
  resize verification without interactive XCTest prompts.

## 1.5.2 - 2026-06-16

### Bug Fixes

- **Quick Open no longer crashes under Swift 6.3 AppKit callbacks** - Disabled
  dynamic actor-isolation runtime entry checks for the app target and removed
  explicit `MainActor.assumeIsolated` calls from AppKit drawing paths.
- **Quick Open finds fresh active-pane files deterministically** - Active-pane
  scoped search now supplements Spotlight so fixture folders and newly created
  files appear immediately.
- **Single-token Quick Open searches are valid Spotlight queries** - Fixed the
  invalid one-child `NSCompoundPredicate` crash for queries like `vr`.
- **Folder accent colors match the Detours theme** - Restored themed folder and
  row-selection accents in the file list and sidebar favorites without relying
  on AppKit's system accent color.

## 1.5.1 — 2026-06-16

### Bug Fixes

- **Remote reconnect no longer spins indefinitely** — Reconnecting to a stale
  SSH helper now tears down the old process and starts a fresh stream before
  refreshing the remote tab.
- **Same-folder copy behaves like Finder** — Copying and pasting a file into
  the same folder now creates a uniquely named copy instead of opening a
  conflict prompt against itself.
- **Quick Open selection is stable after reveal** — Cmd-Enter navigation now
  loads the destination folder and selects the revealed item in one navigation
  pass.
- **UI test launch state is deterministic** — XCUITest runs now start from an
  isolated fixture root with stable tab indexes, which makes the public-release
  UI gate reproducible on Foundry.

## 1.5.0 — 2026-06-12

### Remote VM Browsing over SSH

- **Remote hosts in the sidebar** — Add SSH targets from the File menu and
  browse them as first-class Detours locations, with remote tabs, breadcrumbs,
  sidebar status, and session restore.
- **Transparent remote file workflows** — Browse, copy, move, rename, trash,
  restore, new file/folder, Get Info, Copy Path, drag out, Quick Look, and Open
  With remote files through the Detours helper without mounting a network share.
- **Helper-backed transfers and watching** — Detours deploys its own helper to
  supported x86_64 Linux and Intel macOS hosts, keeps a persistent SSH helper
  connection, uses transfer channels for large files, and watches remote
  directories for changes with polling fallback when needed.
- **Relaunch readiness** — Saved remote hosts are checked on launch. Reachable
  hosts become green live sidebar entries, restored remote tabs are pre-warmed,
  restored remote folder expansion state is reapplied, and unreachable hosts stay
  visible with a reconnect state until removed.
- **Discoverable host removal** — Remote host rows now include a visible remove
  control, with confirmation before deleting the saved host from the sidebar.

### File List Stability Under Background Activity

- **Scroll position held during background reloads** — When another process
  modifies the current directory (git, builds, sync), the file list no longer
  snaps back to the top. The viewport stays where you left it.
- **Folder sizes no longer blink** — Sibling folder sizes are no longer
  recomputed when an unrelated folder changes. The folder whose contents
  actually changed keeps its previous size value visible while the new size
  is recalculated in the background, eliminating the "—" placeholder flash.

### Fast Lane for Trivial File Operations

- **Responsive UI during bulk transfers** — Trivial file operations (rename,
  move to Trash, new folder, new file, small copies) no longer wait behind
  large copies, archives, or extractions. They run instantly as long as they
  touch files outside the active bulk operation's source and destination tree.
- **Protected-path overlap guard** — Operations that touch the same folder
  tree as the active bulk operation continue to serialize behind it, matching
  the current safety behavior.
- **Concurrency-safe unique naming** — Concurrent duplicates and fast-lane
  creates produce distinct names by reserving chosen destination URLs before
  filesystem work begins.

### Status Bar Progress Indicator

- **Inline progress in status bar** — File operation progress now appears directly
  in both panes' status bars with a horizontal progress bar, operation text
  (verb, item count, percentage, bytes, transfer speed), replacing the small
  toolbar ring indicator that was hard to see.
- **Completion and error states** — Success shows "Done — Copied 3 items (4.5 GB)"
  in accent color for 3 seconds. Errors show in red and persist until the next
  directory navigation. Clicking the status bar during operations or errors opens
  the detail popover.
- **Auto-show status bar** — If the status bar is hidden in preferences, it
  temporarily appears during operations and hides again on completion.
- **Optimized copy with copyfile(3)** — Copy and duplicate operations now use
  `copyfile(3)` with a 1 MB buffer (up from the default 64 KB), improving
  throughput on fast storage. Real-time byte-level progress via copyfile callback
  replaces the old destination-polling approach.
- **Source/destination context** — Source pane shows "Copying" while the
  destination pane shows "Receiving" for copy and move operations.
- **Status bar font size** — Increased from `fontSize - 2` to `fontSize - 1`
  (12pt default) for better readability across all modes.

- **ETA display** — Removed distracting tilde prefix from time-remaining
  estimates (now "3 min left" instead of "~3 min left").

### Bug Fixes

- **Remote reconnect no longer spins forever** — Reconnect now tears down the
  stale SSH helper process, invalidates the old RPC reader, and starts a fresh
  stream before refreshing the tab. Restored remote tabs keep their remote
  location and expansion state while waiting for the host to come back.
- **Remote activation and preview stability** — Pressing Enter on a remote file
  now opens it through the remote Open With flow instead of asking for a local
  URL. Remote Quick Look follows arrow-key selection changes and ignores stale
  downloads from previous selections.
- **Stale file sizes after copy** — Fixed files showing incorrect sizes after
  copy operations complete. The NSURL resource value cache was not being cleared
  on local volumes, causing stale metadata to persist across refreshes.
- **Archive/extract operations** — Fixed operations that could hang permanently
  (stuck spinner, unresponsive cancel) due to a race condition in subprocess
  management. Cancel now reliably terminates the compression process. Extraction
  no longer freezes the UI (beachball). All formats (ZIP, TAR, 7z) now show
  real progress with byte counts or percentage in the activity popover.
- **SAFETY: Permanent deletion safeguards** — Full audit of every file deletion
  path in the app. Extraction cancel/error cleanup can no longer delete user
  directories. Added `removeAppCreatedDirectory` guard that refuses to delete
  anything without the `.detours-extract-` prefix. Extraction cleanup now tracks
  which directories the app created via explicit flag, preventing any path where
  a user directory could be removed. The only code path to permanent deletion is
  the user-confirmed "Delete Immediately" action.
- **File metadata updates** — File sizes and modification dates now refresh
  when files are modified in-place (e.g. `touch`, `echo >>`). Added lightweight
  polling alongside the existing instant watcher for structural changes.
- **Error overlays** — Deleted local folders now show "Folder not found" with
  a "Go to Parent Folder" button instead of the misleading "Volume disconnected"
  with a useless Retry. Improved styling with SF Symbol icons and proper spacing.
- **Folder watching** — Fixed directory watcher being destroyed and recreated
  on every reload, which caused a blind window where filesystem changes were
  missed after the first watcher-triggered reload. Expanded subdirectory watches
  are now preserved across reloads. Removed unused `DirectoryWatcher.swift`.

### Visual Design Overhaul

Modernized the entire UI to match the polish of contemporary macOS file managers.

- **Mixed typography** — proportional font (SF Pro) for UI chrome (tabs,
  sidebar, status bar, headers), monospace font for file data; custom themes
  get a separate UI Font picker
- **Spacing** — increased row heights (24→28px), icon sizes (16→18px), tab bar
  (32→36px), and general padding throughout for better readability and touch
  targets
- **Hover states** — subtle highlight on mouse-over in both file list and
  sidebar, replacing the previous alternating row banding
- **Softer selection** — translucent accent tint (20% opacity) with
  accent-colored text instead of solid accent fill with white text
- **Sidebar vibrancy** — NSVisualEffectView with `.sidebar` material for
  system/light/dark themes; opaque fallback for Foolscap/Drafting/Custom
- **Unified toolbar** — transparent title bar with NSToolbar for a modern
  window appearance
- **Activity indicator redesign** — thinner ring (1.5px stroke), smooth
  traveling arc animation for indeterminate state, scale-down completion, color
  transition for errors; clicking popover works reliably throughout operation
  lifecycle
- **Tab bar refinement** — rounded selected tab, fade-in close button, bottom
  separator, inactive pane dimming
- **Themed dialogs** — Quick Nav panel, filter bar, archive dialog, operation
  popover, rename field, network dialogs, and preferences all use theme fonts
  and colors
- **Backward compatible** — existing custom theme JSON decodes without the new
  `uiFontName` field (defaults to SF Pro)

### Fixed

- File operations (copy, move, delete) no longer block the main thread on slow
  volumes (NAS, SMB)
- Deleting files on remote volumes now warns that Trash is unavailable and
  offers permanent deletion
- Error indicator (red triangle) auto-dismisses after 3 seconds instead of
  persisting forever
- Activity indicator now shows only on the active pane, not both
- Delete Immediately shows real per-file progress with cancellable scan and
  delete phases
- Activity icon hidden during determinate progress ring (no overlapping arrows)
- Loading spinner no longer flashes on every polling refresh for network
  volumes
- Folder expansion state now persists correctly for network volumes across
  sessions
- Cancel operation is now responsive during both scan and delete phases
- Operation descriptions show actual file names instead of generic "1 item"
- Delete ordering fixed: files removed deepest-first so parent directories are
  empty before deletion

## 1.4.0 (260225)

First stable release under the 1.x version scheme. Detours is a native dual-pane file manager for macOS built with Swift and AppKit.

### Highlights

- **Dual-pane layout** with independent tabs, navigation history, and session
  restore
- **Keyboard-driven** — full navigation, file operations, and Quick Open
  (Cmd-P) without touching the mouse
- **Archives** — create and extract ZIP, 7Z, TAR.GZ, TAR.BZ2, TAR.XZ with
  optional password encryption
- **AirDrop and Share** — share files via AirDrop, Messages, Mail, and other
  system services directly from the file list
- **Undo/Redo** — per-tab undo for delete, copy, move, duplicate, and new
  folder/file
- **Filter-in-place** — press `/` to filter the current directory in real-time,
  with auto-expansion into subfolders
- **Folder expansion** — Finder-style disclosure triangles with keyboard
  expand/collapse and recursive Option-click
- **Git status** — colored sidebar indicators for modified, staged, untracked,
  and conflicted files
- **Themes** — four built-in themes (Light, Dark, Foolscap, Drafting) plus full
  custom theme support
- **Sidebar** — devices with capacity bars, favorites with drag-to-add, network
  volumes with Bonjour discovery
- **iCloud Drive** — native browsing with localized app folder names and a
  dedicated Shared view
- **Network shares** — SMB/AFP with async directory loading, background icon
  fetch, and polling-based change detection
- **Disk images** — mount DMG and sparsebundle files on double-click or from
  Quick Open

### New in 1.4.0

#### Activity Indicator

Non-blocking progress indicator for file operations, replacing the modal progress sheet.

- Circular activity button in each pane's path row with rotating icon during
  operations
- Detail popover on click showing file path, progress percentage, and Cancel
  button
- "Done" flash in status bar on completion
- Archive operations no longer freeze the UI
- Progress updates throttled to 16Hz to prevent UI saturation

#### iCloud Shared

- Dedicated Shared view in iCloud root combining items shared to you and shared
  by you
- iCloud root now matches Finder's top-level layout
- Shared listing mode tracked in tab history and session restore

## 0.12.0 (260208)

### Network Shares

Network volumes are now supported. Browse NAS drives, connect to SMB/AFP servers, and work with remote files.

- Sidebar shows network volumes grouped under their parent server in a
  dedicated NETWORK section
- Bonjour auto-discovery finds servers on the local network; manual Connect to
  Share (Cmd-K) for everything else
- Eject button on servers disconnects all mounted volumes; right-click
  individual shares to eject one at a time
- Offline servers shown dimmed with badge when network drops but volumes remain
  mounted
- Themed icon for network shares to distinguish from local drives

### Async Directory Loading

Opening a folder on a slow network share no longer freezes the app. Directory enumeration, icon loading, and change detection all happen off the main thread.

- Loading spinner while directories enumerate; error overlay with Retry on
  timeout or disconnect
- File icons load progressively in the background, prioritizing visible rows
  first
- Folder expansion inside network volumes loads children asynchronously with
  inline spinner
- Network-aware resource keys avoid expensive iCloud metadata lookups that were
  causing 30s+ hangs
- Polling-based change detection for network volumes (FSEvents doesn't work on
  remote mounts)

### Undo & Redo (Cmd-Z / Cmd-Shift-Z)

Full undo/redo for file operations, scoped per tab so each tab has its own independent history.

- Undo delete, copy, move, duplicate, and new folder/file creation
- Edit menu shows the operation name ("Undo Delete", "Undo Move", etc.)
- Conflict-safe restore with unique naming if a file already exists at the
  original location
- Delete Immediately remains non-undoable

### Filter-in-Place

Press `/` or Cmd-F to filter the current file list without leaving the directory.

- Case-insensitive substring matching filters in real-time as you type
- Auto-expands folders to reveal matching nested files
- Match count shows visible items (e.g., "12 of 347")
- Escape clears filter text; second press closes the filter bar

### Session Auto-Save

Session state now saves continuously instead of only on quit, protecting against data loss from crashes.

- Tabs, selections, navigation history, and expansion state survive unexpected
  termination
- Saves trigger on tab/navigation/pane changes with 2-second debounce

### Bug Fixes

- Fixed: Crash when dropping PDF pages (MainActor isolation issue in file
  promise callback)
- Fixed: Inline rename text field misaligned at deep nesting levels in expanded
  view
- Fixed: New folder/file creation failed inside selected folders in expanded
  view
- Fixed: Selection not restored when canceling new folder/file creation
- Fixed: Drag-and-drop target outline stuck after dragging out of view
- Fixed: Sidebar drop onto favorites was adding a favorite instead of moving
  /copying files
- Fixed: Click-through now works when clicking into an inactive window
- Fixed: Tab clicks now activate the containing pane
- Fixed: Stuck focus ring on outline view

## 0.9.3 (260127)

### 260127

#### Filter-in-Place Search

- Press "/" or Cmd-F to show filter bar in active pane
- Case-insensitive substring matching filters file list in real-time
- Auto-expands folders to show matching nested files
- Match count display shows all visible items including expanded folders
  (e.g., "12 of 347")
- Escape clears filter text, second press closes filter bar
- Down arrow moves focus from filter field to file list

#### Truncated Filename Tooltips

- Added: Tooltips on truncated filenames show full name on hover
- Changed: Tooltip delay reduced from 1s to 200ms for snappier feel
- Technical: Tooltips only appear when text is actually truncated

#### Move/Copy to Selected Folder

- Added: Move/copy to other pane now respects selected folder in destination
  (moves INTO selected folder)
- Fixed: Date Modified column width no longer jumps back when resizing (left
  pane issue)

#### Duplicate Folder Structure

- Added: "Duplicate Structure..." context menu item for folders
- Added: Duplicates folder hierarchy without copying files (ideal for
  year-based templates)
- Added: Auto-detects years in folder names and offers to substitute (e.g.,
  2025 → 2026)
- Added: Dialog with source path, editable destination, and year substitution
  controls
- Added: Real-time validation of destination path

### 260126

#### Drag and Drop from Mail, Sidebar Improvements

- Added: Drop files from Mail attachments (and other apps using file promises)
- Changed: Sidebar toggle shortcut is now Cmd-1 (was Cmd-0)
- Changed: Sidebar toggle is now instant (removed animation)

### 260123

#### Quick Open and Frecency Improvements

- Fixed: Cmd-Enter in Quick Open now navigates to containing folder and
  selects the searched item
- Fixed: Quick Open now opens disk images (DMG, sparsebundle) instead of
  navigating into them
- Fixed: Frecency now favors recently visited locations over historically
  frequent ones
- Added: Tabs automatically navigate to home when their volume is ejected

### 260122

#### New Folder/File Cancel on Escape

- Added: Pressing Escape immediately after creating new folder/file deletes it
  (undo accidental creation)
- Fixed: Pressing Enter without changing name keeps the new item (was
  incorrectly deleting it)

#### Selection Behavior Fixes

- Fixed: Paste now goes to selected item's folder (not root of view) when
  working in expanded folders
- Fixed: Delete selection stays at same visual row position (was jumping to
  top)
- Fixed: Duplicate selection correctly finds new file in expanded folder tree
- Fixed: Selection after operations now searches full tree, not just top-level
  items
- Technical: copy()/move() now return destination URLs for accurate
  post-operation selection

#### Folder Expansion State Persistence

- Fixed: Folder expansion now preserved across refresh (Cmd-R), file
  operations, and git status updates
- Fixed: Nested folders stay expanded after rename, paste, delete, and
  duplicate operations
- Fixed: Selection restored correctly after async git status fetch (by URL, not
  row index)
- Fixed: Tab restore expands folders before restoring selection (items must
  exist first)
- Technical: FileItem now implements Hashable for NSOutlineView item matching
  across reloads

#### Quick Open Scrolling and Results

- Fixed: Quick Open list is now scrollable (was not scrolling before)
- Changed: Max results increased from 20 to 50
- Changed: Panel repositioned to upper-third of window (was near top)
- Changed: Results area increased to 600px height for more visible items

#### User Guide and Preferences UX

- Added: Comprehensive USER_GUIDE.md with full feature documentation
- Added: Escape key closes Preferences window
- Changed: README updated with session restore, status bar, iCloud features,
  and link to user guide
- Changed: Consistent "Path bar" terminology (was "breadcrumbs" in some
  places)

### 260121

#### Split Pane Snap to Equal Width

- Added: Divider snaps to center when dragged within 12px of equal-width
  position

#### Folder Expansion Bug Fixes

- Fixed: Selection no longer disappears after async git status loads
- Fixed: Arrow key navigation works correctly with expanded folders
- Fixed: Selection preserved when toggling git status in preferences
- Fixed: Folder expansion state preserved when toggling preferences
- Fixed: Selection and focus restored after Cmd-P navigation
- Fixed: Git status bars now show for items inside expanded folders
- Changed: Tighter spacing between disclosure triangle and file icons (matches
  Finder)

#### Stage 8: Folder Expansion

- Added: Finder-style disclosure triangles to expand folders inline
  (NSOutlineView)
- Added: Keyboard navigation - Right arrow expands, Left arrow collapses
- Added: Option-Right/Option-Left for recursive expand/collapse of nested
  folders
- Added: MultiDirectoryWatcher for live updates in expanded folders
- Added: Settings toggle "Enable folder expansion" in General preferences
- Added: Expansion state persists per tab and across app restarts
- Changed: FileItem converted from struct to class (supports parent references)
- Changed: BandedTableView renamed to BandedOutlineView

### 260120

#### Screenshot Setup Script

- Added: Screenshot setup script creates sample folders for README screenshots
- Changed: Screenshot updated to show dual-pane with git status indicators

#### Delete Immediately and Menu Icons

- Added: Delete Immediately option (Cmd-Option-Delete) for permanent deletion
  without Trash
- Added: Confirmation dialog for permanent deletion with warning text
- Added: SF Symbol icons to all menu items (File, Edit, View, Go, Window,
  context menus)
- Changed: Move to Trash and Duplicate moved from Edit to File menu (matches
  Finder)

#### Breadcrumb Single-Click Navigation Fix

- Fixed: Breadcrumb path items now navigate on single click (was requiring
  double-click)

### 260119

#### Breadcrumb Context Menu and Copy Path Improvements

- Added: Right-click breadcrumb segments to copy path to clipboard
- Changed: Copy Path now escapes spaces with backslashes (terminal-compatible)

#### Breadcrumb Drag and External Drive Eject

- Added: Drag breadcrumb segments to terminal or other apps to insert path
- Fixed: External drives now show eject button and context menu (was checking
  wrong volume flags)

### 260116

#### Selection Refinement

- Changed: Clicking empty space now preserves single selection (only clears
  multi-selection)

### 260115

#### Selection and Drop Target Fixes

- Fixed: Visual artifacts from drop target borders not fully clearing on cell
  reuse
- Fixed: Clicking empty space in a pane now deselects all items (standard
  Finder behavior)

### 260114

#### Build Script Improvements

- Fixed: Build now removes stale app copies from other locations (prevents
  Spotlight confusion)
- Changed: Build output now shows clear step-by-step progress with INFO/OK
  status
- Changed: App relaunches in background after build (no longer steals focus)

### 260113

#### New App Icon

- Added: New app icon with teal dual-pane design matching app theme
- Changed: Icon assets moved from resources/ to resources/icons/

#### Release Automation

- Added: GitHub Actions workflow creates releases automatically on tag push
- Fixed: Skip tag creation if tag already exists (avoids error on re-run)
- Changed: Release script updated for new workflow (push tag, upload DMG)

#### Release Readiness Cleanup

- Changed: Removed scratch.md, .mcp.json, and profraw files from git tracking
- Changed: Consolidated docs/ into resources/docs/ (single docs location)
- Fixed: Security review date corrected to 2026
- Fixed: Overview spec Stage 6 and 7 marked as complete

#### New File Context Menu

- Added: "New File" submenu in context menu and File menu
- Added: Create Text File (⌥⌘N), Markdown File, or Empty File with custom name
- Added: New files auto-trigger rename mode after creation
- Changed: README tagline and terminology now consistent with About dialog

### 260112

#### Security Hardening

- Fixed: AppleScript injection vulnerability in Get Info feature (escape file
  paths and window names)
- Fixed: Git helper execution risk when opening untrusted repos (disable
  fsmonitor, ignore system config)

#### Public Release Infrastructure

- Added: MIT license file
- Added: DMG distribution with drag-to-Applications layout
- Changed: Release script now creates notarized DMG instead of ZIP
- Changed: Build script uses Developer ID certificate with secure timestamp

#### Date Format Validation

- Added: Inline validation errors for date format fields (red text below field)
- Changed: Default date formats to Swiss style ("d. MMM H:mm" / "d.M.yy")
- Fixed: Preview now shows last valid format when input is invalid

#### Context Menu and Sidebar Fixes

- Changed: Context menu now says "Reveal in Finder" (matches developer tool
  conventions)
- Added: "Open With > Other..." option to open files with any application
- Fixed: Dragging folder to favorites now inserts at drop position (was always
  appending)
- Fixed: Sidebar width no longer shrinks on each app relaunch
- Changed: Build script now defaults to release mode (use --debug for debug
  builds)

#### Pane Focus and Rename Fixes

- Fixed: Rename field now dismisses when clicking elsewhere (was blocking
  clicks)
- Fixed: Tab key during rename cancels rename and switches panes
- Fixed: Clicking a file in inactive pane now activates that pane
- Fixed: Click-on-file no longer flashes old selection before new one
- Changed: Active pane now indicated by accent-colored tab underline (gray when
  inactive)

#### Quick Open and Preferences Improvements

- Fixed: Quick Open now finds iCloud Drive items (was missing due to metadata
  API issue)
- Added: "Include hidden files in Quick Open" setting in Preferences > General
- Changed: Quick Open shows 20 results (was 10), fetches up to 100 from
  Spotlight
- Changed: Cmd-W now closes Preferences window when frontmost, otherwise closes
  tab

### 260110

#### DMG and Eject Fixes

- Fixed: Double-click/Enter on DMG files now mounts them (macOS Sequoia
  workaround)
- Fixed: Ejecting volumes no longer blocks UI (async operation)
- Fixed: Sidebar updates when volumes mount/unmount
- Fixed: Keyboard input after clicking sidebar favorites (focus restoration)
- Added: FileOpenHelper with hdiutil-based disk image mounting
- Added: 14 unit tests for disk image detection

#### Sidebar Margins

- Fixed: Sidebar items now have balanced 10px left/right margins
- Fixed: Capacity label properly aligns to right edge when no eject button

#### Sidebar Fixes

- Fixed: Eject now works for sparsebundles and other removable volumes
- Fixed: Split position between panes persists across app restarts
- Fixed: Build script creates single app (no Spotlight duplicate)

#### Sidebar

- Added: Collapsible sidebar with Devices and Favorites sections
- Added: Devices section shows mounted volumes with capacity indicators
- Added: Click device/favorite to navigate active pane
- Added: Right-click device to eject (for ejectable volumes)
- Added: Default favorites: Home, Applications, Documents, Downloads
- Added: Drag folders from file list to add to Favorites
- Added: Drag to reorder Favorites
- Added: Right-click favorite to remove from Favorites
- Added: Toggle Sidebar menu item (View menu) with Cmd-0 shortcut (customizable)
- Added: Sidebar visibility and favorites persist across app restarts

### 260109

#### Focus and Copy Selection

- Fixed: Window now restores focus to active pane when tabbing back to app
- Changed: Copy to other pane now selects copied files in destination pane

#### Package Handling and Move Selection

- Added: Packages (.app, .sparsebundle, etc.) now open on Enter/double-click
  instead of navigating into them
- Added: "Show Package Contents" in File menu and context menu to navigate
  into packages
- Added: Packages sort with files, not folders
- Changed: App/package icons keep their original appearance when selected (no
  lightening effect)
- Changed: Move to other pane now selects moved files in destination pane
- Changed: build.sh installs to ~/Applications by default (use --no-install to
  skip)

#### Quick Open Fix

- Fixed: Quick Open now finds items in iCloud Drive (removed overly aggressive
  Library filter)

#### Menu Polish

- Changed: View menu tab items show just folder name (Safari/Finder style), not
  "Tab N. name"
- Changed: Status Bar menu item swaps between "Show/Hide Status Bar" (macOS HIG
  pattern)
- Changed: Toggle Hidden Files moved to same section as Status Bar
- Removed: Full screen support (green button, menu item, Ctrl+Cmd+F)
- Fixed: Shift+Up/Down selection now works correctly with anchor/cursor
  pattern

#### Status Bar and Menu Improvements

- Added: Finder-style status bar at bottom of each pane (item count, selection
  count, size selected, hidden count, available disk space)
- Added: Toggle status bar via View menu (setting persists)
- Added: Dynamic tab items in View menu showing "Tab 1. foldername" for
  existing tabs only
- Added: Next/Previous Tab in Go menu (Ctrl+Tab / Ctrl+Shift+Tab)
- Changed: Folder icons brighter in dark mode for better visibility
- Changed: Tab without modifiers switches pane; Ctrl+Tab switches tabs
- Added: /remember skill for refreshing project context

### 260108

#### Fix Git Status for Files with Special Characters

- Fixed: Git status markers now appear for files with spaces or special
  characters in names
- Fixed: Untracked marker visibility improved (brighter in dark mode)
- Changed: Git status bar moved closer to file icon

#### Release Script and Documentation

- Added: Release script (resources/scripts/release.sh) for building, notarizing,
  and tagging
- Added: RELEASING.md with public repo sync and release workflow

#### Tab Reorder and Folder Navigation Selection

- Added: Tab reordering via drag and drop (including to rightmost position)
- Added: Selection preserved when navigating up (Cmd+Up) - folder you left
  stays selected
- Fixed: Tab drag coordinate conversion for scroll view offset
- Fixed: Double-adjustment bug in tab reorder destination index

#### Open Folder from External Sources

- Added: Open folder handler in AppDelegate (`application(_:open:)`)
- Added: `openFolder(_:)` method in MainSplitViewController
- Note: Attempted DefaultFolder X integration (Finder-click) but unsuccessful.
  Tried: AppleScript scripting dictionary (NSAppleScriptEnabled + .sdef),
  CFBundleDocumentTypes folder handler, setting window.representedURL for
  AXDocument attribute, bundle ID impersonation. None worked - DefaultFolder X
  appears to use hardcoded app detection beyond AXDocument.

#### Prepare for Open Source Release

- Added: MIT license
- Added: Public README with features, build instructions, keyboard shortcuts
- Added: Screenshot for README
- Changed: iCloud breadcrumbs now start at "iCloud Drive" (removed "Users"
  prefix)
- Changed: Git history rewritten with detours-app author
- Removed: PROJECT.md, AGENTS.md (moved to .claude/CLAUDE.local.md, gitignored)
- Removed: detour.png icon sheet (redundant with AppIcon.iconset)

#### Rename Detour to Detours

- Changed: App renamed from Detour to Detours (naming conflict)
- Changed: Bundle ID from com.detour.app to com.detours.app
- Changed: GitHub repo renamed
- Changed: All source files, tests, docs, and build scripts updated

#### Stage 6 Complete - Phase 6 Git Status & Phase 7 Polish

- Added: Git status indicators (2px colored bars in left gutter)
- Added: GitStatusProvider actor with 5-second caching
- Added: GitSettingsView with enable toggle and color preview
- Added: Modified (amber), Staged (green), Untracked (gray), Conflict (red)
  indicators
- Added: 6 GitStatusTests + 4 ThemeManager tests (26 total preference tests)
- Fixed: Session restore now sets first responder to correct pane
- Changed: File list cells have 8px left gutter for git status bar

#### Stage 6 Preferences - Phase 5 Keyboard Shortcuts

- Added: ShortcutManager for customizable keyboard shortcuts
- Added: ShortcutRecorder view for capturing key combinations
- Added: Shortcuts settings pane with all 11 customizable actions
- Added: Open in Editor action (F4 default, opens in TextEdit)
- Added: Per-shortcut reset button to restore default
- Added: Menu items update dynamically when shortcuts change
- Added: 4 new ShortcutManager tests
- Changed: FileListViewController now uses ShortcutManager for customizable
  shortcuts
- Fixed: testTableViewNextResponderIsViewController test (checks view hierarchy
  instead of responder chain)

#### Preferences Window Polish

- Added: Preferences window is now resizable (500-900px wide, 350-800px tall)
- Added: Window position and size persists across app restarts
- Added: Expanded font selection with proportional fonts (SF Pro, Avenir,
  Helvetica, etc.)
- Fixed: Content no longer scrolls over window title bar (container view
  clipping)
- Changed: Renamed Theme.monoFont to fontName (supports proportional fonts)

### 260107

#### Stage 6 Preferences - Phase 4 Appearance (continued)

- Fixed: Column headers now use themed text colors (custom ThemedHeaderCell)
- Fixed: Breadcrumbs/path control now use themed text colors
- Fixed: SF Symbol icons (home, iCloud, back, forward, +) now use themed colors
  via paletteColors
- Fixed: Banded rows now extend to bottom of panel (not just to last row)

#### Stage 6 Preferences - Phase 4 Appearance

- Added: Theme system with ThemeManager singleton
- Added: Four built-in themes: Light, Dark, Foolscap (warm cream/Courier),
  Drafting (cool blue/Menlo)
- Added: Custom theme editor with 8 color pickers + font picker
- Added: Font size stepper (10-16px)
- Added: Live theme preview in Appearance settings
- Added: Theme colors applied to file list, tab bar, path bar, and window
- Changed: BandedTableView now uses theme colors for row backgrounds
- Changed: File list cells use theme fonts and colors

#### Stage 6 Preferences (Phases 1-3)

- Added: Preferences window with Cmd-, shortcut
- Added: Settings infrastructure with UserDefaults persistence
- Added: General settings: restore session toggle, show hidden files default
- Added: NavigationSplitView with General, Appearance, Shortcuts, Git sections
- Added: 11 unit tests for Settings, SettingsManager, KeyCombo, CodableColor

#### Stage 6 Spec

- Added: Stage 6 Preferences & Customization spec
  (`260107-stage6-preferences.md`)
- Added: Preferences window design (General, Appearance, Shortcuts, Git
  sections)
- Added: Keyboard shortcut customization for FM-specific actions
- Added: Four built-in themes: Light, Dark, Foolscap (warm/Courier), Drafting
  (cool/Menlo)
- Added: Custom theme support with color and font pickers
- Added: Git status indicators (2px vertical bars in left gutter)

#### Roadmap Reorganization

- Changed: Stage 6 is now Preferences & Customization (preferences window,
  shortcuts, theming, git indicators)
- Changed: Stage 7 is now Folder Expansion (moved from Stage 6)
- Removed: Icon view and performance optimization from roadmap (not needed)

#### UI Improvements

- Added: Refresh indicator (spinner) when pressing Cmd-R
- Added: Cmd-1 through Cmd-9 for direct tab selection
- Added: Cmd-Enter in Quick Open to reveal file in enclosing folder
- Changed: Breadcrumbs no longer show leading "/" (cleaner look)
- Changed: Quick Open legend font larger and more readable
- Fixed: Refresh now preserves file selection instead of jumping to first item

#### Folder Sizes

- Added: Folders now show calculated size in Size column
- Added: Async folder size calculation (UI stays responsive)
- Added: Size cache to avoid recalculation when returning to directories

#### Scrolling Fix and iCloud Breadcrumbs

- Fixed: Mouse/trackpad scrolling now works in file list panes
- Fixed: Breadcrumbs show friendly iCloud names (iCloud Drive, Shared) instead
  of raw paths
- Fixed: Breadcrumbs collapse ~/Library/Mobile Documents prefix for cleaner
  display

#### Quick Open Spotlight Integration

- Changed: Quick Open now uses Spotlight (MDQuery) for instant search across
  entire disk
- Changed: Quick Open panel is now a clean floating panel (no popover arrow)
- Changed: Quick Open panel wider (700px) with SF Mono font to match file list
- Changed: Placeholder text changed to "Quick Open..."
- Updated: PROJECT.md with standard repo structure and code signing docs
- Moved: Detours.entitlements to project root

### 260106

#### UX Fixes

- Added: Cmd-Left/Right for back/forward navigation
- Fixed: Split view divider now easier to grab (expanded hit area)
- Fixed: Breadcrumb path control no longer shows folder icons (saves space)
- Fixed: Breadcrumb compresses gracefully when pane is narrow
- Fixed: Breadcrumb no longer shows focus ring when clicked

#### Stage 4 Quick Navigation (Cmd-P)

- Added: Quick navigation popover (Cmd-P) for fast directory access
- Added: Frecency tracking - frequently/recently visited directories rank
  higher
- Added: Filesystem search across Documents, Downloads, Desktop, dev, iCloud
- Added: Go menu with Quick Open, Back, Forward, Enclosing Folder, Refresh
- Added: Star icon for frecent directories in results
- Added: Tab autocomplete in quick nav popover
- Added: 17 new tests for frecency and quick nav functionality
- Changed: Search uses substring matching (not fuzzy) for accurate results

#### UX Polish and Visual Refinements

- Added: Teal accent color for file selection, tab highlight, and folder icons
- Added: iCloud download status icon for not-downloaded files
- Added: Get Info panel (Cmd-I) - opens Finder info window positioned left of
  Detours
- Added: Copy Path to clipboard (Cmd-Option-C)
- Added: Show in Finder action (File menu)
- Added: Undo support for rename operations (Cmd-Z)
- Added: Shift-Arrow selection for extending file selection
- Added: Info windows close automatically when Detours quits
- Added: 6 new tests for Get Info, Copy Path, and menu validation
- Changed: Folder icons tinted with teal accent color
- Changed: Lighter file list background (improved readability)
- Changed: Both panes refresh after paste/move if viewing affected directories
- Changed: Info windows cascade down and left, accounting for existing windows
- Fixed: Get Info no longer reveals in Finder first

#### iCloud Drive Improvements

- Added: iCloud button navigates to Mobile Documents (iCloud Drive root)
- Added: Localized names for iCloud app folders (e.g., "Automator" instead of
  "com~apple~Automator")
- Added: "Shared by X" label shown for iCloud shared items
- Added: "Shared" display name for com~apple~CloudDocs folder
- Changed: Navigating into iCloud app containers skips to Documents subfolder
  automatically
- Changed: Cmd-Up from iCloud container goes directly to Mobile Documents
- Changed: Cmd-Up stops at Mobile Documents (treats it as iCloud root)

#### Directory Watching and Session Persistence

- Added: Directory watcher - file list auto-refreshes on external changes
- Added: Persist selections per tab across app restart
- Added: Persist active pane across app restart
- Changed: Active pane indicator now Marta-style (only active pane shows blue
  selection, inactive shows nothing)
- Fixed: Clicking empty space in file list activates pane without clearing
  selection
- Fixed: Paste menu item validates clipboard files still exist

#### Implement Stage 3 File Operations

- Added: File operations - copy (Cmd-C), cut (Cmd-X), paste (Cmd-V), duplicate
  (Cmd-D)
- Added: Delete to trash (Cmd-Delete)
- Added: New folder (Cmd-Shift-N)
- Added: Inline rename (F2 or Shift-Enter)
- Added: Move to other pane (F6)
- Added: F-key shortcuts (F5 copy, F7 new folder, F8 delete)
- Added: Cut items appear dimmed (50% opacity)
- Added: Progress window for operations with >5 items
- Added: Conflict resolution dialog (Skip/Replace/Keep Both)
- Added: Error alerts for failed operations
- Added: Test infrastructure with 53 unit tests
- Added: `src/Detours/Operations/` module with ClipboardManager, FileOperationQueue,
  RenameController
- Added: `Tests/` directory with test suite
- Changed: Edit menu now has file operation items
- Changed: File menu now has New Folder item

### 260105

#### Lazy Tab Loading and Keyboard Refresh

- Changed: Tabs lazy-load directories only when selected (improves startup with
  many tabs)
- Changed: Cmd-R refresh now handled at table view level for reliable focus
  handling

#### Add Navigation UI and Session Persistence

- Added: Back/forward buttons in tab bar for navigation history
- Added: Path bar with breadcrumb navigation under tabs (24px height)
- Added: Home and iCloud Drive shortcut buttons in path bar
- Added: Session persistence - tabs restore per pane on launch
- Added: Cmd-R shortcut to refresh current directory
- Added: Banded rows (alternating subtle background) in file list
- Added: Codesigning during build for stable TCC identity (avoids repeated
  permission prompts)
- Changed: File list uses `BandedTableView` subclass for alternating row
  colors

#### Implement Stage 2 Tabs

- Added: Finder-style tabs per pane with tab bar (32px height)
- Added: Tab model (`PaneTab`) with independent navigation history per tab
- Added: Tab keyboard shortcuts (Cmd-T new, Cmd-W close, Cmd-Shift-[/]
  switch)
- Added: Cmd-Shift-Down to open folder in new tab
- Added: Tab drag-and-drop within pane (reorder) and between panes (move)
- Added: Tab bar with close buttons on hover, accent border for active tab
- Added: AGENTS.md with repository guidelines for AI agents
- Added: Debug build script (`scripts/build.sh`) for faster iteration
- Changed: Pane architecture refactored - PaneViewController now manages tabs
- Changed: Navigation history moved from pane level to tab level
- Changed: Cmd-W closes tab (not window), Cmd-Shift-W closes window

#### Implement Stage 1 Foundation

- Added: Working dual-pane file manager app
- Added: Swift Package Manager project structure (no Xcode required)
- Added: File list with NSTableView (Name, Size, Date columns)
- Added: Keyboard navigation (arrows, Enter, Cmd-Up, Cmd-Left/Right, Tab,
  type-to-select)
- Added: Navigation history per pane (back/forward)
- Added: Active pane indicator (darker background)
- Added: Persistent split position across relaunches
- Added: App icon (liquid glass style)
- Added: Build script (`scripts/build-app.sh`)

#### Add README and PROJECT.md

- Added: README.md with project overview
- Added: PROJECT.md with AI agent rules (code style, project structure,
  conventions)

#### Add Stage 1 Foundation Spec

- Added: Stage 1 foundation spec (`260105-stage1-foundation.md`) detailing
  initial project setup, dual-pane window, file list, and keyboard navigation
- Changed: Renamed overview spec from `250105-` to `260105-` prefix (correct
  year)
