import Foundation
import XCTest
@testable import Detours

final class DetoursOfficeArchiveTests: XCTestCase {
    func testStoredEntryIsReadVerbatim() throws {
        var builder = OfficeFixtureBuilder()
        builder.add("word/document.xml", "<w:document/>", deflated: false)
        let archive = try DetoursOfficeArchive(data: builder.archiveData())

        let bytes = try archive.data(forEntry: "word/document.xml")

        XCTAssertEqual(String(bytes: bytes, encoding: .utf8), "<w:document/>")
    }

    func testDeflatedEntryInflates() throws {
        let body = String(repeating: "<w:p><w:r><w:t>text</w:t></w:r></w:p>", count: 200)
        var builder = OfficeFixtureBuilder()
        builder.add("word/document.xml", body)
        let archive = try DetoursOfficeArchive(data: builder.archiveData())

        let bytes = try archive.data(forEntry: "word/document.xml")

        XCTAssertEqual(String(bytes: bytes, encoding: .utf8), body)
    }

    func testMissingEntryReportsNotFound() throws {
        var builder = OfficeFixtureBuilder()
        builder.add("word/document.xml", "<w:document/>")
        let archive = try DetoursOfficeArchive(data: builder.archiveData())

        XCTAssertThrowsError(try archive.data(forEntry: "word/styles.xml")) { error in
            XCTAssertEqual(
                error as? DetoursOfficeArchiveError,
                .entryNotFound("word/styles.xml")
            )
        }
    }

    func testEncryptedEntryIsRefused() throws {
        var builder = OfficeFixtureBuilder()
        builder.isEncrypted = true
        builder.add("word/document.xml", "<w:document/>")
        let archive = try DetoursOfficeArchive(data: builder.archiveData())

        XCTAssertThrowsError(try archive.data(forEntry: "word/document.xml")) { error in
            XCTAssertEqual(error as? DetoursOfficeArchiveError, .encrypted)
        }
    }

    func testPartBeyondTheCeilingStopsReading() throws {
        var builder = OfficeFixtureBuilder()
        builder.add("word/document.xml", String(repeating: "a", count: 200))
        let archive = try DetoursOfficeArchive(data: builder.archiveData(), partByteLimit: 100)

        // The declared size is refused before a byte is read, so a container claiming to be small
        // cannot unpack into something enormous.
        XCTAssertThrowsError(try archive.data(forEntry: "word/document.xml")) { error in
            XCTAssertEqual(error as? DetoursOfficeArchiveError, .expansionLimitExceeded)
        }
    }

    func testDocumentBeyondTheTotalCeilingStopsReading() throws {
        var builder = OfficeFixtureBuilder()
        for index in 0..<3 {
            builder.add("part\(index).xml", String(repeating: "a", count: 100))
        }
        let archive = try DetoursOfficeArchive(
            data: builder.archiveData(),
            partByteLimit: 100,
            documentByteLimit: 150
        )

        // Each part fits on its own; together they do not.
        XCTAssertNoThrow(try archive.data(forEntry: "part0.xml"))
        XCTAssertThrowsError(try archive.data(forEntry: "part1.xml")) { error in
            XCTAssertEqual(error as? DetoursOfficeArchiveError, .expansionLimitExceeded)
        }
    }

    func testTruncatedContainerFailsCleanly() throws {
        var builder = OfficeFixtureBuilder()
        builder.add("word/document.xml", "<w:document/>")
        let whole = builder.archiveData()
        let cut = whole.prefix(whole.count / 2)

        XCTAssertThrowsError(try DetoursOfficeArchive(data: Data(cut)))
    }

    func testZIP64LocatorBeyondIntIsRejected() {
        XCTAssertThrowsError(try DetoursOfficeArchive(data: zip64Directory(locatorOffset: .max)))
    }

    func testZIP64LocatorAtIntLimitIsRejected() {
        XCTAssertThrowsError(try DetoursOfficeArchive(data: zip64Directory(locatorOffset: UInt64(Int.max))))
    }

    func testZIP64DirectorySizeBeyondIntIsRejected() {
        XCTAssertThrowsError(try DetoursOfficeArchive(data: zip64Directory(centralSize: .max)))
    }

    func testZIP64DirectoryOffsetBeyondIntIsRejected() {
        XCTAssertThrowsError(try DetoursOfficeArchive(data: zip64Directory(centralOffset: .max)))
    }

    func testZIP64MemberSizeBeyondIntIsRejected() {
        XCTAssertThrowsError(try DetoursOfficeArchive(data: zip64Member(uncompressedSize: .max)))
    }

    func testZIP64MemberCompressedSizeBeyondIntIsRejected() {
        XCTAssertThrowsError(try DetoursOfficeArchive(data: zip64Member(compressedSize: .max)))
    }

    func testZIP64MemberOffsetBeyondIntIsRejected() {
        XCTAssertThrowsError(try DetoursOfficeArchive(data: zip64Member(localOffset: .max)))
    }

    func testZIP64MemberOffsetAtIntLimitIsRejectedBeforePayloadArithmetic() throws {
        let archive = try DetoursOfficeArchive(data: zip64Member(localOffset: UInt64(Int.max)))

        XCTAssertThrowsError(try archive.data(forEntry: "part.xml"))
    }

    func testZIP64MemberWithinBoundsIsRead() throws {
        let archive = try DetoursOfficeArchive(data: zip64Member())

        XCTAssertEqual(try archive.data(forEntry: "part.xml"), Data("x".utf8))
    }

    private func zip64Directory(
        locatorOffset: UInt64 = 0,
        centralSize: UInt64 = 0,
        centralOffset: UInt64 = 0
    ) -> Data {
        var data = Data(repeating: 0, count: 98)
        put(UInt32(0x0606_4B50), into: &data, at: 0)
        put(centralSize, into: &data, at: 40)
        put(centralOffset, into: &data, at: 48)
        put(UInt32(0x0706_4B50), into: &data, at: 56)
        put(locatorOffset, into: &data, at: 64)
        put(UInt32(0x0605_4B50), into: &data, at: 76)
        put(UInt32.max, into: &data, at: 88)
        put(UInt32.max, into: &data, at: 92)
        return data
    }

    private func zip64Member(
        uncompressedSize: UInt64 = 1,
        compressedSize: UInt64 = 1,
        localOffset: UInt64 = 0
    ) -> Data {
        let name = Data("part.xml".utf8)
        var data = Data(repeating: 0, count: 30)
        put(UInt32(0x0403_4B50), into: &data, at: 0)
        put(UInt16(name.count), into: &data, at: 26)
        data.append(name)
        data.append(Data("x".utf8))
        let centralOffset = data.count
        var central = Data(repeating: 0, count: 46)
        put(UInt32(0x0201_4B50), into: &central, at: 0)
        put(UInt32.max, into: &central, at: 20)
        put(UInt32.max, into: &central, at: 24)
        put(UInt16(name.count), into: &central, at: 28)
        put(UInt16(28), into: &central, at: 30)
        put(UInt32.max, into: &central, at: 42)
        central.append(name)
        var extra = Data(repeating: 0, count: 28)
        put(UInt16(1), into: &extra, at: 0)
        put(UInt16(24), into: &extra, at: 2)
        put(uncompressedSize, into: &extra, at: 4)
        put(compressedSize, into: &extra, at: 12)
        put(localOffset, into: &extra, at: 20)
        central.append(extra)
        data.append(central)
        var end = Data(repeating: 0, count: 22)
        put(UInt32(0x0605_4B50), into: &end, at: 0)
        put(UInt32(central.count), into: &end, at: 12)
        put(UInt32(centralOffset), into: &end, at: 16)
        data.append(end)
        return data
    }

    private func put<T: FixedWidthInteger>(_ value: T, into data: inout Data, at offset: Int) {
        var littleEndian = value.littleEndian
        withUnsafeBytes(of: &littleEndian) { bytes in
            data.replaceSubrange(offset..<(offset + bytes.count), with: bytes)
        }
    }
}
