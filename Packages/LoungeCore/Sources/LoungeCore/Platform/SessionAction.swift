import Foundation

/// Session-level host / lobby actions. Modeled here so M3a can enforce them server-side.
public enum SessionAction: Codable, Sendable, Equatable {
    /// Current host passes hosting to another seated member.
    case transferHost(to: PlayerID)
    /// Host ends the active match and returns the session to results / lobby.
    case endGame

    private enum CodingKeys: String, CodingKey {
        case type, to
    }

    private enum Kind: String, Codable {
        case transferHost
        case endGame
    }

    public func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        switch self {
        case .transferHost(let to):
            try c.encode(Kind.transferHost, forKey: .type)
            try c.encode(to, forKey: .to)
        case .endGame:
            try c.encode(Kind.endGame, forKey: .type)
        }
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        let type = try c.decode(Kind.self, forKey: .type)
        switch type {
        case .transferHost:
            self = .transferHost(to: try c.decode(PlayerID.self, forKey: .to))
        case .endGame:
            self = .endGame
        }
    }
}

public enum SessionActionApplier {
    /// Applies a host action. Only the current host may act; M3a re-checks this on the server.
    @discardableResult
    public static func apply(
        _ action: SessionAction,
        from player: PlayerID,
        to session: inout Session
    ) throws -> [SessionEvent] {
        switch action {
        case .transferHost(let newHost):
            let event = try session.transferHost(from: player, to: newHost)
            return [event]
        case .endGame:
            let event = try session.endGame(from: player)
            return [event]
        }
    }
}
