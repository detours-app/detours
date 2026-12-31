import XCTest
@testable import DetoursProcess

final class DocumentTextReaderTests: XCTestCase {
    func testReadsEachDocumentType() throws {
        let fixture = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .deletingLastPathComponent().appendingPathComponent("resources/fixtures/content-search")
        func read(_ file: FileHandle, _ type: String, running: Bool = true) throws -> [String] {
            try file.seek(toOffset: 0)
            var lines = [String]()
            try DocumentTextReader.read(file, type: type, active: { running }, segment: { value, position in
                lines.append(position + "|" + value.split(whereSeparator: { $0.isWhitespace }).joined(separator: " "))
            })
            return lines
        }
        func scratch(_ data: Data) throws -> FileHandle {
            let handle = try OfficeParts.scratch()
            try handle.write(contentsOf: data)
            try handle.seek(toOffset: 0)
            return handle
        }
        func office(_ parts: [String: String]) throws -> FileHandle {
            let output = try scratch(Data())
            let entries = try parts.map { name, text in
                SevenZipArchiveWriter.Entry(name: name, input: try scratch(Data(text.utf8)), size: UInt64(text.utf8.count),
                                            directory: false, mode: 0o600, modified: Date())
            }
            try SevenZipArchiveWriter.create(entries: entries, output: output, password: nil, format: .zip, progress: { _ in })
            return output
        }
        let pdf = try FileHandle(forReadingFrom: fixture.appendingPathComponent("files/kündung.pdf"))
        XCTAssertTrue(try read(pdf, "pdf").contains { $0.hasPrefix("page 2|") && $0.contains("notice period") })
        XCTAssertThrowsError(try read(pdf, "pdf", running: false)) { XCTAssertTrue($0 is CancellationError) }
        let locked = try FileHandle(forReadingFrom: fixture.appendingPathComponent("locked.pdf"))
        XCTAssertThrowsError(try read(locked, "pdf")) { XCTAssertEqual($0 as? ContentSkip, .passwordProtected) }
        var blank = try Data(contentsOf: fixture.appendingPathComponent("files/jp.pdf"))
        let start = try XCTUnwrap(blank.range(of: Data("BT ".utf8))).lowerBound
        let end = try XCTUnwrap(blank.range(of: Data(" ET".utf8))).upperBound
        blank.replaceSubrange(start..<end, with: Data(repeating: 32, count: end - start))
        XCTAssertThrowsError(try read(scratch(blank), "pdf")) { XCTAssertEqual($0 as? ContentSkip, .noText) }
        XCTAssertThrowsError(try read(scratch(Data("damaged".utf8)), "pdf"))
        XCTAssertThrowsError(try read(scratch(Data([208, 207, 17, 224, 161, 177, 26, 225])), "docx")) {
            XCTAssertEqual($0 as? ContentSkip, .passwordProtected)
        }
        let word = try office(["word/document.xml": "<p><t>notice</t><br/><t><![CDATA[period]]>&amp;&#65;</t><mc:Fallback><t>duplicate</t></mc:Fallback></p>"])
        XCTAssertEqual(try read(word, "docx"), ["|notice period&A"])
        XCTAssertThrowsError(try read(office(["word/document.xml": "<!DOCTYPE p><p/>"]), "docx"))
        let slides = try office([
            "ppt/presentation.xml": "<p><sldId r:id='a'/></p>",
            "ppt/_rels/presentation.xml.rels": "<Relationship Id='a' Target='slides/slide4.xml'/>",
            "ppt/slides/slide4.xml": "<p><t>slide</t></p>",
            "ppt/slides/_rels/slide4.xml.rels": "<Relationship Id='b' Target='../notesSlides/notesSlide2.xml'/>",
            "ppt/notesSlides/notesSlide2.xml": "<p><t>notes</t></p>"
        ])
        XCTAssertEqual(try read(slides, "pptx"), ["slide 1|slide", "slide 1|notes"])
        let book = try office([
            "xl/workbook.xml": "<workbook><sheet name='Date' r:id='a'/><sheet name='Secret' state='hidden' r:id='b'/></workbook>",
            "xl/_rels/workbook.xml.rels": "<Relationship Id='a' Target='worksheets/sheet1.xml'/>",
            "xl/styles.xml": "<cellXfs><xf numFmtId='14'/></cellXfs>",
            "xl/worksheets/sheet1.xml": "<row><c s='0'><v>1</v></c></row>"
        ])
        XCTAssertEqual(try read(book, "xlsx"), ["sheet Date|1900-01-01"])
        let alternate = try office([
            "_rels/.rels": "<Relationships><Relationship Type='http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument' Target='word/document2.xml' Id='main'/></Relationships>",
            "word/document2.xml": "<p><t>alternate</t></p>"
        ])
        XCTAssertEqual(try read(alternate, "docx"), ["|alternate"])
        let nested = try office(["word/document.xml": "<p><t>notice </t><txbxContent><p><t>box</t></p></txbxContent><t>period</t></p>"])
        XCTAssertEqual(try read(nested, "docx").sorted(), ["|box", "|notice period"])
        let chart = try office([
            "xl/workbook.xml": "<workbook><sheet name='Main' r:id='a'/><sheet name='Chart' r:id='b'/></workbook>",
            "xl/_rels/workbook.xml.rels": "<Relationships><Relationship Id='a' Target='worksheets/sheet1.xml'/><Relationship Id='b' Target='chartsheets/sheet1.xml'/></Relationships>",
            "xl/worksheets/sheet1.xml": "<row><c><v>42</v></c></row>"
        ])
        XCTAssertEqual(try read(chart, "xlsx"), ["sheet Main|42"])
        let custom = try office([
            "xl/workbook.xml": "<workbook><sheet name='Data' r:id='a'/></workbook>",
            "xl/_rels/workbook.xml.rels": "<Relationship Id='a' Target='/xl/worksheets/a.xml'/>",
            "xl/worksheets/a.xml": "<row><c><v>42</v></c></row>"
        ])
        XCTAssertEqual(try read(custom, "xlsx"), ["sheet Data|42"])
        let prefix = try office([
            "ppt/presentation.xml": "<p xmlns:q='http://schemas.openxmlformats.org/officeDocument/2006/relationships'><sldId id='7' q:id='a'/></p>",
            "ppt/_rels/presentation.xml.rels": "<Relationship Id='a' Target='slides/slide4.xml'/>",
            "ppt/slides/slide4.xml": "<p><t>slide</t></p>"
        ])
        XCTAssertEqual(try read(prefix, "pptx"), ["slide 1|slide"])
        let row = "<row><c t='inlineStr'><is><t>Rechnung für Zürich geprüft</t></is></c></row>"
        let count = (30 << 20) / row.utf8.count
        let data = Data(("<worksheet>" + String(repeating: row, count: count) + "</worksheet>").utf8)
        let scanStart = ContinuousClock.now
        var xml = try OfficeXMLScanner(data)
        var rows = 0
        try xml.scan { if case .end("row") = $0 { rows += 1 } }
        print("RESULT scanned 30 MiB in \(scanStart.duration(to: .now))")
        XCTAssertEqual(rows, count)
        let base = [
            "xl/workbook.xml": "<workbook><sheet name='Main' r:id='a'/></workbook>",
            "xl/_rels/workbook.xml.rels": "<Relationship Id='a' Target='worksheets/sheet1.xml'/>"
        ]
        var large = base
        large["xl/worksheets/sheet1.xml"] = String(data: data, encoding: .utf8)
        let workbook = try office(large)
        let readStart = ContinuousClock.now
        XCTAssertEqual(try read(workbook, "xlsx").count, count)
        print("RESULT read 30 MiB workbook in \(readStart.duration(to: .now))")
        var pivot = base
        pivot["xl/worksheets/sheet1.xml"] = "<row><c><v>7</v></c></row>"
        pivot["xl/pivotCache/pivotCacheRecords1.xml"] = String(repeating: "x", count: (64 << 20) + 1)
        XCTAssertEqual(try read(office(pivot), "xlsx"), ["sheet Main|7"])
        let huge = try office(["word/document.xml": String(repeating: "x", count: (64 << 20) + 1)])
        XCTAssertThrowsError(try read(huge, "docx")) { XCTAssertEqual($0 as? ContentSkip, .tooLarge) }
        #if os(Linux)
        XCTAssertThrowsError(try PopplerTables.install(in: fixture)) { XCTAssertEqual($0 as? ContentSkip, .pdfReaderUnavailable) }
        #endif
    }
}
