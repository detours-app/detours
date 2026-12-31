import DetoursProcess
import Observation
import SwiftUI

@Observable
final class ArchiveModel {
    let sourceURLs: [URL]
    let parentDirectory: URL
    var archiveName: String
    var format: ArchiveFormat
    var includePassword: Bool = false
    var password: String = ""
    private let local: Bool
    private let defaults: UserDefaults
    private static let protectionKey = "Detours.LastZipProtection"
    var protection: ZipProtection

    var showsProtection: Bool { local && includePassword && format == .zip }
    var selectedProtection: ZipProtection { showsProtection ? protection : .strong }

    func saveChoices() {
        defaults.set(format.rawValue, forKey: "Detours.LastArchiveFormat")
        if showsProtection { defaults.set(protection.rawValue, forKey: Self.protectionKey) }
    }

    var isValid: Bool {
        validationError == nil && !(includePassword && password.isEmpty)
    }

    /// A problem with the password, shown below its field. An empty field only keeps Archive disabled.
    var passwordProblem: String? {
        guard includePassword, !password.isEmpty else { return nil }
        return ArchivePasswordValidation.errorMessage(for: password, format: format, protection: selectedProtection)
    }

    var validationError: String? {
        guard format.supportsCreation else { return "RAR archives can only be extracted." }
        let trimmed = archiveName.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty {
            return "Enter an archive name."
        }
        if trimmed.contains("/") || trimmed.contains(":") || trimmed.contains("\0") {
            return "Enter a name without a slash or colon."
        }
        if !CompressionTools.isFormatAvailable(format) {
            if CompressionTools.unavailableToolName(for: format) != nil {
                return "This Mac can’t create \(format.displayName) archives. Choose another format."
            }
        }
        return passwordProblem
    }

    var fullArchiveName: String {
        let trimmed = archiveName.trimmingCharacters(in: .whitespacesAndNewlines)
        return "\(trimmed).\(format.fileExtension)"
    }

    var destinationURL: URL {
        parentDirectory.appendingPathComponent(fullArchiveName)
    }

    init(sourceURLs: [URL], local: Bool = true, defaults: UserDefaults = .standard) {
        self.local = local
        self.defaults = defaults
        self.protection = defaults.string(forKey: Self.protectionKey).flatMap(ZipProtection.init(rawValue:)) ?? .strong
        self.sourceURLs = sourceURLs
        self.parentDirectory = sourceURLs.first?.deletingLastPathComponent() ?? URL(fileURLWithPath: "/")

        // Default archive name
        if sourceURLs.count == 1 {
            let url = sourceURLs[0]
            if url.hasDirectoryPath {
                self.archiveName = url.lastPathComponent
            } else {
                self.archiveName = url.deletingPathExtension().lastPathComponent
            }
        } else {
            let parent = sourceURLs.first?.deletingLastPathComponent().lastPathComponent ?? "Archive"
            self.archiveName = parent
        }

        // Restore last-used format
        if let savedFormat = defaults.string(forKey: "Detours.LastArchiveFormat"),
           let restored = ArchiveFormat(rawValue: savedFormat), restored.supportsCreation {
            self.format = restored
        } else {
            self.format = .zip
        }
    }
}

struct ArchiveDialog: View {
    @FocusState private var fieldFocused: Bool
    @FocusState private var protectionFocused: Bool
    @FocusState private var passwordFocused: Bool
    @Bindable var model: ArchiveModel
    var onConfirm: (ArchiveModel) -> Void
    var onCancel: () -> Void

    private let themeFontSize = ThemeManager.shared.fontSize

    private var titleFont: Font {
        Font(ThemeManager.shared.currentTheme.uiFont(size: themeFontSize + 2, weight: .semibold))
    }

    private var labelFont: Font {
        Font(ThemeManager.shared.currentTheme.uiFont(size: themeFontSize))
    }

    private var monoFont: Font {
        Font(ThemeManager.shared.currentTheme.font(size: themeFontSize))
    }

    private var smallFont: Font {
        Font(ThemeManager.shared.currentTheme.uiFont(size: themeFontSize))
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Create Archive")
                .font(titleFont)

            // Source info
            VStack(alignment: .leading, spacing: 4) {
                Text("Items:")
                    .font(labelFont)
                    .foregroundStyle(Color(ThemeManager.shared.currentTheme.textSecondary))
                if model.sourceURLs.count == 1 {
                    Text(model.sourceURLs[0].lastPathComponent)
                        .font(monoFont)
                        .lineLimit(1)
                        .truncationMode(.middle)
                } else {
                    Text("\(model.sourceURLs.count) items selected")
                        .font(monoFont)
                }
            }

            // Archive name
            VStack(alignment: .leading, spacing: 4) {
                Text("Archive name:")
                    .font(labelFont)
                    .foregroundStyle(Color(ThemeManager.shared.currentTheme.textSecondary))
                HStack(spacing: 4) {
                    TextField("Archive name", text: $model.archiveName)
                        .focused($fieldFocused)
                        .textFieldStyle(.roundedBorder)
                        .font(monoFont)
                    Text(".\(model.format.fileExtension)")
                        .foregroundStyle(Color(ThemeManager.shared.currentTheme.textSecondary))
                        .font(monoFont)
                }

                if model.passwordProblem == nil, let error = model.validationError {
                    Text(error)
                        .font(smallFont)
                        .foregroundStyle(Color(ThemeManager.shared.currentTheme.errorText))
                }
            }

            // Format picker
            VStack(alignment: .leading, spacing: 4) {
                Text("Format:")
                    .font(labelFont)
                    .foregroundStyle(Color(ThemeManager.shared.currentTheme.textSecondary))
                Picker("", selection: $model.format) {
                    ForEach(ArchiveFormat.writableFormats, id: \.self) { format in
                        if CompressionTools.isFormatAvailable(format) {
                            Text(format.displayName)
                                .tag(format)
                                .accessibilityIdentifier("archiveFormat-\(format.rawValue)")
                        } else {
                            Text("\(format.displayName) (unavailable)")
                                .foregroundStyle(Color(ThemeManager.shared.currentTheme.textSecondary))
                                .tag(format)
                                .accessibilityIdentifier("archiveFormat-\(format.rawValue)")
                        }
                    }
                }
                .labelsHidden()
                .pickerStyle(.menu)
                .accessibilityIdentifier("archiveFormatPicker")
                .onChange(of: model.format) { _, newValue in
                    if !newValue.supportsPassword {
                        model.includePassword = false
                        model.password = ""
                    }
                }
            }

            // Format info
            Text(model.format.description)
                .font(smallFont)
                .foregroundStyle(Color(ThemeManager.shared.currentTheme.textSecondary))

            // Password
            VStack(alignment: .leading, spacing: 8) {
                Toggle("Encrypt with password", isOn: $model.includePassword)
                    .toggleStyle(.checkbox)
                    .font(labelFont)
                    .disabled(!model.format.supportsPassword)
                    .accessibilityIdentifier("archivePasswordToggle")
                    .onChange(of: model.includePassword) { _, included in
                        // The field exists only after this update. Without the move, a password
                        // typed right away would land in the archive name.
                        guard included else { return }
                        DispatchQueue.main.async {
                            fieldFocused = false
                            passwordFocused = true
                        }
                    }

                if model.includePassword && model.format.supportsPassword {
                    SecureField("Password", text: $model.password)
                        .focused($passwordFocused)
                        .textFieldStyle(.roundedBorder)
                        .font(monoFont)
                        .accessibilityIdentifier("archivePasswordField")
                    if let problem = model.passwordProblem {
                        Text(problem)
                            .font(smallFont)
                            .foregroundStyle(Color(ThemeManager.shared.currentTheme.errorText))
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    if model.showsProtection {
                        Picker("Protection", selection: $model.protection) {
                            ForEach(ZipProtection.allCases, id: \.self) { choice in
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(choice.title)
                                    Text(choice.explanation)
                                        .foregroundStyle(.secondary)
                                        .fixedSize(horizontal: false, vertical: true)
                                }
                                .accessibilityElement(children: .combine)
                                .accessibilityLabel(choice.title + ". " + choice.explanation)
                                .accessibilityIdentifier("archiveProtection-" + choice.rawValue)
                                .tag(choice)
                            }
                        }
                        .pickerStyle(.radioGroup)
                        .focusable()
                        .focused($protectionFocused)
                        .simultaneousGesture(TapGesture().onEnded { protectionFocused = true })
                        .onKeyPress(.downArrow) { model.protection = .legacy; return .handled }
                        .onKeyPress(.upArrow) { model.protection = .strong; return .handled }
                        .accessibilityIdentifier("archiveProtection")
                    }
                }
            }

            Spacer()
                .frame(height: 8)

            // Buttons
            HStack {
                Spacer()
                Button("Cancel", action: onCancel)
                    .keyboardShortcut(.cancelAction)

                Button("Archive") {
                    model.saveChoices()
                    onConfirm(model)
                }
                .keyboardShortcut(.defaultAction)
                .disabled(!model.isValid)
                .accessibilityIdentifier("archiveConfirmButton")
            }
        }
        .onAppear { fieldFocused = true }
        .padding(20)
        .frame(width: 470)
        .fixedSize(horizontal: false, vertical: true)
    }
}

private extension ZipProtection {
    var title: String {
        self == .strong ? "Strong protection" : "Works on older systems"
    }

    var explanation: String {
        self == .strong
            ? "Opens on a Mac and with apps such as 7-Zip. Windows Explorer cannot open it."
            : "The password is easy to crack. For files that are not confidential."
    }
}
