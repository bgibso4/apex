/// Where WHOOP's sign-in is kept on the phone: the Keychain (`KeychainTokenVault`, the only file importing
/// Security). Tests keep it in memory.
protocol TokenVault: Sendable {
    func read() throws -> WhoopTokens?
    func write(_ tokens: WhoopTokens) throws
    func delete() throws
}
