<p align="center">
  <img src="resources/icons/Detours.png" width="112" alt="Detours d icon">
</p>

<h1 align="center">Detours</h1>

<h3 align="center">Find it. Preview it. Get on with your work.</h3>

<p align="center">A native, keyboard-driven Mac file manager.<br>Navigate, inspect and organise your files without losing your place.</p>

<p align="center">
  <a href="https://github.com/detours-app/detours/releases/latest"><strong>Download for macOS</strong></a> ·
  <a href="https://detours-app.github.io/detours/USER_GUIDE.html">User guide</a> ·
  <a href="https://github.com/detours-app/detours/releases">What's new</a>
  <br>
  <sub>Free and open source · macOS 14 Sonoma or later</sub>
</p>

![Detours with expanded invoices, a Git working tree and independent tabs in striped panes](resources/docs/assets/screenshot.png)

## Keep your work in view

Keep a source and destination side by side, with tabs in each pane for the places you return to. Expand folders in the list instead of opening them one by one. Filter by name when a folder gets busy. Your tabs, selections and expanded folders return when you reopen Detours.

Press **Tab** to change panes, **F5** to copy or **F6** to move. Detours selects and reveals the result, so you can carry on from the file you just worked on.

## Cmd-K. Bring your servers into the picture.

Choose an SSH target from your existing configuration or type one in. Connect to a [supported Mac, Linux or Windows host](https://detours-app.github.io/detours/USER_GUIDE.html#supported-remote-hosts) without mounting it as a volume.

<p align="center"><img src="resources/docs/assets/add-remote-host.png" width="540" alt="The Cmd-K Add Remote Host picker finding matching hosts from the existing SSH configuration"></p>

Use familiar tabs, folder expansion, previews, Git markers and file operations on the other machine. Copy between your Mac and a server, or between servers. Open remote files in an editor and send saved changes back.

If a connection drops, Remote Operations keeps a record of what finished and what still needs checking, even after you close the tab. [Remote workflows and limits](https://detours-app.github.io/detours/USER_GUIDE.html#remote-hosts) are documented in the guide.

## Cmd-P. Straight to the file.

Open Quick Open to return to recently and frequently visited folders, including places on connected servers. Each result shows its name and path. Host badges distinguish remote locations from folders on your Mac.

<p align="center"><img src="resources/docs/assets/quick-open.png" width="600" alt="Quick Open showing recent folders on the Mac and connected devtest host"></p>

Start typing to find a file or folder on the active tab's Mac or remote host. Remote results keep that host's recent places above the matching files. Matching characters are underlined in the path. Press **Ctrl-R** to search previous queries, or **Cmd-C** with no text selected to copy the selected destination's full path.

<p align="center"><img src="resources/docs/assets/quick-open-remote.png" width="600" alt="Remote Quick Open results with matching paths and devtest host badges"></p>

## Space. See what's inside.

Check the contents before opening another app. PDFs have a native reader with page thumbnails and zoom, and recent PDFs stay ready while you move between files. CSV and TSV files become readable tables. Code gets syntax highlighting. Markdown and HTML have rendered and source views. Images, Word (.docx) documents and Excel (.xlsx) spreadsheets have previews too, including files on supported remote hosts.

<p align="center"><img src="resources/docs/assets/preview-pdf.png" width="900" alt="A two-page financial report in the native PDF reader with page thumbnails"></p>

<p align="center"><img src="resources/docs/assets/preview-data.png" width="900" alt="An invoice CSV rendered as a table in the dark Detours preview window"></p>

<p align="center"><sub>A CSV you can read as a table, with column headings and row numbers.</sub></p>

<p align="center"><img src="resources/docs/assets/preview-markdown.png" width="900" alt="The TaskFlow README rendered with headings, code and a feature list inside Detours"></p>

<p align="center"><sub>Read the README without opening an editor. Switch to Source when you need the markup.</sub></p>

Word and Excel previews are for inspection. Spreadsheets show the first visible worksheet. See the [preview guide](https://detours-app.github.io/detours/USER_GUIDE.html#previews-space) for supported formats and limits.

## Pack it. Encrypt it. Send it.

Create and extract **ZIP, 7Z, TAR.GZ, TAR.BZ2 and TAR.XZ** archives directly from your file list. Select the files, choose Archive, and pick a format. No separate archive app to switch to.

Password-protect ZIP and 7Z archives. **Encrypted 7Z also hides the filenames** inside. For stronger encryption on your Mac, choose 7Z. Local ZIP uses legacy password protection rather than AES-256.

Extract **RAR4 and RAR5**, including solid, password-protected and split archives. Keep every part together and open any recognized part. Detours extracts the set once. RAR is extraction-only, with no paid software required. It is built in on your Mac and supported Mac/Linux hosts. Windows hosts need compatible free 7-Zip installed.

Some formats require installed command-line tools. See the [archive guide](https://detours-app.github.io/detours/USER_GUIDE.html#archives-and-encryption) for encryption details and remote-host limits.

## The details that make file work easier

- **Undo per tab.** Copy, move, rename and Trash have undo, including supported remote operations. Each tab keeps its own history.
- **Git status where the files are.** Recognise modified, staged, untracked and conflicted files by distinct markers, in local and remote repositories.
- **Repeat the structure, not the contents.** Duplicate a folder hierarchy without its files, with optional year substitution for the next project or reporting period.
- **Keep small jobs moving.** Rename a file or create a folder elsewhere while an unrelated large local copy runs. The status bar shows progress and transfer speed.

## At home on your Mac

Share local files through AirDrop and macOS sharing services. Browse iCloud and network shares. Drag files to Finder and other apps. Choose light, dark or system appearance, adjust the row density and font size, and turn stripes on or off.

Built with AppKit and SwiftUI. No account or subscription.

## Install

Download the DMG from the [latest release](https://github.com/detours-app/detours/releases/latest), open it, and drag Detours to Applications.

<details>
<summary>Keyboard shortcuts</summary>

| Action | Shortcut |
| --- | --- |
| Quick Open | Cmd-P |
| Add remote host | Cmd-K |
| Preview | Space |
| Switch pane | Tab |
| New tab | Cmd-T |
| Go up a folder | Cmd-Up |
| Filter this folder | Cmd-F |
| Copy / move to the other pane | F5 / F6 |
| Rename | F2 / Shift-Enter |
| New folder | Cmd-Shift-N |
| Move to Trash | Cmd-Delete |
| Undo | Cmd-Z |

Remap supported actions in Preferences. See the [full shortcut reference](https://detours-app.github.io/detours/USER_GUIDE.html#keyboard-shortcuts-reference).

</details>

<details>
<summary>Building from source</summary>

Requires Swift 6.2+, full Xcode for asset compilation, and a code-signing identity. The build script also bundles remote helpers. When the Linux helper cache is missing or stale, it rebuilds through an SSH host named `devtest` with Docker available.

```bash
git clone https://github.com/detours-app/detours.git
cd detours
./resources/scripts/build.sh --no-install
```

Use the build script so the app is packaged and signed correctly. Run it without `--no-install` to install to Applications and relaunch Detours.

See the [development documentation](resources/docs/README.md) for architecture, testing and release instructions.

</details>

## Feedback and license

[Report a bug or suggest a feature](https://github.com/detours-app/detours/issues). Licensed under [MIT](LICENSE).
