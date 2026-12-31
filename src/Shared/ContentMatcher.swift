import Foundation

struct ContentMatcher {
    let path: Data
    let phrase: String
    var result: ContentMatch?

    mutating func readText(_ handle: FileHandle, active: (Bool) -> Bool) throws -> Bool {
        let size = 1 << 20
        var bytes = try handle.read(upToCount: size) ?? Data()
        let encoding: String.Encoding
        if bytes.starts(with: [255, 254]) || bytes.starts(with: [254, 255]) {
            encoding = bytes.first == 255 ? .utf16LittleEndian : .utf16BigEndian
            bytes.removeFirst(2)
        } else if bytes.starts(with: [239, 187, 191]) {
            encoding = .utf8
            bytes.removeFirst(3)
        } else {
            if bytes.prefix(8192).contains(0) { return false }
            encoding = .utf8
        }
        let ascii = encoding == .utf8 && phrase.utf8.allSatisfy { $0 < 128 }
        let needle = Array(phrase.lowercased().utf8)
        let folded = phrase.precomposedStringWithCanonicalMapping.lowercased().unicodeScalars
        let latinNeedle = folded.allSatisfy { $0.value < 128 || (192...255).contains($0.value) && $0.value != 223 }
            ? folded.map { UInt8($0.value) } : []
        let requiresUnicode = !phrase.folding(options: .caseInsensitive, locale: nil).utf8.allSatisfy { $0 < 128 }
        var line = 1
        var pending = ""
        var cut = false
        var remainder = Data()
        var first = true
        while active(first && bytes.count == size) {
            first = false
            let next = try handle.read(upToCount: size) ?? Data()
            bytes = remainder + bytes
            remainder = Data()
            if !next.isEmpty {
                if encoding == .utf8 {
                    var split = bytes.endIndex
                    while split > bytes.startIndex && bytes.endIndex - split < 3 && bytes[split - 1] & 192 == 128 { split -= 1 }
                    if split > bytes.startIndex && bytes[split - 1] >= 192 {
                        remainder = Data(bytes[(split - 1)...])
                    }
                } else if bytes.count >= 2 {
                    let high = bytes[bytes.endIndex - (encoding == .utf16LittleEndian ? 1 : 2)]
                    if (216...219).contains(high) { remainder = Data(bytes.suffix(2)) }
                }
                bytes.removeLast(remainder.count)
            }
            if encoding == .utf8 && pending.isEmpty {
                let end = next.isEmpty ? bytes.endIndex : bytes.lastIndex(of: 10).map { $0 + 1 } ?? bytes.startIndex
                if end > bytes.startIndex {
                    let chunk = bytes[..<end]
                    if ascii {
                        scanBytes(chunk, needle: needle, line: &line)
                    } else if !latinNeedle.isEmpty {
                        scanLatin(chunk, needle: latinNeedle, line: &line)
                    } else {
                        let plain = requiresUnicode && chunk.withUnsafeBytes { (buffer: UnsafeRawBufferPointer) in
                            !buffer.contains { $0 >= 128 }
                        }
                        let decoded = plain ? "" : (String(data: chunk, encoding: .utf8) ?? Self.latin(chunk))
                        if !plain, decoded.range(of: phrase, options: .caseInsensitive) != nil {
                            for part in decoded.replacingOccurrences(of: "\r\n", with: "\n").components(separatedBy: "\n") {
                                scan(part, position: "line \(line)")
                                line += 1
                            }
                            line -= 1
                        } else {
                            line += chunk.withUnsafeBytes { (buffer: UnsafeRawBufferPointer) in
                                buffer.reduce(0) { $0 + ($1 == 10 ? 1 : 0) }
                            }
                        }
                    }
                    remainder = Data(bytes[end...]) + remainder
                    if next.isEmpty { return true }
                    bytes = next
                    continue
                }
            }
            do {
                let decoded = String(data: bytes, encoding: encoding) ?? Self.latin(bytes)
                let lines = decoded.replacingOccurrences(of: "\r\n", with: "\n").components(separatedBy: "\n")
                for (index, part) in lines.enumerated() {
                    let final = index == lines.count - 1
                    pending += part
                    if !final || next.isEmpty {
                        scan(pending, position: "line \(line)", cut: cut)
                        line += 1
                        pending = ""
                        cut = false
                    } else if pending.utf8.count >= size {
                        let overlap = phrase.utf16.count + 30
                        let end = pending.index(pending.endIndex, offsetBy: -overlap, limitedBy: pending.startIndex) ?? pending.startIndex
                        let resume = scan(pending, position: "line \(line)", cut: cut, before: end)
                        pending = String(pending[resume...])
                        cut = true
                    }
                }
            }
            if next.isEmpty { return true }
            bytes = next
        }
        return false
    }

    // A Latin-1 scalar has one comparison byte. Other scripts, combining marks
    // and multi-character folds need Foundation's canonical comparison.
    private mutating func scanLatin(_ bytes: Data, needle: [UInt8], line: inout Int) {
        bytes.withUnsafeBytes { (buffer: UnsafeRawBufferPointer) in
            var start = 0
            var index = 0
            var hits = 0
            var fallback = false
            while index <= buffer.count {
                if index == buffer.count || buffer[index] == 10 {
                    if fallback || (hits > 0 && result == nil) {
                        let part = Data(buffer[start..<index])
                        scan(String(data: part, encoding: .utf8) ?? Self.latin(part), position: "line \(line)")
                    } else if hits > 0 {
                        result?.count += hits
                    }
                    if index == buffer.count { break }
                    line += 1
                    index += 1
                    start = index
                    hits = 0
                    fallback = false
                    continue
                }
                if fallback {
                    index += 1
                    continue
                }
                guard let first = Self.latinByte(buffer, &index) else {
                    fallback = true
                    continue
                }
                if first != needle[0] { continue }
                var cursor = index
                var offset = 1
                while offset < needle.count && cursor < buffer.count,
                      Self.latinByte(buffer, &cursor) == needle[offset] { offset += 1 }
                if offset == needle.count {
                    hits += 1
                    index = cursor
                }
            }
        }
    }

    private static func latinByte(_ bytes: UnsafeRawBufferPointer, _ index: inout Int) -> UInt8? {
        let byte = bytes[index]
        index += 1
        if byte < 128 { return fold(byte) }
        guard byte == 195, index < bytes.count, (128...191).contains(bytes[index]) else { return nil }
        let value = bytes[index] + 64
        index += 1
        if value == 223 { return nil }
        return value < 223 && value != 215 ? value + 32 : value
    }

    private mutating func scanBytes(_ bytes: Data, needle: [UInt8], line: inout Int) {
        bytes.withUnsafeBytes { (buffer: UnsafeRawBufferPointer) in
            var start = 0
            var index = 0
            while index < buffer.count {
                let byte = buffer[index]
                if byte == 10 {
                    line += 1
                    start = index + 1
                } else if Self.fold(byte) == needle[0], index + needle.count <= buffer.count {
                    var offset = 1
                    while offset < needle.count && Self.fold(buffer[index + offset]) == needle[offset] { offset += 1 }
                    if offset == needle.count {
                        if result != nil {
                            result?.count += 1
                        } else {
                            var end = index + offset
                            while end < buffer.count && buffer[end] != 10 { end += 1 }
                            let part = Data(buffer[start..<end])
                            scan(String(data: part, encoding: .utf8) ?? Self.latin(part), position: "line \(line)")
                            index = end
                            continue
                        }
                        index += offset
                        continue
                    }
                }
                index += 1
            }
        }
    }

    private static func fold(_ byte: UInt8) -> UInt8 {
        (65...90).contains(byte) ? byte + 32 : byte
    }

    private static func latin(_ bytes: Data) -> String {
        let cp = Array("€⁇‚ƒ„…†‡ˆ‰Š‹Œ⁇Ž⁇⁇‘’“”•–—˜™š›œ⁇žŸ".unicodeScalars)
        return String(String.UnicodeScalarView(bytes.map { (128...159).contains($0) ? cp[Int($0) - 128] : UnicodeScalar($0) }))
    }

    @discardableResult
    mutating func scan(_ text: String, position: String, cut: Bool = false, before: String.Index? = nil) -> String.Index {
        var cursor = text.startIndex
        let boundary = before ?? text.endIndex
        while cursor < boundary, let range = text.range(of: phrase, options: .caseInsensitive, range: cursor..<text.endIndex),
              range.lowerBound < boundary, range.upperBound > cursor {
            if result != nil {
                result?.count += 1
            } else {
                let prefix = text[..<range.lowerBound].drop(while: { $0.isWhitespace })
                var head = String(prefix.suffix(30))
                if cut || prefix.count > 30 { head = "…" + head }
                let tail = text[range.lowerBound...].prefix(201)
                let room = 200 - head.count
                let body = String(tail.prefix(tail.count > room ? room - 1 : room))
                let snippet = head + body + (tail.count > room ? "…" : "")
                result = .init(path: path, count: 1, position: position, snippet: snippet, start: head.utf16.count,
                               length: min(body.utf16.count, text[range].utf16.count))
            }
            cursor = range.upperBound
        }
        return max(cursor, boundary)
    }
}
