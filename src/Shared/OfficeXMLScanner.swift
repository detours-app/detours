import Foundation

struct OfficeXMLScanner {
    enum Token {
        case start(String, [String: String])
        case text(String)
        case end(String)
    }

    private var input: ArraySlice<UInt8>

    init(_ data: Data) throws {
        let encoding: String.Encoding = data.starts(with: [255, 254]) || data.starts(with: [254, 255]) ? .utf16 : .utf8
        guard let text = String(data: data, encoding: encoding) else { throw ContentSkip.unreadable }
        input = Array(text.utf8)[...]
    }

    mutating func scan(_ visit: (Token) throws -> Void) throws {
        var stack = [String]()
        var fallback = 0
        var root = false
        var prefixes = [String]()
        while !input.isEmpty {
            if consume("<!--") {
                _ = try through("-->")
            } else if consume("<?") {
                _ = try through("?>")
            } else if consume("<![CDATA[") {
                let value = try through("]]>")
                if fallback == 0 { try visit(.text(value)) }
            } else if consume("</") {
                let tag = try name()
                spaces()
                guard consume(">"), stack.popLast() == tag else { throw ContentSkip.unreadable }
                prefixes.removeLast()
                if fallback == 0 { try visit(.end(local(tag))) }
                if tag == "mc:Fallback" { fallback -= 1 }
            } else if consume("<") {
                guard input.first != 33, stack.count < 512, !stack.isEmpty || !root else { throw ContentSkip.unreadable }
                root = true
                let tag = try name()
                var attributes = [String: String]()
                spaces()
                while input.first != 47 && input.first != 62 {
                    let key = try name()
                    spaces()
                    guard consume("=") else { throw ContentSkip.unreadable }
                    spaces()
                    guard let quote = input.first, quote == 39 || quote == 34 else { throw ContentSkip.unreadable }
                    input.removeFirst()
                    let value = try through(String(UnicodeScalar(quote)))
                    attributes[key] = try unescape(value)
                    spaces()
                }
                var prefix = prefixes.last ?? "r"
                for (key, value) in attributes where key.hasPrefix("xmlns:") && value.hasSuffix("/relationships") {
                    prefix = String(key.dropFirst(6))
                }
                if prefix != "r", let id = attributes[prefix + ":id"] { attributes["r:id"] = id }
                let empty = consume("/")
                guard consume(">") else { throw ContentSkip.unreadable }
                if tag == "mc:Fallback" { fallback += 1 }
                if fallback == 0 { try visit(.start(local(tag), attributes)) }
                if empty {
                    if fallback == 0 { try visit(.end(local(tag))) }
                    if tag == "mc:Fallback" { fallback -= 1 }
                } else {
                    stack.append(tag)
                    prefixes.append(prefix)
                }
            } else {
                let value = input.prefix { $0 != 60 }
                input = input[value.endIndex...]
                if fallback == 0 { try visit(.text(unescape(String(bytes: value, encoding: .utf8) ?? ""))) }
            }
        }
        guard root, stack.isEmpty else { throw ContentSkip.unreadable }
    }

    private func local(_ name: String) -> String {
        String(name.split(separator: ":").last ?? "")
    }

    private mutating func name() throws -> String {
        let value = input.prefix { $0 > 32 && $0 != 47 && $0 != 62 && $0 != 61 && $0 != 60 }
        guard !value.isEmpty else { throw ContentSkip.unreadable }
        input = input[value.endIndex...]
        return String(bytes: value, encoding: .utf8) ?? ""
    }

    private mutating func spaces() {
        input = input.drop(while: { $0 <= 32 })
    }

    private mutating func consume(_ marker: String) -> Bool {
        guard input.starts(with: marker.utf8) else { return false }
        input = input.dropFirst(marker.utf8.count)
        return true
    }

    private mutating func through(_ marker: String) throws -> String {
        let original = input
        guard let first = marker.utf8.first else { throw ContentSkip.unreadable }
        while let index = input.firstIndex(of: first) {
            if input[index...].starts(with: marker.utf8) {
                let value = String(bytes: original[..<index], encoding: .utf8) ?? ""
                input = input[(index + marker.utf8.count)...]
                return value
            }
            input = input[(index + 1)...]
        }
        throw ContentSkip.unreadable
    }

    private func unescape(_ text: String) throws -> String {
        guard text.contains("&") else { return text }
        let entities = ["amp": "&", "lt": "<", "gt": ">", "quot": "\"", "apos": "'"]
        var rest = text[...]
        var result = ""
        while let start = rest.firstIndex(of: "&") {
            result += rest[..<start]
            rest = rest[rest.index(after: start)...]
            guard let end = rest.firstIndex(of: ";") else { throw ContentSkip.unreadable }
            let key = String(rest[..<end])
            if let value = entities[key] {
                result += value
            } else {
                let hex = key.hasPrefix("#x")
                guard key.hasPrefix("#"), let number = UInt32(key.dropFirst(hex ? 2 : 1), radix: hex ? 16 : 10),
                      let scalar = UnicodeScalar(number) else { throw ContentSkip.unreadable }
                result.unicodeScalars.append(scalar)
            }
            rest = rest[rest.index(after: end)...]
        }
        return result + rest
    }
}
