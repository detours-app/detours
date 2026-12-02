import Foundation

enum DetoursExcelWorkbookError: Error, Equatable {
    /// The strict flavour of Office Open XML, which uses different namespaces and stores dates as
    /// text. Rare enough to hand back to the system rather than to read badly.
    case strictFormat
    case noSheets
    case corrupt
}

/// The first visible sheet of a workbook, read into rows of text ready to be drawn as a grid.
///
/// Values are carried through exactly as the file stores them. The one conversion is a date: a date
/// in a workbook is an ordinary number whose style says to show it as a date, so leaving it alone
/// would show a five-digit serial where the reader expects a day.
struct DetoursExcelWorkbook: Equatable {
    static let maximumColumnCount = DetoursPreviewGrid.maximumColumnCount
    static let maximumWorksheetColumnCount = 16_384
    static let maximumRowNumber = 1_048_576
    static let maximumRenderedCells = 1_000_000

    let sheetName: String

    /// Every row of the used range, keyed by the sheet's own row number so a gap stays a gap.
    let rows: [(number: Int, values: [String])]

    let columnCount: Int

    /// Column indices, zero based, whose non-empty cells are all numbers. Alignment reads from this
    /// rather than from guessing at the text.
    let numericColumns: Set<Int>

    static func == (lhs: DetoursExcelWorkbook, rhs: DetoursExcelWorkbook) -> Bool {
        lhs.sheetName == rhs.sheetName
            && lhs.columnCount == rhs.columnCount
            && lhs.numericColumns == rhs.numericColumns
            && lhs.rows.count == rhs.rows.count
            && zip(lhs.rows, rhs.rows).allSatisfy { $0.number == $1.number && $0.values == $1.values }
    }

    static func read(archive: DetoursOfficeArchive) throws -> DetoursExcelWorkbook {
        let workbookData = try archive.data(forEntry: "xl/workbook.xml")
        let workbook = try WorkbookIndex.parse(workbookData)

        let relationships = (try? archive.data(forEntry: "xl/_rels/workbook.xml.rels"))
            .map(WorkbookRelationships.parse) ?? WorkbookRelationships()

        // The first sheet the reader would see in Excel, which is the first one not hidden.
        guard let sheet = workbook.sheets.first(where: { !$0.isHidden }) ?? workbook.sheets.first else {
            throw DetoursExcelWorkbookError.noSheets
        }
        guard let target = sheet.relationshipID.flatMap({ relationships.targets[$0] }) else {
            throw DetoursExcelWorkbookError.corrupt
        }

        let sheetData = try archive.data(forEntry: Self.partPath(for: target))
        let styles = (try? archive.data(forEntry: "xl/styles.xml")).map(WorkbookStyles.parse) ?? WorkbookStyles()
        let sheetReader = DetoursExcelWorksheetReader(styles: styles, uses1904: workbook.uses1904)
        guard sheetReader.parse(sheetData) else {
            throw DetoursExcelWorkbookError.corrupt
        }

        // The shared string table is only required when a cell actually points into it. A workbook
        // that never does is complete without it.
        var sharedStrings: [String] = []
        if sheetReader.needsSharedStrings {
            let stringsData = try archive.data(forEntry: "xl/sharedStrings.xml")
            sharedStrings = SharedStrings.parse(stringsData)
        }

        return try Self.assemble(
            sheetName: sheet.name,
            cells: sheetReader.cells,
            sharedStrings: sharedStrings
        )
    }

    /// Relationship targets are written relative to the part that declares them, which for the
    /// workbook means relative to `xl/`.
    static func partPath(for target: String) -> String {
        if target.hasPrefix("/") {
            return String(target.dropFirst())
        }
        if target.hasPrefix("xl/") {
            return target
        }
        return "xl/" + target
    }

    private static func assemble(
        sheetName: String,
        cells: [DetoursExcelWorksheetReader.ParsedRow],
        sharedStrings: [String]
    ) throws -> DetoursExcelWorkbook {
        var resolved: [(number: Int, values: [Int: String])] = []
        var widest = 0
        var populated = Set<Int>()
        var textColumns = Set<Int>()

        // Whether a column holds numbers is settled from the cell types the file itself carries,
        // which is better evidence than reading the text back and guessing at it.
        for row in cells {
            try Task.checkCancellation()
            var values: [Int: String] = [:]
            for (column, cell) in row.cells {
                let text = cell.resolvedText(sharedStrings: sharedStrings)
                guard !text.isEmpty else { continue }
                guard column < maximumColumnCount else { throw DetoursExcelWorkbookError.corrupt }
                values[column] = text
                widest = max(widest, column + 1)
                populated.insert(column)
                if !cell.isNumeric {
                    textColumns.insert(column)
                }
            }
            if !values.isEmpty {
                resolved.append((row.number, values))
            }
        }

        // A column nothing was ever written into is not a column of numbers.
        let numericColumns = populated.subtracting(textColumns)

        guard widest <= maximumColumnCount,
              widest == 0 || resolved.count <= maximumRenderedCells / widest else {
            throw DetoursExcelWorkbookError.corrupt
        }
        let dense = resolved.map { row in
            (
                number: row.number,
                values: (0..<widest).map { row.values[$0] ?? "" }
            )
        }
        return DetoursExcelWorkbook(
            sheetName: sheetName,
            rows: dense,
            columnCount: widest,
            numericColumns: numericColumns
        )
    }

    /// `AB1` to 27, so a cell can be placed by the address it carries rather than by counting the
    /// cells before it, which sparse rows make meaningless.
    static func columnIndex(fromReference reference: String) -> Int? {
        var index = 0
        var row = 0
        var readingRow = false
        for ascii in reference.utf8 {
            if !readingRow, (65...90).contains(ascii) || (97...122).contains(ascii) {
                let letter = Int(ascii >= 97 ? ascii - 96 : ascii - 64)
                guard index <= (maximumWorksheetColumnCount - letter) / 26 else { return nil }
                index = index * 26 + letter
            } else if (48...57).contains(ascii), index > 0 {
                readingRow = true
                let digit = Int(ascii - 48)
                guard row <= (maximumRowNumber - digit) / 10 else { return nil }
                row = row * 10 + digit
            } else {
                return nil
            }
        }
        return readingRow && row > 0 ? index - 1 : nil
    }

    /// `27` to `AB`, for the header row of the grid.
    static func columnLetters(_ index: Int) -> String {
        var remaining = index + 1
        var letters = ""
        while remaining > 0 {
            let residue = (remaining - 1) % 26
            letters = String(UnicodeScalar(UInt8(65 + residue))) + letters
            remaining = (remaining - 1) / 26
        }
        return letters
    }
}

// MARK: - Workbook part

private struct WorkbookIndex {
    struct Sheet {
        let name: String
        let relationshipID: String?
        let isHidden: Bool
    }

    let sheets: [Sheet]
    let uses1904: Bool

    static func parse(_ data: Data) throws -> WorkbookIndex {
        let reader = WorkbookReader()
        guard reader.parse(data) else { throw DetoursExcelWorkbookError.corrupt }
        if reader.isStrictFormat { throw DetoursExcelWorkbookError.strictFormat }
        guard !reader.sheets.isEmpty else { throw DetoursExcelWorkbookError.noSheets }
        return WorkbookIndex(sheets: reader.sheets, uses1904: reader.uses1904)
    }
}

private final class WorkbookReader: NSObject, XMLParserDelegate {
    var sheets: [WorkbookIndex.Sheet] = []
    var uses1904 = false
    var isStrictFormat = false

    func parse(_ data: Data) -> Bool {
        let parser = XMLParser(data: data)
        parser.delegate = self
        return parser.parse()
    }

    func parser(
        _ parser: XMLParser,
        didStartElement elementName: String,
        namespaceURI: String?,
        qualifiedName: String?,
        attributes: [String: String]
    ) {
        switch officeLocalName(elementName) {
        case "workbook":
            if let namespace = attributes["xmlns"], namespace.contains("purl.oclc.org") {
                isStrictFormat = true
            }
        case "workbookPr":
            // The flag is an XML boolean, so it arrives as any of these four spellings.
            if let value = attributes["date1904"] ?? attributes["dateCompatibility"] {
                uses1904 = value == "1" || value.lowercased() == "true"
            }
        case "sheet":
            let state = attributes["state"]?.lowercased()
            sheets.append(
                WorkbookIndex.Sheet(
                    name: attributes["name"] ?? "Sheet",
                    relationshipID: attributes.first { officeLocalName($0.key) == "id" }?.value,
                    isHidden: state == "hidden" || state == "veryhidden"
                )
            )
        default:
            break
        }
    }
}

private struct WorkbookRelationships {
    var targets: [String: String] = [:]

    static func parse(_ data: Data) -> WorkbookRelationships {
        let reader = RelationshipsReader()
        _ = reader.parse(data)
        return WorkbookRelationships(targets: reader.targets)
    }
}

private final class RelationshipsReader: NSObject, XMLParserDelegate {
    var targets: [String: String] = [:]

    func parse(_ data: Data) -> Bool {
        let parser = XMLParser(data: data)
        parser.delegate = self
        return parser.parse()
    }

    func parser(
        _ parser: XMLParser,
        didStartElement elementName: String,
        namespaceURI: String?,
        qualifiedName: String?,
        attributes: [String: String]
    ) {
        guard officeLocalName(elementName) == "Relationship",
              let id = attributes["Id"], let target = attributes["Target"] else { return }
        targets[id] = target
    }
}

// MARK: - Shared strings

private enum SharedStrings {
    static func parse(_ data: Data) -> [String] {
        let reader = SharedStringsReader()
        _ = reader.parse(data)
        return reader.strings
    }
}

private final class SharedStringsReader: NSObject, XMLParserDelegate {
    var strings: [String] = []

    private var current: String?
    private var collecting = false
    private var phoneticDepth = 0

    func parse(_ data: Data) -> Bool {
        let parser = XMLParser(data: data)
        parser.delegate = self
        return parser.parse()
    }

    func parser(
        _ parser: XMLParser,
        didStartElement elementName: String,
        namespaceURI: String?,
        qualifiedName: String?,
        attributes: [String: String]
    ) {
        switch officeLocalName(elementName) {
        case "si":
            // An empty entry still occupies its index, and dropping it shifts every later string.
            current = ""
        case "rPh":
            phoneticDepth += 1
        case "t":
            collecting = phoneticDepth == 0
        default:
            break
        }
    }

    func parser(_ parser: XMLParser, foundCharacters string: String) {
        guard collecting, current != nil else { return }
        current?.append(string)
    }

    func parser(
        _ parser: XMLParser,
        didEndElement elementName: String,
        namespaceURI: String?,
        qualifiedName: String?
    ) {
        switch officeLocalName(elementName) {
        case "si":
            strings.append(current ?? "")
            current = nil
        case "rPh":
            phoneticDepth = max(0, phoneticDepth - 1)
        case "t":
            collecting = false
        default:
            break
        }
    }
}

// MARK: - Styles

/// Which cell formats mean "this number is a date".
struct WorkbookStyles {
    /// Cell format index to whether that format shows a date or a time.
    var dateFormats: [Int: Bool] = [:]

    func isDate(styleIndex: Int?) -> Bool {
        guard let styleIndex else { return false }
        return dateFormats[styleIndex] ?? false
    }

    static func parse(_ data: Data) -> WorkbookStyles {
        let reader = StylesReader()
        _ = reader.parse(data)
        var resolved: [Int: Bool] = [:]
        for (index, numberFormatID) in reader.cellFormats.enumerated() {
            resolved[index] = isDateFormat(id: numberFormatID, code: reader.customCodes[numberFormatID])
        }
        return WorkbookStyles(dateFormats: resolved)
    }

    /// Built-in identifiers 14 to 22 and 45 to 47 are the dates and times Excel ships, and they are
    /// usually not written into the file at all, so they have to be known rather than read. Anything
    /// custom is decided by looking at the format code itself.
    static func isDateFormat(id: Int, code: String?) -> Bool {
        if (14...22).contains(id) || (45...47).contains(id) {
            return true
        }
        guard let code else { return false }
        return codeShowsDate(code)
    }

    /// Looks for a date or time token in a format code, ignoring the parts that only decorate it:
    /// quoted literals, escaped characters, and the bracketed colour and condition sections.
    static func codeShowsDate(_ code: String) -> Bool {
        var inQuotes = false
        var inBrackets = false
        var escaped = false
        for character in code {
            if escaped {
                escaped = false
                continue
            }
            switch character {
            case "\\":
                escaped = true
            case "\"":
                inQuotes.toggle()
            case "[":
                inBrackets = true
            case "]":
                inBrackets = false
            case "y", "Y", "d", "D", "h", "H", "s", "S":
                // A lone `m` is left out on purpose: it means minutes as often as months, and a
                // format carrying a real date always carries a year or a day beside it.
                if !inQuotes && !inBrackets { return true }
            default:
                break
            }
        }
        return false
    }
}

private final class StylesReader: NSObject, XMLParserDelegate {
    var customCodes: [Int: String] = [:]
    var cellFormats: [Int] = []

    private var inCellFormats = false

    func parse(_ data: Data) -> Bool {
        let parser = XMLParser(data: data)
        parser.delegate = self
        return parser.parse()
    }

    func parser(
        _ parser: XMLParser,
        didStartElement elementName: String,
        namespaceURI: String?,
        qualifiedName: String?,
        attributes: [String: String]
    ) {
        switch officeLocalName(elementName) {
        case "numFmt":
            if let id = attributes["numFmtId"].flatMap(Int.init), let code = attributes["formatCode"] {
                customCodes[id] = code
            }
        case "cellXfs":
            inCellFormats = true
        case "xf":
            // Only the cell formats are indexed by a cell's style attribute; the named ones above
            // them share the element name and must not shift the indices.
            if inCellFormats {
                cellFormats.append(attributes["numFmtId"].flatMap(Int.init) ?? 0)
            }
        default:
            break
        }
    }

    func parser(
        _ parser: XMLParser,
        didEndElement elementName: String,
        namespaceURI: String?,
        qualifiedName: String?
    ) {
        if officeLocalName(elementName) == "cellXfs" {
            inCellFormats = false
        }
    }
}
