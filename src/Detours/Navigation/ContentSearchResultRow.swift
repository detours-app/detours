import SwiftUI

struct ContentSearchResultRow: View {
    let row: ContentSearchSession.Row
    let root: Location
    let selected: Bool
    let active: Bool

    private var folder: String {
        let parent = row.id.parent.path
        let prefix = root.path.hasSuffix("/") ? root.path : root.path + "/"
        return parent.hasPrefix(prefix) ? String(parent.dropFirst(prefix.count)) : root.lastPathComponent
    }
    private var theme: Theme { ThemeManager.shared.currentTheme }

    private var snippet: AttributedString {
        let match = row.match
        var text = AttributedString(match.snippet)
        let span = NSRange(location: match.start, length: match.length)
        if let range = Range(span, in: text) {
            text[range].underlineStyle = Text.LineStyle(pattern: .solid, color: Color(selected && active ? theme.selectionText : theme.accent))
        }
        return text
    }

    var body: some View {
        let secondary = Color(selected && active ? theme.selectionText : theme.textSecondary)
        HStack(spacing: 12) {
            Image(systemName: "doc.text")
                .font(.system(size: 21))
                .foregroundStyle(Color(selected && active ? theme.selectionText : theme.accent))
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 8) {
                    Text(row.id.lastPathComponent).font(Font(theme.uiFont(size: 15, weight: .medium)))
                        .truncationMode(.middle).layoutPriority(1)
                    Text(folder).font(Font(theme.uiFont(size: 12)))
                        .foregroundStyle(secondary).truncationMode(.middle)
                }
                Text(snippet).font(Font(theme.uiFont(size: 13))).frame(height: 20)
                Text(row.position).font(Font(theme.uiFont(size: 12))).foregroundStyle(secondary)
            }
            .foregroundStyle(Color(selected && active ? theme.selectionText : theme.textPrimary))
            .lineLimit(1)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.horizontal, 12)
        .frame(height: 74)
        .background(selected ? Color(active ? theme.selectionFill : theme.inactiveSelection) : .clear, in: RoundedRectangle(cornerRadius: 7))
        .contentShape(Rectangle())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(row.label)
        .accessibilityAddTraits(selected ? [.isSelected, .isButton] : .isButton)
        .accessibilityIdentifier("contentSearchResult")
    }
}
