import Foundation
import LoungeCore

/// Creates an invite from the Messages extension. The token is returned to the caller to put in the bubble;
/// this type does not write it to the App Group.
public enum LiveInvite {
    public static func create(serverBaseURL: URL, displayName: String) async throws -> CreateSessionResponse {
        let http = LoungeHTTPClient(baseURL: serverBaseURL)
        let identity = try KeychainIdentity.loadOrCreate()
        let name = try DisplayName.validatedOrThrow(displayName)
        do {
            let token = try await accessToken(http: http, identity: identity, force: false)
            return try await http.createSession(accessToken: token, displayName: name)
        } catch let error as LoungeHTTPError where error.status == 401 {
            try? KeychainIdentity.clearAccessToken()
            let token = try await accessToken(http: http, identity: identity, force: true)
            return try await http.createSession(accessToken: token, displayName: name)
        }
    }

    private static func accessToken(
        http: LoungeHTTPClient,
        identity: KeychainIdentity.Identity,
        force: Bool
    ) async throws -> String {
        if !force, let existing = try KeychainIdentity.loadAccessToken() {
            return existing
        }
        let response = try await http.register(
            RegisterRequest(playerId: identity.playerId, playerSecret: identity.playerSecret)
        )
        try KeychainIdentity.saveAccessToken(response.accessToken)
        return response.accessToken
    }
}
