import Foundation
import LoungeCore
import Security

/// Keychain Sharing group. Must match the entitlement on the app and the Messages extension.
public enum LoungeKeychain {
    public static let accessGroup = "9XST5WS2DV.com.dannymchugh.Lounge"
    public static let service = "com.dannymchugh.Lounge"
}

/// `playerId` + `playerSecret`, and the latest access token. Shared with the Messages extension.
public enum KeychainIdentity {
    public struct Identity: Equatable, Sendable {
        public var playerId: PlayerID
        public var playerSecret: String

        public init(playerId: PlayerID, playerSecret: String) {
            self.playerId = playerId
            self.playerSecret = playerSecret
        }
    }

    private static let identityAccount = "player"
    private static let tokenAccount = "accessToken"

    private struct Stored: Codable {
        var playerId: String
        var playerSecret: String
    }

    public static func loadOrCreate() throws -> Identity {
        if let existing = try load() {
            return existing
        }
        let created = Identity(playerId: PlayerID(), playerSecret: PlayerSecret.generate())
        guard PlayerSecret.meetsMinimumLength(created.playerSecret) else {
            throw KeychainIdentityError.unreadable
        }
        try save(created)
        return created
    }

    public static func load() throws -> Identity? {
        guard let data = try read(account: identityAccount) else { return nil }
        let stored = try JSONDecoder().decode(Stored.self, from: data)
        guard PlayerSecret.meetsMinimumLength(stored.playerSecret) else {
            throw KeychainIdentityError.unreadable
        }
        return Identity(playerId: PlayerID(rawValue: stored.playerId), playerSecret: stored.playerSecret)
    }

    public static func loadAccessToken() throws -> String? {
        guard let data = try read(account: tokenAccount) else { return nil }
        return String(data: data, encoding: .utf8)
    }

    public static func saveAccessToken(_ token: String) throws {
        try write(Data(token.utf8), account: tokenAccount)
    }

    public static func clearAccessToken() throws {
        try delete(account: tokenAccount)
    }

    private static func save(_ identity: Identity) throws {
        let stored = Stored(playerId: identity.playerId.rawValue, playerSecret: identity.playerSecret)
        try write(JSONEncoder().encode(stored), account: identityAccount)
    }

    private static func baseQuery(account: String) -> [String: Any] {
        [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: LoungeKeychain.service,
            kSecAttrAccount as String: account,
            kSecAttrAccessGroup as String: LoungeKeychain.accessGroup,
        ]
    }

    private static func read(account: String) throws -> Data? {
        var query = baseQuery(account: account)
        query[kSecReturnData as String] = true
        query[kSecMatchLimit as String] = kSecMatchLimitOne
        var item: CFTypeRef?
        let status = SecItemCopyMatching(query as CFDictionary, &item)
        if status == errSecItemNotFound { return nil }
        guard status == errSecSuccess else { throw KeychainIdentityError.status(status) }
        return item as? Data
    }

    private static func write(_ data: Data, account: String) throws {
        try delete(account: account)
        var query = baseQuery(account: account)
        query[kSecValueData as String] = data
        query[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
        let status = SecItemAdd(query as CFDictionary, nil)
        guard status == errSecSuccess else { throw KeychainIdentityError.status(status) }
    }

    private static func delete(account: String) throws {
        let status = SecItemDelete(baseQuery(account: account) as CFDictionary)
        if status == errSecSuccess || status == errSecItemNotFound { return }
        throw KeychainIdentityError.status(status)
    }
}

public enum KeychainIdentityError: Error, Equatable {
    case status(OSStatus)
    case unreadable
}
