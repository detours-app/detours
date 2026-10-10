# Detours design system

## Application

Quiet Pro is the implemented visual direction. [Theme](../../src/Utilities/Theme.swift) defines semantic colour and font roles; [ThemeManager](../../src/Utilities/ThemeManager.swift) resolves appearance and changes. Reuse those roles rather than adding local palette values.

Use native system typography, with tabular digits for numeric columns. Keep file content visually primary, surfaces warm-neutral and chrome compact. Colour indicates selection, focus, Git state or a message. Inactive selections remain visible without dimming file content.

Appearance supports System, Light and Dark. The accent follows macOS, using Detours teal under Multicolor. Font size, row density and alternating row stripes are user preferences. Stripes continue through the pane height when enabled. Folder icons use the accent, with a lighter treatment on selected rows.

