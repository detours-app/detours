# Detours design system

## Application

Quiet Pro is the implemented visual direction. [Theme](../../src/Detours/Utilities/Theme.swift) defines semantic colour and font roles; [ThemeManager](../../src/Detours/Utilities/ThemeManager.swift) resolves appearance and changes. Reuse those roles rather than adding local palette values.

Use native system typography, with tabular digits for numeric columns. Keep file content visually primary, surfaces warm-neutral and chrome compact. Colour indicates selection, focus, Git state or a message. Inactive selections remain visible without dimming file content.

Appearance supports System, Light and Dark. The accent follows macOS, using Detours teal under Multicolor. Font size, row density and alternating row stripes are user preferences. Stripes continue through the pane height when enabled. Folder icons use the accent, with a lighter treatment on selected rows.

Detours uses the teal "d" as its app icon. The Icon Composer document contains its prepared artwork as one opaque layer with additional glass, specular and internal shadow disabled. macOS supplies the enclosure and platform renditions. There is no icon setting or runtime replacement. The same artwork identifies the installed app and public documentation.

While a multipage PDF's page thumbnails have keyboard focus, the current page's thumbnail carries a 4-point accent outline over PDFKit's grey selection. It marks that the arrow keys turn pages rather than move through files, and it goes when focus leaves the thumbnails.

Open With application icons show the contours of the original artwork as accent-coloured lines. Interiors and tile backgrounds are transparent. Highlighted rows use a lighter shade of the same accent. Icons remain visible in native menus, including on macOS 27 where automatic image visibility can hide them.

## User guide

The reader-facing guide is a standalone HTML page, generated from the maintained Markdown manual with the bundled Markdown renderer. Use the same dark surface, system typography and teal "d" icon as the release preview. Keep a sticky contents column on desktop and a collapsible contents list on narrow screens. Screenshots retain their transparent corners; tables scroll within their own bounds. The HTML embeds its stylesheet and images so it also works offline. Regenerate with `node resources/scripts/render-user-guide.mjs`; `--check` rejects stale output. GitHub Pages serves the [published guide](https://detours-app.github.io/detours/USER_GUIDE.html); updating the local guide does not publish it.
