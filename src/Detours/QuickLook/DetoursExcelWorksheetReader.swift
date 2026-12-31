import DetoursProcess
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
                cell = Cell(text: ExcelDateFormat.dateText(serial: serial, uses1904: uses1904) ?? value, isNumeric: false)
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
}
