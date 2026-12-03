import Foundation

enum DetoursPreviewSource {
    static func richInput(from handle: FileHandle, byteLimit: Int) throws -> Data? {
        let data = try read(from: handle, count: max(0, byteLimit))
        try Task.checkCancellation()
        guard (try handle.read(upToCount: 1) ?? Data()).isEmpty else { return nil }
        return data
    }

    static func excerpt(from url: URL, edgeByteLimit: Int) throws -> (text: String, lossy: Bool) {
        let handle = try FileHandle(forReadingFrom: url)
        defer { try? handle.close() }
        let size = try handle.seekToEnd()
        let edge = max(0, edgeByteLimit)
        let edgeSize = UInt64(edge)
        try handle.seek(toOffset: 0)
        if size <= edgeSize || size - edgeSize <= edgeSize {
            let count = Int(exactly: size) ?? edge
            return decode(try read(from: handle, count: count))
        }

        let head = try read(from: handle, count: max(2, edge))
        let tailOffset = size - edgeSize
        try handle.seek(toOffset: tailOffset)
        let tail = try read(from: handle, count: edge)
        let first: (text: String, lossy: Bool)
        let last: (text: String, lossy: Bool)
        if DetoursPreviewKind.hasUTF16ByteOrderMark(head) {
            let littleEndian = head[head.startIndex] == 0xFF
            let encoding: String.Encoding = littleEndian ? .utf16LittleEndian : .utf16BigEndian
            let prefix = utf16Edge(Data(head.prefix(edge).dropFirst(2)), littleEndian: littleEndian, isHead: true)
            let suffix = utf16Edge(
                Data(tail.dropFirst(Int(tailOffset % 2))), littleEndian: littleEndian, isHead: false
            )
            first = decodeUTF16(prefix, encoding: encoding, littleEndian: littleEndian)
            last = decodeUTF16(suffix, encoding: encoding, littleEndian: littleEndian)
        } else {
            first = decode(completeUTF8Head(Data(head.prefix(edge))))
            last = decode(Data(tail.drop(while: { $0 & 0xC0 == 0x80 })))
        }
        return (
            first.text + "\n\n[... middle omitted by Detours preview guard ...]\n\n" + last.text,
            first.lossy || last.lossy
        )
    }

    static func decode(_ data: Data) -> (text: String, lossy: Bool) {
        if DetoursPreviewKind.hasUTF16ByteOrderMark(data),
           let text = String(data: data, encoding: .utf16) {
            return (text, false)
        }
        if let text = String(data: data, encoding: .utf8) {
            return (text, false)
        }
        // swiftlint:disable:next optional_data_string_conversion
        return (String(decoding: data, as: UTF8.self), true)
    }

    private static func read(from handle: FileHandle, count: Int) throws -> Data {
        var data = Data()
        while data.count < count {
            try Task.checkCancellation()
            let part = try handle.read(upToCount: min(64 * 1_024, count - data.count)) ?? Data()
            guard !part.isEmpty else { break }
            data.append(part)
        }
        return data
    }

    private static func completeUTF8Head(_ data: Data) -> Data {
        guard !data.isEmpty else { return data }
        var start = data.count - 1
        while start > 0, data[data.startIndex + start] & 0xC0 == 0x80 {
            start -= 1
        }
        let lead = data[data.startIndex + start]
        let width: Int
        switch lead {
        case 0xC2...0xDF: width = 2
        case 0xE0...0xEF: width = 3
        case 0xF0...0xF4: width = 4
        default: return data
        }
        return data.count - start < width ? Data(data.prefix(start)) : data
    }

    private static func utf16Edge(_ data: Data, littleEndian: Bool, isHead: Bool) -> Data {
        var result = Data(data.prefix(data.count - data.count % 2))
        guard result.count >= 2 else { return result }
        let offset = isHead ? result.count - 2 : 0
        let unit = codeUnit(result, at: offset, littleEndian: littleEndian)
        if isHead, (0xD800...0xDBFF).contains(unit) {
            result.removeLast(2)
        } else if !isHead, (0xDC00...0xDFFF).contains(unit) {
            result.removeFirst(2)
        }
        return result
    }

    private static func decodeUTF16(
        _ data: Data,
        encoding: String.Encoding,
        littleEndian: Bool
    ) -> (text: String, lossy: Bool) {
        if let text = String(data: data, encoding: encoding) { return (text, false) }
        let units = stride(from: 0, to: data.count, by: 2).map {
            codeUnit(data, at: $0, littleEndian: littleEndian)
        }
        return (String(decoding: units, as: UTF16.self), true)
    }

    private static func codeUnit(_ data: Data, at offset: Int, littleEndian: Bool) -> UInt16 {
        let first = UInt16(data[data.startIndex + offset])
        let second = UInt16(data[data.startIndex + offset + 1])
        return littleEndian ? first | second << 8 : first << 8 | second
    }
}
