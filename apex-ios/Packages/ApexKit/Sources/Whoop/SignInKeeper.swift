import Synchronization

/// WHOOP's sign-in in the vault, with a count of sign-ins: Connect and Disconnect each start a new one, and a
/// refresh begun under an older one neither writes nor deletes. Check and write are one step under the lock, so a
/// Disconnect while a refresh waits on the Worker stays disconnected, and an old refresh WHOOP refuses never deletes
/// the sign-in made since.
final class SignInKeeper: Sendable {
    private let vault: any TokenVault
    private let count = Mutex(0)

    init(vault: any TokenVault) {
        self.vault = vault
    }

    /// The sign-in kept and its number.
    func read() throws -> (tokens: WhoopTokens, number: Int)? {
        try count.withLock { number in try vault.read().map { ($0, number) } }
    }

    /// Keeps a new sign-in.
    func start(_ tokens: WhoopTokens) throws {
        try count.withLock { number in
            number += 1
            try vault.write(tokens)
        }
    }

    /// Forgets the sign-in.
    func forget() throws {
        try count.withLock { number in
            number += 1
            try vault.delete()
        }
    }

    /// Keeps `tokens` refreshed from sign-in `number`, if it is still the one kept. False when it is not.
    func replace(with tokens: WhoopTokens, ofSignIn number: Int) throws -> Bool {
        try count.withLock { current in
            guard current == number else { return false }
            try vault.write(tokens)
            return true
        }
    }

    /// Forgets sign-in `number`, which WHOOP refused, if it is still the one kept. False when it is not.
    func forget(signIn number: Int) throws -> Bool {
        try count.withLock { current in
            guard current == number else { return false }
            current += 1
            try vault.delete()
            return true
        }
    }
}
