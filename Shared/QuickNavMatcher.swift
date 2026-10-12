import Foundation

public enum QuickNavMatcher {
    public enum Tier: Int, Comparable, Sendable {
        case exactName, namePrefix, nameTokens, pathTokens, shortenedName

        public static func < (lhs: Tier, rhs: Tier) -> Bool { lhs.rawValue < rhs.rawValue }
    }

    public struct Match: Equatable, Sendable {
        public let tier: Tier
        public let pathRanges: [NSRange]
    }

    public static func folded(_ text: String) -> String {
        text.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: Locale(identifier: "en_US_POSIX"))
            .lowercased()
    }

    public static func tokens(in query: String) -> [String] {
        query.split(whereSeparator: \.isWhitespace).map { folded(String($0)) }
    }

    public static func match(query: String, filename: String, path: String) -> Match? {
        let query = folded(query.trimmingCharacters(in: .whitespacesAndNewlines))
        let tokens = tokens(in: query)
        guard !tokens.isEmpty else { return nil }
        let name = FoldedText(filename)
        let fullPath = FoldedText(path)
        let tier: Tier
        if name.string == query {
            tier = .exactName
        } else if name.string.hasPrefix(query) {
            tier = .namePrefix
        } else if tokens.allSatisfy({ name.string.contains($0) }) {
            tier = .nameTokens
        } else if tokens.allSatisfy({ fullPath.string.contains($0) }) {
            tier = .pathTokens
        } else if tokens.allSatisfy({ name.orderedIndices(for: $0) != nil }) {
            tier = .shortenedName
        } else {
            return nil
        }

        let ranges: [NSRange]
        if tier == .shortenedName {
            // Only the final component carries shortened-name underlines.
            let offset = (path as NSString).length - (filename as NSString).length
            guard offset >= 0, path.hasSuffix(filename) else { return Match(tier: tier, pathRanges: []) }
            ranges = tokens.flatMap { token in
                (name.orderedIndices(for: token) ?? []).map {
                    let range = name.originalRanges[$0]
                    return NSRange(location: offset + range.location, length: range.length)
                }
            }
        } else {
            ranges = tokens.flatMap { fullPath.literalRanges(for: $0) }
        }
        return Match(tier: tier, pathRanges: merged(ranges))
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
                let folded = Array(QuickNavMatcher.folded(source))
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
