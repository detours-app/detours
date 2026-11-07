# Sharp PDF Annotation Previews

## Meta

- Status: Complete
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
- [x] **A3** Switching between PDFs and text previews keeps the preview's position and size.
- [x] **A4** Previewing leaves the original PDF unchanged.

### Out of scope

PDF editing and annotation tools.

## Technical

### Approach

Embed a native PDFKit PDFView and PDFThumbnailView in the existing DetoursPreviewWindowController. Route PDFs to that controller for local files and downloaded remote files. Keep the original URL as the source for Open in System Preview. Use continuous vertical pages, automatic initial sizing and native zoom. Show a compact vertical thumbnail sidebar for multipage documents. Reuse theme surfaces, the existing title bar, saved frame and key handling.

Cancel pending WebKit readiness work when showing a PDF. Keep the previous content visible while a new preview loads and reveal WebKit again only after its existing readiness handoff completes. Retain up to three recent PDF documents and their reader views within a 32 MiB source-size budget. Reuse their prepared pages and displayed tiles when switching back. Give the shared decoded scan cache a 256 MiB budget and evict the least recently used images first, retaining at least one image even when it exceeds the budget. Check file identity, size and modification/change timestamps before reuse. Clear retained documents and views when the preview closes. Do not write to the source or create a flattened PDF on disk.

Create and start the two WebKit views only when a web preview is requested. PDF opening must not start either web process. Size the PDF surface before assigning its document and position the first page before revealing the window. Prepare annotated page zero during loading and other pages when PDFKit reports them visible or current. Preserve the current destination across page replacement, prepare each page once and leave link-only pages unchanged.

PDFView reproduces the same low-resolution annotation overlays. Draw annotated pages through PDFPage.draw into an in-memory PDF graphics context before presenting them, keeping text and paths scalable. Preserve page rotation, page boxes and link annotations. Keep unannotated pages as loaded. Start at the first page after sizing and give the visible reader keyboard focus.

### Approach Validation

The exact reported two-page PDF contains a Stamp signature and a FreeText note. Initial inspection found the original PDF passed unchanged to QLPreviewPanel. Foundry's PDFPage.draw rendered both annotations smoothly, while the installed PDFView reproduced the pixelated overlays. Drawing annotated pages into an in-memory PDF context produced smooth installed previews while retaining searchable text. Apple's [PDFView](https://developer.apple.com/documentation/pdfkit/pdfview), [PDFThumbnailView](https://developer.apple.com/documentation/pdfkit/pdfthumbnailview) and [page drawing API](https://developer.apple.com/documentation/pdfkit/pdfpage/draw(with:to:)) supply the reader, navigation and annotation drawing. The UI consultation retained the existing preview shell and original-file actions.

### Risks

| Risk | Mitigation |
| --- | --- |
| Native view rendering differs from direct page rendering | Inspect installed-app captures of the affected document at enlarged scale. |
| PDF and WebKit content overlap during file switching | Exercise consecutive PDFs and both directions of the PDF/Markdown transition. |

### Implementation Plan

- [x] **C1** Add a PDFKit preview surface with linked thumbnails and integrate its visibility and lifecycle into DetoursPreviewWindowController.
- [x] **C2** Route local and remote PDFs to the native preview and update PDF routing and installed-navigation assertions.
- [x] **C3** Remove unused WebKit startup, repeated layout and conversion of unseen PDF pages while retaining sharp annotations, first-page position and native navigation.
- [x] **C4** Remove the reported scanned PDF's image decoding delay without losing page detail, navigation or original content.
- [x] **C5** Reuse recent PDF documents and their prepared pages while switching files, with bounded retention and fresh content after edits or replacement.

## Testing

- [x] **T1** (C1) Run DetoursPDFPreviewTests on Foundry for scalable annotation content, rotation and crop placement, links, page selection, initial position, keyboard focus, document replacement and unchanged source bytes.
- [x] **T2** (C2) Run FileListResponderTests/testPDFUsesDetoursViewerWithPageThumbnails on Foundry.
- [x] **T3** (C1, C2) Run RealRemoteFileOperationsUITests/testRemoteQuickLookArrowsCrossPDFAndMarkdownPreviews through the guarded Foundry connection workflow and inspect PDF and Markdown captures.
- [x] **T4** (C1, C2) Run RarInteractiveUITests/testInteractiveSession through the guarded Foundry archive workflow to inspect the affected local PDF at enlarged scale, select its second thumbnail and close with Space.
- [x] **T5** (C3) Measure the current and revised PDF loading and first draw on Foundry using the reported document and a long annotated document. Add and run focused DetoursPDFPreviewTests regressions for the reduced work.
- [x] **T6** (C3) Run PreviewFlashCaptureUITests/testPDFOpeningShowsContentWithinOneSecond and RealRemoteFileOperationsUITests/testRemoteQuickLookArrowsCrossPDFAndMarkdownPreviews on Foundry through guarded installed-smoke, inspect captures and record visible-content timing.
- [x] **T7** (C3) Run DetoursPDFPreviewTests, PreviewWindowContentTests and PreviewWebViewBackgroundTests on Foundry for PDF startup, annotation fidelity and lazy web-view lifecycle.
- [x] **T8** (C4) Measure the exact reported image PDF on Foundry, run RarInteractiveUITests/testInteractiveSession for before/after opening captures, and run DetoursScannedPDFPageTests and DetoursPDFPreviewTests for the rendering change.
- [x] **T9** (C5) Run DetoursPDFPreviewTests and DetoursScannedPDFPageTests on Foundry for document and bitmap reuse, changed-file invalidation, eviction and release. Compare exact-document switching before and after the cache and inspect back-and-forth captures through guarded RarInteractiveUITests/testInteractiveSession.

## Build Log

- **C5** Delivered the intact signed build verified at 985091f0 on Foundry to Spectre with one installation and one relaunch. Transfer checksum, strict signature verification and full bundle comparison passed. The executable UUID matches 2112C0A7-7186-3EC5-9456-38656413B988 on both machines.

- **T9** Foundry at 985091f0 passed all 19 focused PDF checks and the signed build. Cached returns show the correct content in their first native captures at 0.444 and 0.376 seconds, and at 0.410 and 0.384 seconds after visiting Markdown. Inspected those frames, Markdown and Space-close. The guarded run and cleanup passed with zero prompt events. Direct return preparation fell from roughly 340 ms to 0.60–1.14 ms. The original PDF is unchanged.

- **C5** Native captures exposed a blank interval after fast cached preparation because assigning the document rebuilt PDFKit's display. Each recent entry now retains its reader and thumbnail views, and switching shows that prepared surface without reassigning its document. Eviction removes the unused views and their observers. The reuse regression now checks the actual reader instance too.

- **C5** Retain the three most recently viewed documents within the source-size budget, including their prepared-page state. File identity and nanosecond modification/change timestamps invalidate old content. Web previews retain recent PDFs and closing the preview releases them. The decoded-image cache now keeps recently used scans first within its budget, retaining one image if it alone exceeds the budget. Foundry verification follows.

- **C4** Delivered the intact signed build verified at 910a5977 on Foundry to Spectre with one installation and one relaunch. Transfer checksum, strict signature verification and full bundle comparison passed. The executable UUID matches 624D22E1-1A72-3B74-913D-EC07E65AC8C7 on both machines.

- **T8** Foundry at 910a5977 passed all 14 PDF rendering and navigation checks in 2.728 seconds and the signed build. The unchanged reported image PDF has readable content in the first native capture at 0.738 seconds after Space dispatch begins. The second page is visible in its first capture, native Zoom In retains sharp text and Space closes the preview. Inspected the captures from rar-manual-pdf-real-navigation-261107. The guarded run and cleanup passed with zero prompt events. The source SHA-256 is unchanged.

- **C4** Full-resolution decoding now happens once per retained page image. Explicitly initialized associated state avoids PDFKit's subclass factory leaving Swift stored properties uninitialized. The bounded cache keeps decoded pixels across page tiles and thumbnails and releases them with the page.

- **C4** Newly visible scanned pages are prepared during page navigation, before their drawing tiles request the bitmap. Added a navigation regression and consecutive native screenshot capture for the exact document's second page.

- **C4** The reported PDF contains full-page JPEG 2000 images and invisible searchable text. A PDFPage subclass decodes eligible scans through ImageIO at full resolution, retains the original PDF text and geometry, and reuses decoded images across tiles and thumbnails. Pages with visible text, vector marks, annotations or unsupported graphics states keep the complete PDF renderer. Apple's [custom page drawing](https://developer.apple.com/documentation/pdfkit/custom-graphics) supplies the supported integration point. Foundry verification follows.

- **C3** Delivered the intact signed app verified on Foundry to Spectre with one installation and one relaunch. Transfer checksum, strict signature verification and full bundle comparison passed. The installed executable UUID C7A92E1A-C945-375F-88A8-E1574E60D6AF matches Foundry.

- **T6** Foundry's guarded opening check at af39b54a showed the PDF title and page content at 0.437 seconds including native Space dispatch. The real-SSH navigation check at fa950b2d passed in a 22.765-second result interval. Inspected all five captures and confirmed painted PDF content, Markdown text and preserved window placement. Both prompt sentries and cleanup passed with zero prompt events.

- **T5**, **T7** Foundry at a471074b passed the signed build and all 17 PDF/content/background checks in 2.036 seconds. The same 200-page annotated document loaded in 34.87 ms instead of 4317.92 ms. The original two-page document loaded in 46.20 ms and drew directly in 18.57 ms.

- **C3** PDF previews no longer initialize or warm either WebKit view. PDF sizing precedes document assignment and the first-page destination precedes window reveal. Source and lint checks passed. Foundry verification follows.
- **C3** A 200-page annotated document exposed 4.318 seconds of eager conversion on Foundry. Annotation preparation now follows visible-page and current-page changes, retains the viewing destination and skips link-only pages. Added a regression that opens a long document without converting its last page, then checks sharp searchable notes when that page is selected.

- **C1** Added a native PDF surface with linked thumbnails, automatic sizing and document release. Integrated PDF presentation with the preview window's loading and WebKit handoff; Foundry verification follows.
- **C2** Routed PDFs into the shared local and remote preview and updated routing and installed file-switching assertions; Foundry verification follows.
- **T1**, **A4** Foundry at d91a50c8 passed five native PDF checks in 0.114s after a signed build. Annotation content, page navigation, replacement, release and unchanged source bytes passed.
- **T2** Foundry at d91a50c8 passed the focused PDF routing check in 0.002s.
- **T4** The first interactive run opened the affected PDF and used native Zoom In, then failed on an unsupported test key name. Native page-key attempts exposed the need to focus the PDF view explicitly; a regression was added before repeating the inspection.
- **T1** Foundry at 9f698d12 passed all six native PDF checks in 0.283s, including focus on presentation.
- **T4** The second installed inspection reproduced pixelated annotations in PDFView at enlarged scale. The implementation now draws annotated pages into an in-memory PDF display copy using the sharp direct page path; visual verification follows.
- **T1** Foundry at 691a127a passed all seven PDF checks in 0.306s, including searchable annotation text, original annotation retention, unchanged source bytes, links and rotated crop placement.
- **A1**, **T4** The exact document now has smooth note text and signature strokes in the installed reader, and the second thumbnail selects page 2. Initial positioning still clipped the logo; the controller now selects an explicit top-of-page destination after presentation, with a focus/visible-bounds regression.
- **T1** Foundry at eda7c2b9 passed the focused presentation and initial-position check in 0.261s; the other six PDF paths are unchanged from their passing checks at 691a127a.
- **T4** Foundry at eda7c2b9 passed the final guarded affected-document opening and Space-close check. The inspected capture includes the full header and logo. The enlarged annotation and second-page captures from 691a127a prove the unchanged rendering and thumbnail paths; all run cleanup passed.
- **T3**, **A3** Foundry at eda7c2b9 passed the guarded real-SSH PDF/Markdown regression in a 23.004s result interval, with zero failures, skips or runtime warnings and successful cleanup. Inspected all five captures; shared placement and both moved-frame handoffs passed.
- **C1**, **C2** The installed executable was read back with UUID 0B3372FF-1AE8-34EE-B133-1BB80F881CA7, matching the delivered build. The erroneous restarting delivery job and its scripts were removed, and no delivery/build processes remain. The restart incident is recorded in Tests/TEST_LOG.md; subsequent build and test work is restricted to Foundry.
