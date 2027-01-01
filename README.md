<p align="center">
  <img src="resources/icons/Detours.png" width="112" alt="Detours d icon">
</p>

<h1 align="center">Detours File Manager</h1>

Detours is a keyboard-first file manager for the Mac. Work in two panes with tabs, jump to a file, look inside it and search inside documents. Copy or move files to the other pane with one key, edit server files on your Mac, see what changed in Git and undo a delete, even on a server. Open encrypted disk images and lock them again, reuse last year's folders without the files and send archives with a password.

<p align="center">
  <a href="https://github.com/detours-app/detours/releases/latest"><strong>Download for macOS</strong></a> ·
  <a href="https://detours-app.github.io/detours/USER_GUIDE.html">User guide</a> ·
  <a href="https://github.com/detours-app/detours/releases">Release notes</a>
  <br>
  <sub>Free and open source · macOS 14 Sonoma or later</sub>
</p>

> I wanted all of this in one Mac file manager. I couldn't find one, so I built it.

<p align="center">
  <a href="https://detours-app.github.io/detours/"><img src="resources/docs/assets/clip.jpg" width="900" alt="Watch twelve things Detours does, in under two minutes"></a>
  <br>
  <sub>Watch the silent clip (106 seconds).</sub>
</p>

![Detours with invoices in one pane and a Git project in the other](resources/docs/assets/screenshot.png)

## Two panes, tabs, all by keyboard

Press **Tab** to switch panes, **Command-T** to open a tab and **Return** to open a folder. Expand folders in the list or press **Command-F** to filter by name. Detours remembers your tabs.

For a network share, choose **File > Connect to Network Share**. For an SSH server, press **Command-K** (File > Add SSH Server).

<p align="center"><img src="resources/docs/assets/add-remote-host.png" width="540" alt="Add SSH Server showing saved connections"></p>

Detours sets up a small helper on Mac and Linux servers only. Check the [server requirements](https://detours-app.github.io/detours/USER_GUIDE.html#supported-ssh-servers) before connecting.

## Jump to a file, even on a server

Press **Command-P** for Quick Open. Choose a recent folder or type part of a file or folder name. Press **Control-R** to choose an earlier search.

<p align="center"><img src="resources/docs/assets/quick-open.png" width="600" alt="Quick Open finds a file by part of its name"></p>

On Windows servers, Quick Open searches the current folder and its subfolders.

<p align="center"><img src="resources/docs/assets/quick-open-remote.png" width="600" alt="Quick Open on an SSH server"></p>

## Look inside a file

Select a file and press **Space** to preview it. Press **Up** or **Down** to browse the other files. **Escape** closes the preview.

<p align="center"><img src="resources/docs/assets/preview-pdf.png" width="900" alt="A PDF with page thumbnails"></p>

Jump between PDF pages using thumbnails. Read CSV and TSV files as tables. For Excel workbooks, Detours shows the first visible worksheet.

<p align="center"><img src="resources/docs/assets/preview-data.png" width="900" alt="A CSV file shown as a table"></p>

Preview images, Word documents and code. For Markdown and HTML, switch between the page and its source. See the [preview guide](https://detours-app.github.io/detours/USER_GUIDE.html#previews-space) for formats and limits.

<p align="center"><img src="resources/docs/assets/preview-markdown.png" width="900" alt="A Markdown file in the preview"></p>

## Search inside documents

Open a folder to search it and its subfolders. Press **Command-Shift-F** (Go > Find in Files). Type the words, such as `notice period`. Matches appear while you type.

Press **Down** to select a result, then **Space** to read it with the words highlighted. Press **Return** to open the file.

![Find in Files shows the words in each document](resources/docs/assets/find-in-files.png)

Find in Files reads text files, PDFs, Word documents, Excel workbooks and PowerPoint presentations. On an SSH server the search runs there. A file is downloaded only when you preview or open it.

## See what changed in Git

Git marks appear beside file names on your Mac and on servers. Look for an orange circle for unstaged changes and a green square for staged changes. A grey ring means the file is new to Git, and a red diamond means a conflict.

## Edit server files on your Mac

Select a file on an SSH server and press **Return** to open it in your usual app. Leave Detours open while you edit. When you save, Detours sends your changes back to the server.

If someone else changed the file, **Keep Mine** replaces the server copy. **Keep Server Copy** leaves it unchanged. **Cancel** lets you decide later.

## Open an encrypted disk image

Select the disk image, press **Return** and enter the password when macOS asks for it. Browse the files as you would in any other folder.

## Copy to the other pane with one key

Select a folder in the other pane. Select the file to copy and press **F5**. To move it instead, press **F6**. You can also drag files between panes, including between two SSH servers.

Cancel a copy from the status bar. If the connection drops, choose **Window > Server Activity** to check which changes went through.

## Undo a delete, even on a server

Press **Command-Delete** to move a file to the Trash. Each server has its own Trash. Press **Command-Z** in the same tab to bring the file back. **Delete Immediately** skips the Trash and cannot be undone.

You can also undo a copy, move or rename. After dragging, use the tab that received the files. Press **Command-Shift-Z** to redo the change. On your Mac you can also undo and redo **Duplicate**.

## New year, same folders

Right-click a folder on your Mac and choose **Duplicate Structure**. Detours copies the folders without their files. You can also replace the year in the folder names.

## Send an archive with a password

On your Mac, select the files and press **Command-Shift-A** (File > Archive). Choose **7Z** or **ZIP** and turn on **Encrypt with password**. An encrypted 7Z archive also hides the file names.

For ZIP, choose **Strong protection** unless the recipient needs Windows Explorer. Use **Works on older systems** only for files that are not confidential. Its password is easy to crack.

Select the archive and choose **File > Share** to send it. Give the recipient the password separately.

Detours also creates and extracts TAR.GZ, TAR.BZ2 and TAR.XZ archives. To extract a split RAR archive, keep all parts together and open one of them. See the [archive guide](https://detours-app.github.io/detours/USER_GUIDE.html#archives-and-encryption) for server limits.

## Lock the disk image again

Click the eject button beside the disk image in the sidebar, and its files are locked again.

## Install

[Download the latest release](https://github.com/detours-app/detours/releases/latest), open the disk image and drag Detours to Applications.

You can also install it with Homebrew.

```sh
brew install --cask detours-app/tap/detours
```

The second time you open Detours, you can turn on automatic update checks. Change this in **Preferences > General**.

<details>
<summary>Keyboard shortcuts</summary>

| Action | Shortcut |
| --- | --- |
| Quick Open | Command-P |
| Add SSH Server | Command-K |
| Preview | Space |
| Find in Files | Command-Shift-F |
| Switch pane | Tab |
| New tab | Command-T |
| Go up a folder | Command-Up |
| Filter | Command-F |
| Copy / move to the other pane | F5 / F6 |
| Rename | F2 / Shift-Return |
| New folder | Command-Shift-N |
| Move to Trash | Command-Delete |
| Undo | Command-Z |

Change shortcuts in Preferences > Shortcuts. See the [full shortcut reference](https://detours-app.github.io/detours/USER_GUIDE.html#keyboard-shortcuts-reference).

</details>

<details>
<summary>Building from source</summary>

Requires Swift 6.2+, full Xcode for asset compilation, and a code-signing identity. The build script also bundles server helpers. When the Linux helper cache is missing or stale, it rebuilds through an SSH server named `devtest` with Docker available.

```bash
git clone https://github.com/detours-app/detours.git
cd detours
./resources/scripts/build.sh --no-install
```

Run the script without `--no-install` to install to Applications and relaunch Detours.

See the [development documentation](resources/docs/README.md).

</details>

## Feedback and license

[Report a bug or suggest a feature](https://github.com/detours-app/detours/issues). Licensed under [MIT](LICENSE).
