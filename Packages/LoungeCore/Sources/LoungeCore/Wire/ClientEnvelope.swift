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

/// Client → server join.
public struct JoinSessionRequest: Codable, Sendable, Equatable {
    public var sessionId: SessionID
    public var inviteToken: String?
    public var profile: PlayerProfile

    public init(sessionId: SessionID, inviteToken: String?, profile: PlayerProfile) {
        self.sessionId = sessionId
        self.inviteToken = inviteToken
        self.profile = profile
    }
}

/// What an invite link carries. The token is optional for someone who is already a member.
public struct InviteLink: Equatable, Sendable {
    public var sessionId: SessionID
    public var inviteToken: String?

    public init(sessionId: SessionID, inviteToken: String?) {
        self.inviteToken = inviteToken
        self.sessionId = sessionId
    }
}

/// Invite URL allowlist — session join only, never card data.
public enum InvitePayload {
    public static let allowedQueryKeys: Set<String> = ["sessionId", "inviteToken"]
    public static let scheme = "lounge"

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

    /// Bubble and tap payload: `lounge://join?sessionId&inviteToken` and nothing else.
    public static func joinURL(sessionId: SessionID, inviteToken: String) -> URL {
        url(sessionId: sessionId, inviteToken: inviteToken)
    }

    /// Opens the app onto a session the device already belongs to. No invite token.
    public static func memberURL(sessionId: SessionID) -> URL {
        url(sessionId: sessionId, inviteToken: nil)
    }

    /// Reads a lounge URL. Returns nil when any query key is outside the allowlist, or sessionId is missing.
    public static func parse(_ url: URL) -> InviteLink? {
        guard url.scheme?.lowercased() == scheme else { return nil }
        guard let components = URLComponents(url: url, resolvingAgainstBaseURL: false) else { return nil }
        let items = components.queryItems ?? []
        guard validate(queryKeys: items.map(\.name)) else { return nil }
        guard let sessionId = items.first(where: { $0.name == "sessionId" })?.value, !sessionId.isEmpty else {
            return nil
        }
        let token = items.first(where: { $0.name == "inviteToken" })?.value
        let inviteToken = (token?.isEmpty == false) ? token : nil
        return InviteLink(sessionId: SessionID(rawValue: sessionId), inviteToken: inviteToken)
    }

    private static func url(sessionId: SessionID, inviteToken: String?) -> URL {
        var components = URLComponents()
        components.scheme = scheme
        components.host = "join"
        components.queryItems = makeQueryItems(sessionId: sessionId, inviteToken: inviteToken)
        return components.url!
    }
}
