import SwiftUI

/// The one window for connecting to a network share. Its size stays the same in every step.
struct ShareConnectionView: View {
    enum Field: Hashable { case address, username, password, shareName, shares }

    static let size = CGSize(width: 440, height: 380)

    @Bindable var model: ShareConnectionModel
    var onCancel: () -> Void
    @FocusState private var focus: Field?
    @State private var passwordMessage = ""

    private var theme: Theme { ThemeManager.shared.currentTheme }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            header
            Divider()
            if let message = model.message { problem(message) }
            content
            Spacer(minLength: 0)
            buttons
        }
        .padding(20)
        .frame(width: Self.size.width, height: Self.size.height)
        .onAppear { focus = field(for: model.step) }
        .onChange(of: model.step) { _, step in focus = field(for: step) }
    }

    // MARK: - Parts

    private var header: some View {
        HStack(spacing: 12) {
            Image(systemName: model.step == .address ? "network" : "server.rack")
                .font(.system(size: 32))
                .foregroundStyle(Color(theme.textSecondary))
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.headline).accessibilityIdentifier("shareConnectionTitle")
                Text(subtitle).font(.subheadline).foregroundStyle(Color(theme.textSecondary))
            }
        }
    }

    private var title: String {
        model.step == .address ? "Connect to Network Share" : "Connect to “\(model.serverName)”"
    }

    private var subtitle: String {
        switch model.step {
        case .address: "Enter a server name or an address such as smb://Office/Docs."
        case .connecting: "Waiting for the server"
        case .login: "Enter your username and password for this server."
        case .shares: "Choose the share to open."
        case .shareName: "Enter the name of the share to open."
        case .failed: "The connection didn’t work."
        }
    }

    @ViewBuilder
    private var content: some View {
        switch model.step {
        case .address: addressFields
        case .connecting:
            ProgressView().controlSize(.regular).frame(maxWidth: .infinity, maxHeight: .infinity)
        case .login: loginFields
        case .shares: shareList
        case .shareName:
            labelled("Name of the share") {
                TextField("Docs", text: $model.shareName)
                    .focused($focus, equals: .shareName)
                    .accessibilityIdentifier("shareNameField")
            }
        case .failed: EmptyView()
        }
    }

    private var addressFields: some View {
        VStack(alignment: .leading, spacing: 16) {
            labelled("Server address") {
                TextField("server/share or nfs://server/export", text: $model.address)
                    .focused($focus, equals: .address)
                    .accessibilityIdentifier("shareAddressField")
            }
            if model.showsAddressProblem {
                Text("Check the server name or address and try again.")
                    .font(.caption).foregroundStyle(Color(theme.errorText))
            }
            if !model.recentShares.isEmpty { recentShares }
        }
    }

    private var recentShares: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Recent Shares").font(.subheadline).foregroundStyle(Color(theme.textSecondary))
            ScrollView {
                VStack(spacing: 4) {
                    ForEach(model.recentShares, id: \.self) { share in
                        Button { model.address = share } label: { row(share, icon: "clock") }
                            .buttonStyle(.plain)
                            .background(RoundedRectangle(cornerRadius: 6).fill(Color(theme.sidebar)))
                            .contextMenu { Button("Forget Password") { forgetPassword(for: share) } }
                    }
                }
            }
            if !passwordMessage.isEmpty { Text(passwordMessage).font(.caption) }
        }
    }

    private var loginFields: some View {
        VStack(alignment: .leading, spacing: 12) {
            labelled("Username") {
                TextField("Username", text: $model.username)
                    .textContentType(.username)
                    .focused($focus, equals: .username)
                    .accessibilityIdentifier("shareUsernameField")
            }
            labelled("Password") {
                SecureField("Password", text: $model.password)
                    .textContentType(.password)
                    .focused($focus, equals: .password)
                    .accessibilityIdentifier("sharePasswordField")
            }
            Toggle("Remember in Keychain", isOn: $model.remembersPassword).toggleStyle(.checkbox)
        }
    }

    private var shareList: some View {
        ScrollViewReader { proxy in
            ScrollView {
                VStack(spacing: 2) {
                    ForEach(model.shares, id: \.self) { share in shareRow(share).id(share) }
                }
            }
            .focusable()
            .focused($focus, equals: .shares)
            .focusEffectDisabled()
            .onMoveCommand { direction in
                if direction == .up { model.moveSelection(by: -1) }
                if direction == .down { model.moveSelection(by: 1) }
            }
            .onChange(of: model.selectedShare) { _, share in proxy.scrollTo(share) }
            .accessibilityIdentifier("shareList")
        }
    }

    private func shareRow(_ share: String) -> some View {
        let isSelected = share == model.selectedShare
        return row(share, icon: "externaldrive.connected.to.line.below", tint: isSelected ? theme.selectionText : nil)
            .background(RoundedRectangle(cornerRadius: 6).fill(isSelected ? Color(theme.selectionFill) : .clear))
            .onTapGesture(count: 2) {
                model.selectedShare = share
                model.proceed()
            }
            .simultaneousGesture(TapGesture().onEnded { model.selectedShare = share })
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(share)
            .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
    }

    private var buttons: some View {
        HStack {
            Spacer()
            Button("Cancel") { if !model.goBack() { onCancel() } }
                .keyboardShortcut(.cancelAction)
                .accessibilityIdentifier("shareCancelButton")
            if model.step != .connecting {
                Button(buttonTitle) { model.proceed() }
                    .keyboardShortcut(.defaultAction)
                    .disabled(!model.canContinue)
                    .accessibilityIdentifier("shareContinueButton")
            }
        }
    }

    private var buttonTitle: String {
        switch model.step {
        case .shares, .shareName: "Open"
        case .failed: "Try Again"
        default: "Connect"
        }
    }

    // MARK: - Helpers

    private func problem(_ text: String) -> some View {
        Text(text)
            .foregroundStyle(Color(theme.errorText))
            .fixedSize(horizontal: false, vertical: true)
            .accessibilityIdentifier("shareProblem")
    }

    private func labelled(_ label: String, @ViewBuilder field: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(label).font(.subheadline).foregroundStyle(Color(theme.textSecondary))
            field().textFieldStyle(.roundedBorder)
        }
    }

    private func row(_ text: String, icon: String, tint: NSColor? = nil) -> some View {
        HStack(spacing: 8) {
            Image(systemName: icon).foregroundStyle(Color(tint ?? theme.textSecondary))
            Text(text).foregroundStyle(Color(tint ?? theme.textPrimary)).lineLimit(1).truncationMode(.middle)
            Spacer()
        }
        .padding(.vertical, 6)
        .padding(.horizontal, 8)
        .contentShape(Rectangle())
    }

    private func field(for step: ShareConnectionModel.Step) -> Field? {
        switch step {
        case .address: .address
        case .login: model.username.isEmpty ? .username : .password
        case .shares: .shares
        case .shareName: .shareName
        case .connecting, .failed: nil
        }
    }

    private func forgetPassword(for share: String) {
        guard let url = URL(string: share), let account = KeychainCredentialStore.account(for: url) else { return }
        do {
            try KeychainCredentialStore.shared.delete(server: account)
            passwordMessage = "No password saved for \(account)."
        } catch {
            FileProblem.log(String(reflecting: error))
            passwordMessage = "Couldn’t remove the password for “\(account)”. Check it in Keychain Access."
        }
    }
}
