public enum ZipProtection: String, Sendable, CaseIterable {
    case strong
    case legacy

    public static let strongLimit = "Use up to 99 letters, digits and symbols, without accents or emoji. Choose 7Z for a longer password or one with accents."
    public static let legacyLimit = "This password is too long for ZIP. Try a shorter password or choose 7Z."

    public func validationMessage(for password: String) -> String? {
        switch self {
        case .strong:
            return password.utf8.count <= 99 && password.utf8.allSatisfy { (32...126).contains($0) } ? nil : Self.strongLimit
        case .legacy:
            return password.utf8.count <= 80 ? nil : Self.legacyLimit
        }
    }
}
