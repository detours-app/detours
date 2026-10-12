import SwiftUI

struct QuickNavResultRow: View {
    let result: QuickNavResult
    let query: String
    let isSelected: Bool
    let icon: NSImage
    private var theme: Theme { ThemeManager.shared.currentTheme }

    init(result: QuickNavResult, query: String, isSelected: Bool) {
        self.result = result
        self.query = query
        self.isSelected = isSelected
        let image: NSImage
        if let url = result.localURL {
            let values = try? url.resourceValues(forKeys: [.isDirectoryKey, .isPackageKey])
            let original = NSWorkspace.shared.icon(forFile: url.path)
            image = values?.isDirectory == true && values?.isPackage != true
                ? FileItem.tintedFolderIcon(original, onSelection: isSelected) : original
        } else {
            image = NSImage(systemSymbolName: result.isDirectory ? "folder.fill" : "doc", accessibilityDescription: nil) ?? NSImage()
        }
        image.size = NSSize(width: 21, height: 21)
        icon = image
    }

    var body: some View {
        HStack(spacing: 12) {
            Image(nsImage: icon).frame(width: 21, height: 21)
                .foregroundStyle(Color(isSelected ? theme.selectionText : theme.accent))
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 6) {
                    Text(result.title)
                        .font(Font(theme.uiFont(size: 15, weight: .medium)))
                        .lineLimit(1).truncationMode(.middle)
                    if let host = result.hostLabel {
                        Text(host)
                            .font(Font(theme.uiFont(size: 10)))
                            .padding(.horizontal, 5).padding(.vertical, 2)
                            .overlay(RoundedRectangle(cornerRadius: 4).strokeBorder(lineWidth: 1))
                            .accessibilityIdentifier("quickNavHostBadge")
                    }
                }
                .foregroundStyle(Color(isSelected ? theme.selectionText : theme.textPrimary))
                Text(highlightedPath)
                    .font(Font(theme.uiFont(size: 12)))
                    .foregroundStyle(Color(isSelected ? theme.selectionText : theme.textSecondary))
                    .lineLimit(1).truncationMode(.middle)
                    .frame(height: 18, alignment: .leading)
                    .accessibilityIdentifier("quickNavResultPath")
            }
            Spacer(minLength: 0)
            if isSelected {
                Text("↵").font(Font(theme.uiFont(size: 13)))
                    .foregroundStyle(Color(theme.selectionText))
            }
        }
        .padding(.horizontal, 12)
        .frame(height: 58)
        .background(isSelected ? Color(theme.selectionFill) : Color.clear, in: RoundedRectangle(cornerRadius: 7))
        .padding(.horizontal, 8)
        .contentShape(Rectangle())
        .accessibilityElement(children: .contain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
        .accessibilityIdentifier("quickNavResultRow")
    }

    private var highlightedPath: AttributedString {
        let path = NSMutableAttributedString(string: result.subtitle)
        let color = isSelected ? theme.selectionText : theme.accent
        for range in QuickNavPathHighlight.ranges(query: query, filename: result.title, path: result.subtitle) {
            path.addAttributes([.underlineStyle: NSUnderlineStyle.single.rawValue, .underlineColor: color], range: range)
        }
        return AttributedString(path)
    }
}
