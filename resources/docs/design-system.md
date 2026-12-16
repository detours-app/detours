# Detours design system

## Application

Quiet Pro is the implemented visual direction. [Theme](../../src/Detours/Utilities/Theme.swift) defines semantic colour and font roles; [ThemeManager](../../src/Detours/Utilities/ThemeManager.swift) resolves appearance and changes. Reuse those roles rather than adding local palette values.

Use native system typography, with tabular digits for numeric columns. Keep file content visually primary, surfaces warm-neutral and chrome compact. Colour indicates selection, focus, Git state or a message. Inactive selections remain visible without dimming file content.

Appearance supports System, Light and Dark. The accent follows macOS, using Detours teal under Multicolor. Font size, row density and alternating row stripes are user preferences. Stripes continue through the pane height when enabled. Folder icons use the accent, with a lighter treatment on selected rows.

teal "d", approved concept 18 from the [December icon comparison](archive/design/261202-icon-explorations.html), is the sole app icon. The Icon Composer document contains its prepared artwork as one opaque layer with additional glass, specular and internal shadow disabled. macOS supplies the enclosure and platform renditions. There is no icon setting or runtime replacement. The same artwork identifies the installed app and public documentation.

While a multipage PDF's page thumbnails have keyboard focus, the current page's thumbnail carries a 4-point accent outline over PDFKit's grey selection. It marks that the arrow keys turn pages rather than move through files, and it goes when focus leaves the thumbnails.

Open With application icons show the contours of the original artwork as accent-coloured lines. Interiors and tile backgrounds are transparent. Highlighted rows use a lighter shade of the same accent. Icons remain visible in native menus, including on macOS 27 where automatic image visibility can hide them.

The [October design brief](archive/design/261002-design-brief.md) records the choice and its alternatives. It is historical context, not authority for reverting later implemented changes to folder tint or stripe coverage.

## GitHub presentation

The public surface is a README, not a custom website. Use GitHub-supported Markdown and simple HTML for centred identity, image widths and collapsible reference sections. Do not rely on JavaScript, custom fonts, layout classes or inline CSS in the README.

The local review page uses a dark GitHub-style reading surface: system font, 16 px body text, 1.5 line height, a 980 px maximum outer width and responsive article padding. Its surrounding preview label is not part of the README. Render the draft Markdown into that shell so the preview and proposed public content cannot drift.

Use the teal "d" icon at 112 px and preserve its existing transparency. Keep screenshot content unaltered, with descriptive alt text and proportional scaling. Marco approved deterministic corner masks on 10 October 2026: remove only captured desktop pixels outside the rounded window edge by changing corner alpha, preserving all RGB values and every non-corner pixel. Retain the original captures and inspect masked edges against dark and light backgrounds. Primary captures use dark appearance, compact rows and stripes. Do not pair light and dark scenes in the primary sequence.

At narrow widths, text reflows, images scale within the article, and tables and code blocks scroll within their own bounds. No page-level horizontal overflow. Inspect the rendered output at desktop and narrow widths before review.

The [positioning document](design/product-positioning.md) owns the message hierarchy, screenshot purposes and publication boundary.

## User guide

The reader-facing guide is a standalone HTML page, generated from the maintained Markdown manual with the bundled Markdown renderer. Use the same dark surface, system typography and teal "d" icon as the release preview. Keep a sticky contents column on desktop and a collapsible contents list on narrow screens. Screenshots retain their transparent corners; tables scroll within their own bounds. The HTML embeds its stylesheet and images so it also works offline. Regenerate with `node resources/scripts/render-user-guide.mjs`; `--check` rejects stale output. GitHub Pages serves the [published guide](https://detours-app.github.io/detours/USER_GUIDE.html); updating the local guide does not publish it.
