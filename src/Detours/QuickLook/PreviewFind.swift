import AppKit
import PDFKit
import WebKit

struct PreviewMatches {
    static func pdfContext(for match: CGRect, page: CGRect) -> CGRect {
        match.insetBy(dx: -48, dy: -48).intersection(page)
    }

    static func ranges(in text: String, phrase: String, document: Bool) -> [NSRange] {
        let query = phrase.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty else { return [] }
        let needle = document ? query.split(whereSeparator: { $0.isWhitespace }).joined(separator: " ") : query
        var source = text
        var offsets: [Int] = []
        if document {
            var units: [UInt16] = []
            var space = false
            for (index, unit) in text.utf16.enumerated() {
                let blank = UnicodeScalar(unit).map { CharacterSet.whitespacesAndNewlines.contains($0) } ?? false
                if !blank || !space { offsets.append(index); units.append(blank ? 32 : unit) }
                space = blank
            }
            offsets.append(text.utf16.count)
            source = String(decoding: units, as: UTF16.self)
        }
        var matches: [NSRange] = []
        var cursor = source.startIndex
        while cursor < source.endIndex,
              let match = source.range(of: needle, options: .caseInsensitive, range: cursor..<source.endIndex),
              match.upperBound > cursor {
            let span = NSRange(match, in: source)
            if document {
                matches.append(NSRange(location: offsets[span.location], length: offsets[NSMaxRange(span)] - offsets[span.location]))
            } else {
                matches.append(span)
            }
            cursor = match.upperBound
        }
        return matches
    }

    static func index(_ current: Int, step: Int, count: Int) -> Int {
        count == 0 ? 0 : (current + count + step) % count
    }
}

@MainActor
final class PreviewFind: NSObject, NSSearchFieldDelegate, WKScriptMessageHandler {
    let bar = NSStackView()
    let field = NSSearchField()
    private let label = NSTextField(labelWithString: "")
    private weak var web: WKWebView?
    private weak var pdf: PDFView?
    private var frames: [ObjectIdentifier: WKFrameInfo] = [:]
    private var frame: WKFrameInfo?
    private var selections: [PDFSelection] = []
    private var work: Task<Void, Never>?
    private(set) var count = 0
    private(set) var current = 0
    private var height: NSLayoutConstraint?
    var excerpt: String?
    var resultPhrase: String?
    var status: String { label.stringValue }
    var phrase: String { field.stringValue }
    var visible: Bool { !bar.isHidden }
    var editing: Bool { field.currentEditor() != nil && field.window?.firstResponder === field.currentEditor() }

    func install(in container: NSView) {
        field.placeholderString = "Find in Preview"
        field.delegate = self
        field.sendsSearchStringImmediately = true
        field.setContentHuggingPriority(.defaultLow, for: .horizontal)
        label.lineBreakMode = .byTruncatingMiddle
        label.widthAnchor.constraint(lessThanOrEqualToConstant: 250).isActive = true
        bar.orientation = .horizontal
        bar.spacing = 8
        bar.isHidden = true
        bar.translatesAutoresizingMaskIntoConstraints = false
        bar.addArrangedSubview(field)
        bar.addArrangedSubview(label)
        bar.addArrangedSubview(NSButton(title: "Previous", target: self, action: #selector(previous)))
        bar.addArrangedSubview(NSButton(title: "Next", target: self, action: #selector(next)))
        bar.addArrangedSubview(NSButton(title: "Done", target: self, action: #selector(hide)))
        container.addSubview(bar)
        let constraint = bar.heightAnchor.constraint(equalToConstant: 0)
        height = constraint
        NSLayoutConstraint.activate([
            bar.topAnchor.constraint(equalTo: container.topAnchor),
            bar.leadingAnchor.constraint(equalTo: container.leadingAnchor, constant: 10),
            bar.trailingAnchor.constraint(equalTo: container.trailingAnchor, constant: -10), constraint
        ])
    }

    func show(_ text: String? = nil, focus: Bool = true) {
        if let text { field.stringValue = text }
        bar.isHidden = false
        height?.constant = 42
        bar.superview?.layoutSubtreeIfNeeded()
        if focus {
            bar.window?.makeKeyAndOrderFront(nil)
            field.selectText(nil)
        }
        refresh()
    }

    @objc func hide() {
        bar.window?.makeFirstResponder(nil)
        height?.constant = 0
        bar.isHidden = true
        clear()
    }

    func display(web: WKWebView?, pdf: PDFView?) {
        clear()
        self.web = web
        self.pdf = pdf
        refresh()
    }

    func controlTextDidChange(_ notification: Notification) { refresh() }

    private func clear() {
        work?.cancel()
        selections = []
        pdf?.highlightedSelections = nil
        if let web, visible || count >= 1 {
            web.evaluateJavaScript("globalThis.clearFind?.()", in: frame, in: .defaultClient, completionHandler: nil)
        }
        count = 0
        current = 0
        label.stringValue = ""
    }

    func refresh() {
        clear()
        guard visible, !phrase.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return }
        if let pdf, let document = pdf.document {
            var hasText = false
            for index in 0..<document.pageCount {
                guard let page = document.page(at: index), let text = page.string, !text.isEmpty else { continue }
                hasText = true
                let ranges = PreviewMatches.ranges(in: text, phrase: phrase, document: true)
                selections += ranges.compactMap { page.selection(for: $0) }
            }
            count = selections.count
            if let first = pdf.visiblePages.first {
                let bounds = pdf.convert(pdf.bounds, to: first)
                current = selections.firstIndex { selection in
                    guard let page = selection.pages.first else { return false }
                    return document.index(for: page) > document.index(for: first)
                        || (page === first && selection.bounds(for: first).minY <= bounds.maxY)
                } ?? 0
            }
            showCurrent(hasText: hasText)
        } else if let web {
            let query = phrase
            work = Task { [weak self] in
                do {
                    let rendered = try await web.callAsyncJavaScript(
                        "await window.detoursLoadAll?.(); return !!document.querySelector('#html-view-rendered:checked')",
                        arguments: [:], in: nil, contentWorld: .page
                    ) as? Bool
                    guard let self, !Task.isCancelled else { return }
                    frame = rendered == true ? frames[ObjectIdentifier(web)] : nil
                    if rendered == true && frame == nil { return }
                    let result = try await web.callAsyncJavaScript(Self.collect, arguments: [:], in: frame, contentWorld: .defaultClient)
                    guard !Task.isCancelled, let values = result as? [String], let text = values.first else { return }
                    let document = values.last == "document"
                    let ranges = await Task.detached {
                        PreviewMatches.ranges(in: text, phrase: query, document: document)
                    }.value
                    guard !Task.isCancelled else { return }
                    let positions = ranges.map { [$0.location, NSMaxRange($0)] }
                    let index = try await web.callAsyncJavaScript(Self.paint, arguments: ["positions": positions],
                                                                  in: frame, contentWorld: .defaultClient)
                    guard !Task.isCancelled else { return }
                    count = ranges.count
                    current = index as? Int ?? 0
                    showCurrent(hasText: !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                } catch {
                    if !Task.isCancelled { self?.label.stringValue = "Couldn’t search this preview. Try another app." }
                }
            }
        }
    }

    @objc func previous() { advance(-1) }
    @objc func next() { advance(1) }

    func advance(_ step: Int) {
        guard count >= 1 else { return }
        current = PreviewMatches.index(current, step: step, count: count)
        showCurrent(hasText: true)
    }

    private func showCurrent(hasText: Bool) {
        guard count >= 1 else {
            if !hasText {
                label.stringValue = "No text to search"
            } else if let excerpt, phrase == resultPhrase {
                label.stringValue = "Match outside the preview - " + excerpt
                label.toolTip = excerpt
            } else {
                label.stringValue = "No matches"
            }
            return
        }
        label.toolTip = nil
        label.stringValue = "\(current + 1) of \(count)"
        if let pdf {
            for (index, selection) in selections.enumerated() {
                selection.color = index == current ? .systemOrange : .systemYellow
            }
            pdf.highlightedSelections = selections
            let selection = selections[current]
            guard let page = selection.pages.first else { return }
            let context = PreviewMatches.pdfContext(for: selection.bounds(for: page), page: page.bounds(for: pdf.displayBox))
            pdf.go(to: context, on: page)
        } else {
            web?.evaluateJavaScript("globalThis.selectFind?.(\(current))", in: frame, in: .defaultClient, completionHandler: nil)
        }
    }

    func configure(_ configuration: WKWebViewConfiguration) {
        let controller = configuration.userContentController
        controller.add(self, contentWorld: .defaultClient, name: "previewFind")
        let source = """
        const notifyFind = () => window.webkit.messageHandlers.previewFind.postMessage('ready');
        if (window !== top) notifyFind();
        else document.addEventListener('change', notifyFind, true);
        """
        controller.addUserScript(WKUserScript(source: source, injectionTime: .atDocumentEnd,
                                              forMainFrameOnly: false, in: .defaultClient))
    }

    func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) {
        guard let source = message.webView else { return }
        if !message.frameInfo.isMainFrame { frames[ObjectIdentifier(source)] = message.frameInfo }
        if source === web { refresh() }
    }
}

extension PreviewFind {
    static let collect = #"""
    globalThis.clearFind?.();
    const visible = el => el.getClientRects().length && getComputedStyle(el).visibility !== 'hidden';
    const root = window !== top ? document.body :
        [...document.querySelectorAll('.source-lines, .markdown-body, .data-grid, .document-body')].find(visible) || document.body;
    const walker = document.createTreeWalker(root, NodeFilter.SHOW_TEXT);
    const nodes = [];
    let text = '', block;
    for (let node; (node = walker.nextNode());) {
        const parent = node.parentElement;
        if (!parent || parent.closest('script, style, .grid-gutter, .view-toggle, noscript') || !visible(parent)) continue;
        const group = parent.closest('.source-line, td, th, p, li, h1, h2, h3, h4, h5, h6, div, pre');
        if (group !== block && text.length) text += '\n';
        block = group;
        nodes.push({node, start:text.length});
        text += node.data;
    }
    globalThis.findNodes = nodes;
    return [text, window !== top || root.matches('.document-body, .data-grid, .markdown-body') ? 'document' : 'source'];
    """#

    static let paint = #"""
    const nodes = globalThis.findNodes;
    const groups = positions.map(() => []);
    let end = nodes.length - 1;
    for (let i = positions.length - 1; i >= 0; --i) {
        const [a,b] = positions[i];
        while (end >= 0 && nodes[end].start >= b) --end;
        for (let j = end; j >= 0; --j) {
            const {node,start} = nodes[j];
            const left = Math.max(0, a - start), right = Math.min(node.length, b - start);
            if (right > left) {
                const range = document.createRange();
                range.setStart(node,left);
                range.setEnd(node,right);
                const mark = document.createElement('mark');
                mark.style.color = 'black';
                mark.style.backgroundColor = '#ffe36e';
                range.surroundContents(mark);
                groups[i].unshift(mark);
            }
            if (start <= a) break;
        }
    }
    let active = [];
    globalThis.clearFind = () => {
        for (const group of groups) for (const mark of group) mark.replaceWith(...mark.childNodes);
        globalThis.selectFind = null;
        globalThis.clearFind = null;
    };
    globalThis.selectFind = i => {
        for (const mark of active) mark.style.backgroundColor = '#ffe36e';
        active = groups[i] || [];
        for (const mark of active) mark.style.backgroundColor = '#ff962f';
        active[0]?.scrollIntoView({block:'center', inline:'nearest'});
    };
    return Math.max(0, groups.findIndex(g => g[0]?.getBoundingClientRect().bottom >= 0));
    """#
}
