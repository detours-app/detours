<!-- lint-ignore: max-lines -- one complete user manual feeds the single-page HTML guide and its navigation. -->

# Detours User Guide

Detours is a keyboard-first file manager for the Mac. Work in two panes with tabs, jump to a file, look inside it and search inside documents.

1. [Two panes, tabs, all by keyboard](#the-window)
2. [Jump to a file, even on a server](#quick-open)
3. [Look inside a file](#previews-space)
4. [Search inside documents](#find-in-files)
5. [See what changed in Git](#git)
6. [Edit server files on your Mac](#work-on-a-server)
7. [Open an encrypted disk image](#disk-images)
8. [Copy to the other pane with one key](#copy-and-move)
9. [Undo a delete, even on a server](#undo-and-redo)
10. [New year, same folders](#copy-a-folder-structure-without-its-files)
11. [Send an archive with a password](#create-an-archive)
12. [Lock the disk image again](#disk-images)

This guide covers Detours 1.23. It names the shortcut first and the menu command in brackets. You can change the main shortcuts in Preferences. Click a picture to enlarge it.

![Two panes with three tabs each](assets/window.png)

## Getting started

### Install Detours

1. Open the [latest release](https://github.com/detours-app/detours/releases/latest) on GitHub. Under **Assets**, click the file that ends in .dmg.
2. Open the downloaded file and drag Detours to Applications.
3. Open Detours from Applications.

You can also install it with Homebrew.

```sh
brew install --cask detours-app/tap/detours
```

You only need to do this once. The second time you open Detours, it asks whether it may check for new versions every day. If you agree, it tells you about each one and installs it when you say so. You can also choose **Detours > Check for Updates** at any time. [More about updates](#updates)

If you have version 1.21 or older, install the new version once in the same way.

You need macOS 14 Sonoma or later, on a Mac with Apple silicon or an Intel processor.

### When macOS asks for permission

The first time you open Desktop, Documents, Downloads, an external disk or a network share, macOS asks whether Detours may use it. Choose **Allow**, or that folder stays closed to Detours. To change your answer, open System Settings > Privacy & Security > Files & Folders.

### Your first copy

Try it with a file you do not need.

1. Detours starts in your home folder. Select **Downloads** with the arrow keys and press **Return** to open it.
2. Press **Tab** to go to the right pane and open **Documents** in the same way.
3. Press **Tab** again to go back, select the file and press **F5**.

The file is now in both folders, and Detours selects the copy. **F6** moves a file instead. If a folder is selected in the other pane, the file goes into that folder.

To undo the copy, press **Command-Z** in the tab where you pressed F5.

If a function key changes the brightness or the sound instead, hold **Fn** or the globe key as well.

### The same copy with the mouse

Hold **Option** and drag the file to an empty place in the other pane. Without Option, Detours moves a file when both folders are on the same disk. To undo it, click in the pane that received the file and press **Command-Z**.

## The window

![The parts of the window](assets/window-parts.png)

1. **Sidebar.** It lists your favorites, disks, SSH servers and network shares. Drag a folder into Favorites to add it, and right-click it to remove it. To eject a disk or share, click the button beside it. **Command-0** hides or shows the sidebar.
2. **Active tab.** The coloured line shows which pane you are working in. Press **Tab** or click in the other pane to change.
3. **New tab.** Press **Command-T** or click the button. Each pane has its own tabs. Drag them to change their order or to move them to the other pane.
4. **Home and iCloud Drive.** These buttons open the two folders.
5. **Path.** It shows where you are. Click a folder in it to go there. On your Mac, you can also right-click a folder to copy its path, or drag it into Terminal.
6. **Back and forward.** Press **Command-Left** and **Command-Right**, or click the arrows.
7. **Column headings.** Click one to sort by name, size or date. Click it again to reverse the order.
8. **Status bar.** It shows how many items you have selected and their size. On your Mac it also shows the free space and how many files are hidden. During a longer copy, click the progress bar for details or to cancel.

Drag the line between the panes to resize them. **View > Equalize Panes** makes them the same width.

## Getting around

Move through the list with the arrow keys and press **Return** to open a folder or file. **Command-Up** takes you to the folder above. With the mouse, double-click a folder to open it and click a folder in the path to go back up.

- **Look into a folder without leaving the list.** Press **Right Arrow** to expand it and **Left Arrow** to collapse it, or click the arrow beside it.
- **Select several items.** Hold **Shift** and press **Up** or **Down**, or hold **Shift** or **Command** while you click.
- **Jump to a name.** Type its first letters.
- **See hidden files.** Press **Command-Shift-period** (View > Show or Hide Hidden Files). This applies to the current tab.
- **Look inside an app.** Select it and choose **File > Show Package Contents**.
- **Refresh the list.** Press **Command-R** (Go > Refresh).

The next time you start Detours, it opens your tabs again and reconnects those on saved SSH servers. If you prefer to start in your home folder, turn off **Reopen tabs when Detours starts** in Preferences > General.

### iCloud Drive

iCloud app folders have their usual names, such as Pages. Open **Shared** to see what you have shared and what others have shared with you. You can change files inside a shared folder, but you cannot paste, rename or delete anything directly in Shared.

## Finding files

| You are looking for | Use |
| --- | --- |
| A name in the list in front of you | Filter |
| A file or folder by its name | Quick Open |
| Words inside your documents | Find in Files |

### Filter the list

Press **Command-F** (Edit > Filter) and type part of a name. The list shows only matching names and the folders that contain them. The filter looks only in this list and the folders you have expanded in it. Press **Escape** to clear the text and again to close the filter.

### Quick Open

You remember that the name contains Budget, but not where the file is.

1. Press **Command-P** (Go > Quick Open).
2. Type `budget`.
3. Select the file with the arrow keys and press **Return**, or click it.

![Quick Open finds a file by part of its name](assets/quick-open.png)

Return opens the file. To see it in its folder instead, press **Command-Return**.

In a tab on an SSH server, Quick Open searches that server and shows the file in its folder. On a Windows server it searches only the current folder and its subfolders.

Before you type, Quick Open lists the folders you use most. Press **Control-R** to use an earlier search again. To include hidden files on your Mac, turn that on in Preferences > General.

### Find in Files

You remember words from a document, but not its name.

1. Open the folder you want to search. Its subfolders are included.
2. Press **Command-Shift-F** (Go > Find in Files).
3. Type the words, such as `notice period`. Matches appear while you type.
4. Press **Down** to select a result, then **Space** to read it with the words highlighted. Press **Return** to open the file.

![Find in Files shows the words in each document](assets/find-in-files.png)

Find in Files reads text files, PDFs, Word documents, Excel workbooks and PowerPoint presentations. It cannot search scanned pages without text, old .doc, .xls and .ppt files, or files inside archives. It stops after 1,000 matching files. To include hidden files, show them in the tab first.

On an SSH server the search runs there. A file is downloaded only when you preview or open it.

## Previews (Space)

Select a file and press **Space** to look inside without opening another app. Press **Up** or **Down** for the previous or next file. **Space** or **Escape** closes the preview.

| File | What you see |
| --- | --- |
| PDF | All pages, with thumbnails beside them if there are several |
| Word (.docx) | Text, headings, lists and tables, but not pictures |
| Excel (.xlsx) | The first visible worksheet |
| CSV and other tables | A table with fixed column headings |
| Markdown and HTML | The formatted page, or its source |
| Code and text | The text, with colours for code. Of a very large file, only the beginning and the end |
| Images | The picture |

Other files open in the macOS preview. Press **Option-P** to see any file there.

![A CSV file shown as a table](assets/preview-data.png)

- **Find text.** Press **Command-F** to search the text you see, then **Command-G** for the next match.
- **Move through the pages of a PDF.** Press **Tab**, then **Up** or **Down**. Press **Tab** again to go back to your files.
- **Wrap long lines.** Press **Option-W**.

![A PDF with page thumbnails](assets/preview-pdf.png)

A file on a server is downloaded for the preview, up to 100 MB.

## Working with files

The menu command is in brackets. You also find most commands when you right-click a file.

### Copy and move

- **To the other pane.** **F5** copies and **F6** moves the selection. If a folder is selected there, the files go into it.
- **Copy and paste.** Press **Command-C** to copy or **Command-X** to cut, then **Command-V** to paste (Edit menu). If one folder is selected when you paste, the files go into it. If a file is selected, they go into the folder that file is in.
- **Drag** files to the other pane. On the same disk or SSH server, Detours moves them. Anywhere else, it copies them. Hold **Option** to copy or **Command** to move.

You can also drag attachments from Mail into a folder on your Mac. You can go on working during a long copy. If you quit, Detours asks whether to finish it first.

### If the name already exists

Detours asks what to do. If you are not sure, choose **Keep Both**.

| Choice | What happens |
| --- | --- |
| Keep Both | You keep the old file. The new one gets another name, such as Report copy.pdf |
| Replace | The new file takes the place of the old one |
| Skip | This file is not copied |
| Stop | Nothing more is copied. Files copied before stay |

Select **Apply to All** to use your answer for the rest. If you copy a file into its own folder, the copy gets a new name without a question.

### Rename

1. Select the item and press **F2** or **Shift-Return**.
2. Type the new name.
3. Press **Return** to save it, or **Escape** to keep the old name.

![Typing a new name in the list](assets/rename.png)

### Create a file or folder

Press **F7** or **Command-Shift-N** (File > New Folder) for a folder and **Command-Option-N** (File > New File > Text File) for a text file. The New File menu has more kinds.

On your Mac, **Command-D** (File > Duplicate) copies the selected items beside the originals.

### Copy a folder structure without its files

Right-click a folder on your Mac and choose **Duplicate Structure**. Detours creates the same folders without the files. It can also change the year in the names, such as from 2026 to 2027.

### Delete

Press **Command-Delete** or **F8** (File > Move to Trash). **Command-Option-Delete** (File > Delete Immediately) deletes permanently, after asking. You cannot undo that.

Some external disks and network shares have no Trash. Detours then asks before it deletes anything permanently. Choose **Cancel** to keep the files. You may also be unable to undo a copy to such a disk.

### Undo and redo

Press **Command-Z** (Edit > Undo) in the tab where you made the change. After dragging, that is the tab that received the files. This takes back your last copy, move, rename, new item or move to the Trash. **Command-Shift-Z** (Edit > Redo) does it again. Both work on a server too. Each tab has its own history.

Undo never overwrites a file. If another item has taken the old name, Detours adds a number to the restored file on your Mac. On a server, rename the other item first.

### Open With, Share and Get Info

Right-click a file for these commands.

- **Open With** lists the apps that can open everything you selected.
- **Share** sends files with AirDrop and other services, from your Mac only.
- **Get Info** (**Command-I**) shows size, dates and kind.
- **Copy Path** (**Command-Option-C**) copies the full path in quotes, ready for Terminal.

### Disk images

Select a .dmg, .iso, .sparseimage or .sparsebundle file and press **Return**. If it is encrypted, macOS asks for the password. Detours then shows the files inside. When you are done, click the eject button beside it in the sidebar. An encrypted disk image is then locked again.

## Archives and encryption

### Create an archive

1. Select the files and press **Command-Shift-A** (File > Archive).
2. Enter a name without an ending and choose a format. Without a password, **ZIP** opens almost everywhere and **7Z** is usually smaller.
3. To protect the archive, turn on **Encrypt with password**.
4. Click **Archive**.

The archive appears beside your files, which stay where they are. To send it, select it and choose **File > Share**. Detours can also create TAR.GZ, TAR.BZ2 and TAR.XZ, without a password.

### Choose the protection

Send the password separately, such as by phone. Which kind to choose depends on who receives the archive.

| The recipient | Choose | Good to know |
| --- | --- | --- |
| Uses a Mac | ZIP, Strong protection | File names stay visible |
| Uses Windows and can install 7-Zip | 7Z | Also hides the file names |
| Can use only Windows Explorer | ZIP, Works on older systems | Easy to crack, so not for confidential files |

You choose the ZIP protection on your Mac, and Detours remembers it. Mac and Linux servers always use strong protection.

A strong ZIP password can have up to 99 letters, digits, spaces and symbols, without accents or emoji. For the older kind the limit is 80 characters, or fewer with accents or non-Latin letters. Choose 7Z for a longer password. Detours never saves the password of an archive.

### Extract an archive

Select it and press **Return** or **Command-Shift-E** (File > Extract Here). Detours extracts ZIP, 7Z, RAR, TAR.GZ, TAR.BZ2 and TAR.XZ archives beside the original and asks for a password if it needs one.

If a RAR archive has several parts, keep them all in one folder and open any one of them.

## Network shares

A network share is a folder on another computer, such as an office server or a NAS. Your Mac uses it like a disk.

1. Click a server under **Network shares** in the sidebar. You can also choose **File > Connect to Network Share**, type an address and click **Connect**.
2. Enter your username and password if Detours asks for them.
3. Decide whether your Mac may keep the password. **Remember in Keychain** is on at first. Your Mac asks for Touch ID or your Mac password when Detours uses it.
4. Click **Connect**, choose a share and click **Open**. If there is only one, it opens right away. If Detours cannot get the list, type the name of the share.

![Signing in to a network share](assets/share-login.png)

To remove a saved password, right-click the server in the sidebar and choose **Forget Password**.

An address such as `office/Docs` opens the share Docs on the server office directly. This is for Windows sharing (SMB). An NFS address looks like `nfs://server/export` and works without a password.

If the sidebar says that access to the local network is denied, click that message and allow Detours.

## SSH servers

SSH is mostly used by developers and administrators, to work on web servers for example. For a shared office folder, use a [network share](#network-shares).

Detours signs in with an SSH key, not with a password. Before you start, make sure that you can sign in from Terminal without typing the password of the account. Whoever runs the server can tell you whether it is [supported](#supported-ssh-servers).

### Add a server

1. Press **Command-K** (File > Add SSH Server).
2. Type a name from your SSH configuration, or an address such as `anna@server.example`.
3. Press **Return**. The server appears in the sidebar, only in Detours.

The first time, Detours may show the server's fingerprint. Compare it with the one from your administrator before you choose **Trust Server**. If Detours later says that the fingerprint has changed and you do not expect that, choose **Disconnect**.

On Linux and Mac servers, Detours puts a small helper program into the folder `~/.detours-server` and keeps it up to date. Windows servers do not need it.

### Work on a server

Use the same commands and shortcuts as on your Mac. Copy between your Mac and a server, or between two servers, with F5 or by dragging.

- **Edit a file.** Press **Return** or choose **Open With**. Leave Detours open while you edit. When you save, it sends the file back to the server. If the file on the server has changed as well, **Keep Mine** replaces it with your version, **Keep Server Copy** leaves it as it is, and **Cancel** lets you decide later.
- **Only on your Mac.** Duplicate, Duplicate Structure, Share and Reveal in Finder do not work on a server. Drag a file to your Mac first.
- **Symbolic links.** If you copy a link to another computer, Detours copies the file or folder it points to. Inside a copied folder, links to items in the same folder stay links.
- **Archives on Windows servers.** ZIP and compressed TAR archives work. 7Z and RAR need [7-Zip](https://www.7-zip.org/download.html) on the server. To open a ZIP or 7Z with a password, copy it to your Mac.
- **Large files on Windows servers.** To send or fetch files over 1 MB, the server needs SFTP.

### Remove a server

Right-click the server in the sidebar and choose **Remove from Sidebar**, or click the minus button beside it. Then click **Remove**. Detours disconnects, and tabs on that server go back to folders on your Mac. Nothing is deleted on the server.

### Deleted files on a server

A server has its own Trash. Files you delete there do not go to the Trash on your Mac.

To bring them back, press **Command-Z** in the tab where you deleted them. Later, choose **Window > Server Activity** and select the deletion to see where the files are. **Help > About Server Trash** explains more.

### If the connection drops

Detours tries to reconnect for up to a minute. The list you see may be out of date until then. If it stops trying, click **Reconnect** or **Try Again** above the list.

If the connection dropped during a copy or another change, look at the files before you repeat it.

1. Choose **Window > Server Activity** and select the change.
2. If you see **Check Result**, click it. Detours looks at the server and tells you what was finished, without repeating anything.
3. To reverse what was finished, click **Undo Completed Changes** if it is available.

### Supported SSH servers

This list is about the server. Detours itself runs on every Mac with macOS 14 or later.

- **Linux** on x86_64 processors, with glibc 2.34 or later and libgcc_s. Examples are Ubuntu 22.04, Debian 12 and Rocky Linux 9. Alpine Linux does not work.
- **Intel Macs** with macOS 14 or later.
- **Windows** with OpenSSH, and Windows PowerShell as the default shell.

Detours cannot connect over SSH to servers with ARM processors, Macs with Apple silicon or BSD.

## Git

Git records the changes in software projects. If you do not use it, you will not see these marks. In a folder with a Git repository, a mark behind a file name shows its state, on your Mac and on servers.

| Mark | Meaning |
| --- | --- |
| ● Orange circle | Has changes that are not staged |
| ■ Green square | Staged for the next commit |
| ○ Grey ring | New, not tracked by Git |
| ◆ Red diamond | In conflict |

If a mark looks out of date, press **Command-R**. You can turn the marks off in Preferences > Git.

## Preferences

Press **Command-comma** (Detours > Preferences).

- **General.** What Detours restores at the start, hidden files, folders in the list, line wrapping and updates.
- **Appearance.** Light, dark or the setting of your Mac, font size, row spacing, shaded rows and the date format. With a date format of `d. MMM H:mm`, a date looks like 21. Jan 14:30.
- **Shortcuts.** Click a shortcut and press the new keys. **Escape** cancels, and **Delete** brings back the original. **Restore Defaults** resets them all.
- **Git.** Turns the marks on or off.

Detours uses the accent colour of your Mac. If that is Multicolour, it uses its own teal.

## Updates

On its second start, Detours asks whether it may look for new versions once a day, unless you have already chosen. If you agree, it tells you about a new version, shows what has changed and installs it when you want.

- Choose **Detours > Check for Updates** to look right away.
- In Preferences > General you can turn the daily check on or off. While it is on, you can also let Detours install new versions when you quit.

Detours checks the signature of each update before it installs it. The check sends only the version numbers of Detours and its updater to GitHub, never your files.

## Getting help

To open this guide from the app, choose **Help > Detours User Guide**.

[Report a problem or suggest something](https://github.com/detours-app/detours/issues) on GitHub. The [release notes](https://github.com/detours-app/detours/releases) list what has changed.

## Keyboard shortcuts reference

In menus, ⌘ is Command, ⌥ is Option, ⌃ is Control and ⇧ is Shift. These are the original shortcuts. If you have changed one, yours applies.

### Move around

| Action | Shortcut |
| --- | --- |
| Switch pane | Tab |
| Open | Return, Command-O or Command-Down |
| First / last item | Home / End |
| One page up / down | Page Up / Page Down |
| Extend the selection | Shift-Up / Shift-Down |
| Select all | Command-A |
| Enclosing folder | Command-Up |
| Back / Forward | Command-Left / Command-Right |
| Expand / collapse folder | Right Arrow / Left Arrow |
| Expand / collapse with all subfolders, on a disk of your Mac | Shift-Option-Right / Shift-Option-Left |
| Quick Open | Command-P |
| Find in Files | Command-Shift-F |
| Filter | Command-F or / |
| Refresh | Command-R |
| Add SSH Server | Command-K |
| Preferences | Command-comma |

### Tabs and window

| Action | Shortcut |
| --- | --- |
| New tab | Command-T |
| Close tab | Command-W |
| Next / previous tab | Option-Right / Option-Left, or Control-Tab / Control-Shift-Tab |
| Tab 1 to 9 | Command-1 to Command-9 |
| Open folder in a new tab | Command-Shift-Down |
| Show or hide sidebar | Command-0 |
| Show or hide hidden files | Command-Shift-period |
| Equalize panes | Control-Command-= |
| Close window | Command-Shift-W |

### Files

| Action | Shortcut |
| --- | --- |
| Copy / move to the other pane | F5 / F6 |
| Copy / cut / paste | Command-C / Command-X / Command-V |
| Duplicate | Command-D |
| Rename | F2 or Shift-Return |
| New folder | F7 or Command-Shift-N |
| New text file | Command-Option-N |
| Move to Trash | Command-Delete or F8 |
| Delete immediately | Command-Option-Delete |
| Undo / redo | Command-Z / Command-Shift-Z |
| Archive / extract | Command-Shift-A / Command-Shift-E |
| Get Info | Command-I |
| Copy Path | Command-Option-C |
| Open in TextEdit (on a server, in the usual app) | F4 |

### Preview

| Action | Shortcut |
| --- | --- |
| Open or close | Space |
| Find text | Command-F |
| Next / previous match | Command-G / Command-Shift-G |
| Wrap lines | Option-W |
| macOS preview | Option-P |
