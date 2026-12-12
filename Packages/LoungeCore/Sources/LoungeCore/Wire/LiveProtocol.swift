import Foundation

/// JSON settings shared by the app and the server for socket frames.
public enum LiveCoding {
    public static func encoder() -> JSONEncoder {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        return encoder
    }

    public static func decoder() -> JSONDecoder {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return decoder
    }
}

// MARK: - HTTP

/// First launch (and any later sign-in): the device's own id and secret, kept in the Keychain.
public struct RegisterRequest: Codable, Sendable, Equatable {
    public var playerId: PlayerID
    public var playerSecret: String

    public init(playerId: PlayerID, playerSecret: String) {
        self.playerId = playerId
        self.playerSecret = playerSecret
    }
}

public struct RegisterResponse: Codable, Sendable, Equatable {
    public var accessToken: String

    public init(accessToken: String) {
        self.accessToken = accessToken
    }
}

/// `POST /v1/devices`. The APNs token only — never cards, seeds, or hands.
public struct RegisterDeviceRequest: Codable, Sendable, Equatable {
    public var token: String

    public init(token: String) {
        self.token = token
    }
}

public struct CreateSessionRequest: Codable, Sendable, Equatable {
    public var displayName: String

    public init(displayName: String) {
        self.displayName = displayName
    }
}

/// What the invite bubble carries (see `InvitePayload`): nothing about cards or players.
public struct CreateSessionResponse: Codable, Sendable, Equatable {
    public var sessionId: SessionID
    public var inviteToken: String

    public init(sessionId: SessionID, inviteToken: String) {
        self.sessionId = sessionId
        self.inviteToken = inviteToken
    }
}

// MARK: - WebSocket

/// Client → server over the session socket. `actionId` lets the client match the server's ack or error.
public enum ClientMessage: Codable, Sendable, Equatable {
    case uno(actionId: String, action: UnoAction)
    case session(actionId: String, action: SessionAction)

    private enum CodingKeys: String, CodingKey {
        case type, actionId, action
    }

    private enum Kind: String, Codable {
        case uno, session
    }

    public var actionId: String {
        switch self {
        case .uno(let actionId, _), .session(let actionId, _): return actionId
        }
    }

    public func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        switch self {
        case .uno(let actionId, let action):
            try c.encode(Kind.uno, forKey: .type)
            try c.encode(actionId, forKey: .actionId)
            try c.encode(action, forKey: .action)
        case .session(let actionId, let action):
            try c.encode(Kind.session, forKey: .type)
            try c.encode(actionId, forKey: .actionId)
            try c.encode(action, forKey: .action)
        }
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        let actionId = try c.decode(String.self, forKey: .actionId)
        switch try c.decode(Kind.self, forKey: .type) {
        case .uno:
            self = .uno(actionId: actionId, action: try c.decode(UnoAction.self, forKey: .action))
        case .session:
            self = .session(actionId: actionId, action: try c.decode(SessionAction.self, forKey: .action))
        }
    }
}

/// One player's view of a live Uno match. Built per recipient; never the full state or seed.
public struct UnoClientView: Codable, Sendable, Equatable {
    public var publicView: UnoPublicView
    public var privateView: UnoPrivateView
    public var legalActions: [UnoAction]

    public init(publicView: UnoPublicView, privateView: UnoPrivateView, legalActions: [UnoAction]) {
        self.publicView = publicView
        self.privateView = privateView
        self.legalActions = legalActions
    }
}

public struct ServerError: Codable, Sendable, Equatable {
    public var actionId: String?
    public var message: String

    public init(actionId: String?, message: String) {
        self.actionId = actionId
        self.message = message
    }
}

/// Server → one client. Every frame is a full snapshot at `seq`, so a client that missed frames
/// just takes the newest one.
public struct ServerFrame: Codable, Sendable, Equatable {
    public var seq: UInt64
    public var session: Session
    public var game: UnoClientView?
    public var events: [SessionEvent]
    /// The sender's action that produced this frame.
    public var ack: String?
    /// Sent only to the player whose action was rejected; state is unchanged.
    public var error: ServerError?

    public init(
        seq: UInt64,
        session: Session,
        game: UnoClientView?,
        events: [SessionEvent] = [],
        ack: String? = nil,
        error: ServerError? = nil
    ) {
        self.seq = seq
        self.session = session
        self.game = game
        self.events = events
        self.ack = ack
        self.error = error
    }
}
