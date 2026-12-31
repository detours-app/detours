import Foundation

extension OfficeParts {
    private func parse(_ path: String, _ consume: (OfficeXMLScanner.Token) throws -> Void) throws {
        guard let file = files[path] else { throw ContentSkip.unreadable }
        try file.seek(toOffset: 0)
        guard let data = try file.readToEnd() else { throw ContentSkip.unreadable }
        var scanner = try OfficeXMLScanner(data)
        try scanner.scan(consume)
    }

    private func rels(_ part: String) -> String {
        let path = part as NSString
        return path.deletingLastPathComponent + "/_rels/" + path.lastPathComponent + ".rels"
    }

    private func relationships(_ path: String) throws -> [String: String] {
        let base = ((path as NSString).deletingLastPathComponent as NSString).deletingLastPathComponent
        var targets = [String: String]()
        try parse(path) {
            if case let .start("Relationship", attributes) = $0, let id = attributes["Id"], let target = attributes["Target"] {
                if attributes["TargetMode"] == "External" { return }
                let joined = target.hasPrefix("/") ? target : "/" + base + "/" + target
                let normalized = (joined as NSString).standardizingPath.trimmingCharacters(in: CharacterSet(charactersIn: "/"))
                targets[id] = normalized.removingPercentEncoding ?? normalized
                if attributes["Type"]?.hasSuffix("/officeDocument") == true { targets["main"] = targets[id] }
            }
        }
        return targets
    }

    func read(type: String, active: () -> Bool, segment: DocumentTextReader.Segment) throws {
        let main = files["_rels/.rels"] == nil ? nil : try relationships("_rels/.rels")["main"]
        switch type {
        case "xlsx": try sheets(main ?? "xl/workbook.xml", active: active, segment: segment)
        case "docx":
            let main = main ?? "word/document.xml"
            for name in [main] + files.keys.filter({ path in path != main && ["header", "footer", "footnotes", "endnotes", "comments"].contains { path.hasPrefix("word/" + $0) } }).sorted() {
                try paragraphs(name, position: "", active: active, segment: segment)
            }
        default:
            let presentation = main ?? "ppt/presentation.xml"
            let targets = try relationships(rels(presentation))
            var slide = 0
            try parse(presentation) {
                guard case let .start("sldId", attributes) = $0 else { return }
                guard let id = attributes["r:id"], let part = targets[id] else { throw ContentSkip.unreadable }
                slide += 1
                let position = "slide \(slide)"
                try paragraphs(part, position: position, active: active, segment: segment)
                let rels = rels(part)
                if files[rels] != nil {
                    for target in try relationships(rels).values where target.contains("notesSlides/") {
                        try paragraphs(target, position: position, active: active, segment: segment)
                    }
                }
            }
            if slide == 0 { throw ContentSkip.unreadable }
        }
    }

    private func paragraphs(_ name: String, position: String, active: () -> Bool, segment: DocumentTextReader.Segment) throws {
        var paragraphs = [String]()
        var capture = false
        try parse(name) {
            switch $0 {
            case .start("p", _): paragraphs.append("")
            case .start("t", _): capture = true
            case .end("t"): capture = false
            case .start("tab", _), .start("br", _):
                if !paragraphs.isEmpty { paragraphs[paragraphs.count - 1] += " " }
            case .text(let value) where capture:
                if !paragraphs.isEmpty { paragraphs[paragraphs.count - 1] += value }
            case .end("p"):
                guard active() else { throw CancellationError() }
                if let text = paragraphs.popLast() { try segment(text, position) }
            default: break
            }
        }
    }

    private func sheets(_ workbook: String, active: () -> Bool, segment: DocumentTextReader.Segment) throws {
        let targets = try relationships(rels(workbook))
        var shared = [String]()
        var dates = [Bool]()
        var uses1904 = false
        if files["xl/sharedStrings.xml"] != nil {
            var text = ""
            var capture = false
            try parse("xl/sharedStrings.xml") {
                switch $0 {
                case .start("t", _): capture = true
                case .end("t"): capture = false
                case .text(let part) where capture: text += part
                case .end("si"): shared.append(text); text = ""
                default: break
                }
            }
        }
        if files["xl/styles.xml"] != nil {
            var codes = [Int: String]()
            var cells = false
            try parse("xl/styles.xml") {
                switch $0 {
                case .start("cellXfs", _): cells = true
                case .end("cellXfs"): cells = false
                case .start("numFmt", let attrs): codes[Int(attrs["numFmtId"] ?? "") ?? -1] = attrs["formatCode"]
                case .start("xf", let attrs) where cells:
                    let format = Int(attrs["numFmtId"] ?? "") ?? 0
                    dates.append(ExcelDateFormat.isDateFormat(id: format, code: codes[format]))
                default: break
                }
            }
        }
        try parse(workbook) {
            guard case let .start(tag, attrs) = $0 else { return }
            if tag == "workbookPr" { uses1904 = ["true", "1"].contains(attrs["date1904"] ?? "") }
            guard tag == "sheet", (attrs["state"] ?? "visible") == "visible" else { return }
            guard let id = attrs["r:id"], let target = targets[id], let name = attrs["name"] else { throw ContentSkip.unreadable }
            if target.contains("/chartsheets/") { return }
            var row = [String]()
            var value = ""
            var capture = false
            var type = ""
            var date = false
            try parse(target) {
                switch $0 {
                case .start("c", let cell):
                    type = cell["t"] ?? "n"
                    let style = Int(cell["s"] ?? "") ?? 0
                    date = dates.indices.contains(style) && dates[style]
                    value = ""
                case .start("v", _), .start("t", _): capture = true
                case .end("v"), .end("t"): capture = false
                case .text(let part) where capture: value += part
                case .end("c"):
                    if type == "s", let index = Int(value), shared.indices.contains(index) { value = shared[index] }
                    if type == "n", date, let serial = Double(value) { value = ExcelDateFormat.dateText(serial: serial, uses1904: uses1904) ?? value }
                    if type == "b" { value = value == "1" ? "TRUE" : "FALSE" }
                    row.append(value)
                case .end("row"):
                    guard active() else { throw CancellationError() }
                    try segment(row.joined(separator: " "), "sheet " + name)
                    row.removeAll(keepingCapacity: true)
                default: break
                }
            }
        }
    }
}
