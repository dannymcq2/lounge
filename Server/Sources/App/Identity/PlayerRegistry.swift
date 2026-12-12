import Foundation
import LoungeCore

enum RegistryError: Error, Equatable {
    case wrongSecret
    case weakSecret
}

/// Device identities: a hash of each player's secret, and the access tokens issued to them.
/// In memory for now; a restart signs everyone out and the app registers again.
actor PlayerRegistry {
    private var secretHashes: [PlayerID: String] = [:]
    private var tokens: [String: PlayerID] = [:]

    /// First call claims the id; later calls must present the same secret.
    func register(_ request: RegisterRequest) throws -> String {
        guard request.playerSecret.utf8.count >= 32 else { throw RegistryError.weakSecret }
        let hash = Secrets.hash(request.playerSecret)
        if let existing = secretHashes[request.playerId] {
            guard Secrets.constantTimeEqual(existing, hash) else { throw RegistryError.wrongSecret }
        } else {
            secretHashes[request.playerId] = hash
        }
        let token = Secrets.token()
        tokens[token] = request.playerId
        return token
    }

    func player(forToken token: String) -> PlayerID? {
        tokens[token]
    }
}
