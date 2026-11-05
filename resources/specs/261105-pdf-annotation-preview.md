# Sharp PDF Annotation Previews

## Meta

- Status: In Progress
- Branch: main

## Business

### The idea

PDF previews show signatures and notes sharply. Page thumbnails, zoom and switching between files remain available.

### What it's for

Read annotated documents without blocky notes and signatures.

### How it works

- Press Space on a PDF to read it, zoom and select a page thumbnail.
- Press Up or Down to preview another file, and Space or Escape to close.

### Acceptance Criteria

- [x] **A1** The reported document's blue note and signature appear smoothly at an enlarged reading size.
- [x] **A2** Page thumbnails select the corresponding page, and zoom keeps annotations sharp.
- [ ] **A3** Switching between PDFs and text previews keeps the preview's position and size.
- [x] **A4** Previewing leaves the original PDF unchanged.

### Out of scope

PDF editing and annotation tools.

## Technical

### Approach

Embed a native PDFKit PDFView and PDFThumbnailView in the existing DetoursPreviewWindowController. Route PDFs to that controller for local files and downloaded remote files. Keep the original URL as the source for Open in System Preview. Use continuous vertical pages, automatic initial sizing and native zoom. Show a compact vertical thumbnail sidebar for multipage documents. Reuse theme surfaces, the existing title bar, saved frame and key handling.

Cancel pending WebKit readiness work when showing a PDF. Keep the previous content visible while a new preview loads and reveal WebKit again only after its existing readiness handoff completes. Release the PDF document when leaving that preview. Do not write to the source or create a flattened PDF on disk.

PDFView reproduces the same low-resolution annotation overlays. Draw annotated pages through PDFPage.draw into an in-memory PDF graphics context before presenting them, keeping text and paths scalable. Preserve page rotation, page boxes and link annotations. Keep unannotated pages as loaded. Start at the first page after sizing and give the visible reader keyboard focus.

### Approach Validation

The exact reported two-page PDF contains a Stamp signature and a FreeText note. Foundry's PDFPage.draw renders both smoothly at twice the page's point size. The current preview generator returns the original PDF unchanged and FileListViewController passes it to QLPreviewPanel. Apple's [PDFView](https://developer.apple.com/documentation/pdfkit/pdfview) and [PDFThumbnailView](https://developer.apple.com/documentation/pdfkit/pdfthumbnailview) supply native rendering and page navigation. The UI consultation recommends retaining the existing preview shell and original-file actions. Actual installed-view rendering must establish the visual result; a direct page render alone does not prove it.

### Risks

| Risk | Mitigation |
| --- | --- |
| Native view rendering differs from direct page rendering | Inspect installed-app captures of the affected document at enlarged scale. |
| PDF and WebKit content overlap during file switching | Exercise consecutive PDFs and both directions of the PDF/Markdown transition. |

### Implementation Plan

- [x] **C1** Add a PDFKit preview surface with linked thumbnails and integrate its visibility and lifecycle into DetoursPreviewWindowController.
- [x] **C2** Route local and remote PDFs to the native preview and update PDF routing and installed-navigation assertions.

## Testing

- [ ] **T1** (C1) Run DetoursPDFPreviewTests on Foundry for scalable annotation content, rotation and crop placement, links, page selection, initial position, keyboard focus, document replacement and unchanged source bytes.
- [x] **T2** (C2) Run FileListResponderTests/testPDFUsesDetoursViewerWithPageThumbnails on Foundry.
- [ ] **T3** (C1, C2) Run RealRemoteFileOperationsUITests/testRemoteQuickLookArrowsCrossPDFAndMarkdownPreviews through the guarded Foundry connection workflow and inspect PDF and Markdown captures.
- [ ] **T4** (C1, C2) Run RarInteractiveUITests/testInteractiveSession through the guarded Foundry archive workflow to inspect the affected local PDF at enlarged scale, select its second thumbnail and close with Space.

## Build Log

- **C1** Added a native PDF surface with linked thumbnails, automatic sizing and document release. Integrated PDF presentation with the preview window's loading and WebKit handoff; Foundry verification follows.
- **C2** Routed PDFs into the shared local and remote preview and updated routing and installed file-switching assertions; Foundry verification follows.
- **T1**, **A4** Foundry at d91a50c8 passed five native PDF checks in 0.114s after a signed build. Annotation content, page navigation, replacement, release and unchanged source bytes passed.
- **T2** Foundry at d91a50c8 passed the focused PDF routing check in 0.002s.
- **T4** The first interactive run opened the affected PDF and used native Zoom In, then failed on an unsupported test key name. Native page-key attempts exposed the need to focus the PDF view explicitly; a regression was added before repeating the inspection.
- **T1** Foundry at 9f698d12 passed all six native PDF checks in 0.283s, including focus on presentation.
- **T4** The second installed inspection reproduced pixelated annotations in PDFView at enlarged scale. The implementation now draws annotated pages into an in-memory PDF display copy using the sharp direct page path; visual verification follows.
- **T1** Foundry at 691a127a passed all seven PDF checks in 0.306s, including searchable annotation text, original annotation retention, unchanged source bytes, links and rotated crop placement.
- **A1**, **T4** The exact document now has smooth note text and signature strokes in the installed reader, and the second thumbnail selects page 2. Initial positioning still clipped the logo; the controller now selects an explicit top-of-page destination after presentation, with a focus/visible-bounds regression.
