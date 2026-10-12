import Foundation

enum QuickNavPathHighlight {
    static func folded(_ text: String) -> String {
        text.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: Locale(identifier: "en_US_POSIX"))
            .lowercased()
    }

    static func tokens(in query: String) -> [String] {
        query.split(whereSeparator: \.isWhitespace).map { folded(String($0)) }
    }

    static func ranges(query: String, filename: String, path: String) -> [NSRange] {
        let tokens = tokens(in: query)
        guard !tokens.isEmpty else { return [] }
        let name = FoldedText(filename)
        let fullPath = FoldedText(path)
        let filenameOffset = path.utf16.count - filename.utf16.count
        let ranges = tokens.flatMap { token -> [NSRange] in
            let literal = fullPath.literalRanges(for: token)
            if !literal.isEmpty { return literal }
            guard filenameOffset >= 0, path.hasSuffix(filename),
                  let indices = name.orderedIndices(for: token) else { return [] }
            return indices.map { index in
                let range = name.originalRanges[index]
                return NSRange(location: filenameOffset + range.location, length: range.length)
            }
        }
        return merged(ranges)
    }

    private static func merged(_ ranges: [NSRange]) -> [NSRange] {
        var result: [NSRange] = []
        for range in ranges.sorted(by: { $0.location < $1.location }) {
            if let last = result.last, range.location <= NSMaxRange(last) {
                result[result.count - 1] = NSUnionRange(last, range)
            } else {
                result.append(range)
            }
        }
        return result
    }

    private struct FoldedText {
        let characters: [Character]
        let originalRanges: [NSRange]
        var string: String { String(characters) }

        init(_ original: String) {
            var characters: [Character] = []
            var ranges: [NSRange] = []
            var offset = 0
            for character in original {
                let source = String(character)
                let folded = Array(QuickNavPathHighlight.folded(source))
                characters.append(contentsOf: folded)
                ranges.append(contentsOf: Array(repeating: NSRange(location: offset, length: source.utf16.count), count: folded.count))
                offset += source.utf16.count
            }
            self.characters = characters
            originalRanges = ranges
        }

        func orderedIndices(for token: String) -> [Int]? {
            var indices: [Int] = []
            var start = 0
            for character in token {
                guard start < characters.count,
                      let index = characters[start...].firstIndex(of: character) else { return nil }
                indices.append(index)
                start = index + 1
            }
            return indices
        }

        func literalRanges(for token: String) -> [NSRange] {
            let needle = Array(token)
            guard !needle.isEmpty, needle.count <= characters.count else { return [] }
            return (0...(characters.count - needle.count)).compactMap { start in
                guard characters[start..<(start + needle.count)].elementsEqual(needle) else { return nil }
                return NSUnionRange(originalRanges[start], originalRanges[start + needle.count - 1])
            }
        }
    }
}
