import Foundation

final class DetoursExcelWorksheetReader: NSObject, XMLParserDelegate {
    struct Cell {
        /// Set when the cell points into the shared string table rather than carrying its own text.
        var sharedIndex: Int?
        var text: String = ""
        var isNumeric: Bool

        func resolvedText(sharedStrings: [String]) -> String {
            guard let sharedIndex else { return text }
            guard sharedIndex >= 0, sharedIndex < sharedStrings.count else { return "" }
            return sharedStrings[sharedIndex]
        }
    }

    struct ParsedRow {
        var number: Int
        var cells: [Int: Cell]
    }

    private(set) var cells: [ParsedRow] = []
    private(set) var needsSharedStrings = false

    private let styles: WorkbookStyles
    private let uses1904: Bool

    private var currentRow: ParsedRow?
    private var fallbackRowNumber = 0
    private var currentColumn = 0
    private var fallbackColumn = 0
    private var currentType: String?
    private var currentStyleIndex: Int?
    private var value = ""
    private var collectingValue = false
    private var collectingInline = false
    private var inlineText = ""

    init(styles: WorkbookStyles, uses1904: Bool) {
        self.styles = styles
        self.uses1904 = uses1904
    }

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
        guard !Task.isCancelled else {
            parser.abortParsing()
            return
        }
        switch officeLocalName(elementName) {
        case "row":
            guard fallbackRowNumber < DetoursExcelWorkbook.maximumRowNumber else {
                parser.abortParsing()
                return
            }
            let number: Int
            if let reference = attributes["r"] {
                guard let parsed = Int(reference), parsed > 0,
                      parsed <= DetoursExcelWorkbook.maximumRowNumber else {
                    parser.abortParsing()
                    return
                }
                number = parsed
            } else {
                number = fallbackRowNumber + 1
            }
            fallbackRowNumber = number
            currentRow = ParsedRow(number: number, cells: [:])
            fallbackColumn = 0
        case "c":
            if let reference = attributes["r"] {
                guard let column = DetoursExcelWorkbook.columnIndex(fromReference: reference) else {
                    parser.abortParsing()
                    return
                }
                currentColumn = column
            } else {
                currentColumn = fallbackColumn
            }
            guard currentColumn < DetoursExcelWorkbook.maximumWorksheetColumnCount else {
                parser.abortParsing()
                return
            }
            fallbackColumn = currentColumn + 1
            currentType = attributes["t"]
            currentStyleIndex = attributes["s"].flatMap(Int.init)
            value = ""
            inlineText = ""
        case "v":
            collectingValue = true
        case "is":
            collectingInline = true
        case "t":
            if collectingInline { collectingValue = true }
        default:
            break
        }
    }

    func parser(_ parser: XMLParser, foundCharacters string: String) {
        guard collectingValue else { return }
        if collectingInline {
            inlineText.append(string)
        } else {
            value.append(string)
        }
    }

    func parser(
        _ parser: XMLParser,
        didEndElement elementName: String,
        namespaceURI: String?,
        qualifiedName: String?
    ) {
        switch officeLocalName(elementName) {
        case "v", "t":
            collectingValue = false
        case "is":
            collectingInline = false
        case "c":
            finishCell()
        case "row":
            if let row = currentRow, !row.cells.isEmpty {
                cells.append(row)
            }
            currentRow = nil
        default:
            break
        }
    }

    private func finishCell() {
        guard currentRow != nil else { return }
        let cell: Cell?

        switch currentType {
        case "s":
            needsSharedStrings = true
            cell = Int(value.trimmingCharacters(in: .whitespacesAndNewlines))
                .map { Cell(sharedIndex: $0, isNumeric: false) }
        case "inlineStr":
            cell = inlineText.isEmpty ? nil : Cell(text: inlineText, isNumeric: false)
        case "str", "e":
            cell = value.isEmpty ? nil : Cell(text: value, isNumeric: false)
        case "b":
            cell = value.isEmpty ? nil : Cell(text: value == "1" ? "TRUE" : "FALSE", isNumeric: false)
        default:
            if value.isEmpty {
                cell = nil
            } else if styles.isDate(styleIndex: currentStyleIndex), let serial = Double(value) {
                cell = Cell(text: Self.dateText(serial: serial, uses1904: uses1904) ?? value, isNumeric: false)
            } else {
                // Stored exactly as written. Reformatting is how a spreadsheet turns an order number
                // into scientific notation.
                cell = Cell(text: value, isNumeric: Double(value) != nil)
            }
        }

        if let cell {
            currentRow?.cells[currentColumn] = cell
        }
        currentType = nil
        currentStyleIndex = nil
        value = ""
        inlineText = ""
    }

    /// Turns a serial into a date the way Excel shows it.
    ///
    /// Day zero is 30 December 1899, not 31 December, because Excel believes 1900 was a leap year
    /// and counts a 29 February that never happened. That phantom day only affects serials below it,
    /// which are shifted back by one to land on the date Excel prints.
    static func dateText(serial: Double, uses1904: Bool) -> String? {
        let maximumExclusive = uses1904 ? 2_957_004.0 : 2_958_466.0
        guard serial.isFinite, serial >= 0, serial < maximumExclusive else { return nil }
        var days = serial
        if !uses1904, days < 60 {
            days += 1
        }
        let epoch = uses1904
            ? DateComponents(year: 1904, month: 1, day: 1)
            : DateComponents(year: 1899, month: 12, day: 30)

        var calendar = Calendar(identifier: .gregorian)
        guard let timeZone = TimeZone(identifier: "UTC") else { return nil }
        calendar.timeZone = timeZone
        guard let base = calendar.date(from: epoch) else { return nil }

        let whole = days.rounded(.down)
        let fraction = days - whole
        // Times are fractions of a day and carry float noise, so they are settled to the second.
        let seconds = (fraction * 86_400).rounded()
        guard let wholeDays = Int(exactly: whole),
              let moment = calendar.date(byAdding: .day, value: wholeDays, to: base) else {
            return nil
        }
        let stamp = moment.addingTimeInterval(seconds)
        guard (1...9_999).contains(calendar.component(.year, from: stamp)) else { return nil }

        let formatter = DateFormatter()
        formatter.calendar = calendar
        formatter.timeZone = timeZone
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = seconds > 0 ? "yyyy-MM-dd HH:mm:ss" : "yyyy-MM-dd"
        return formatter.string(from: stamp)
    }
}
