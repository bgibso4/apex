import Foundation
import Security

/// WHOOP's sign-in in the Keychain: one generic password, the tokens as JSON, readable only on this phone after its
/// first unlock (so an update in the background could read it), never in a backup or on another device. The only
/// file importing Security (`scripts/gateways.txt`).
struct KeychainTokenVault: TokenVault {
    private static let service = "com.cadre.apex.whoop"
    private static let account = "tokens"

    /// The Keychain's refusal, by its status, as the log says it.
    struct Failure: Error, Equatable, CustomStringConvertible {
        let status: OSStatus
        var description: String { "Keychain status \(status)" }
    }

    private var query: [String: Any] {
        [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: Self.service,
            kSecAttrAccount as String: Self.account,
        ]
    }

    func read() throws -> WhoopTokens? {
        var match = query
        match[kSecReturnData as String] = true
        match[kSecMatchLimit as String] = kSecMatchLimitOne
        var item: CFTypeRef?
        let status = SecItemCopyMatching(match as CFDictionary, &item)
        if status == errSecItemNotFound { return nil }
        guard status == errSecSuccess, let data = item as? Data else { throw Failure(status: status) }
        return try JSONDecoder().decode(WhoopTokens.self, from: data)
    }

    func write(_ tokens: WhoopTokens) throws {
        let data = try JSONEncoder().encode(tokens)
        let update = [kSecValueData as String: data]
        let status = SecItemUpdate(query as CFDictionary, update as CFDictionary)
        if status == errSecSuccess { return }
        guard status == errSecItemNotFound else { throw Failure(status: status) }
        var add = query
        add[kSecValueData as String] = data
        add[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
        let added = SecItemAdd(add as CFDictionary, nil)
        guard added == errSecSuccess else { throw Failure(status: added) }
    }

    func delete() throws {
        let status = SecItemDelete(query as CFDictionary)
        guard status == errSecSuccess || status == errSecItemNotFound else { throw Failure(status: status) }
    }
}
