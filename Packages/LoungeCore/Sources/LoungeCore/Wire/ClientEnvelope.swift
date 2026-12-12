import Foundation

/// What a client may receive. Must never include full engine State or shuffle seed.
public struct ClientEnvelope<Public: Codable & Sendable, Private: Codable & Sendable>: Codable, Sendable
where Public: Equatable, Private: Equatable {
    public var seq: UInt64
    public var publicView: Public
    public var privateView: Private
    public var phase: SessionPhase?
    public var events: [SessionEvent]

    public init(
        seq: UInt64,
        publicView: Public,
        privateView: Private,
        phase: SessionPhase? = nil,
        events: [SessionEvent] = []
    ) {
        self.seq = seq
        self.publicView = publicView
        self.privateView = privateView
        self.phase = phase
        self.events = events
    }
}

/// Client → server join. `claimHost` is only set by testing builds; production servers must ignore it.
public struct JoinSessionRequest: Codable, Sendable, Equatable {
    public var sessionId: SessionID
    public var inviteToken: String?
    public var profile: PlayerProfile
    public var claimHost: Bool

    public init(sessionId: SessionID, inviteToken: String?, profile: PlayerProfile, claimHost: Bool = false) {
        self.sessionId = sessionId
        self.inviteToken = inviteToken
        self.profile = profile
        self.claimHost = claimHost
    }
}

/// Invite URL allowlist — session join only, never card data.
public enum InvitePayload {
    public static let allowedQueryKeys: Set<String> = ["sessionId", "inviteToken"]

    public static func makeQueryItems(sessionId: SessionID, inviteToken: String?) -> [URLQueryItem] {
        var items = [URLQueryItem(name: "sessionId", value: sessionId.rawValue)]
        if let inviteToken, !inviteToken.isEmpty {
            items.append(URLQueryItem(name: "inviteToken", value: inviteToken))
        }
        return items
    }

    public static func validate(queryKeys: [String]) -> Bool {
        Set(queryKeys).isSubset(of: allowedQueryKeys)
    }
}
