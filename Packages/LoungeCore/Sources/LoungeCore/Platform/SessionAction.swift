import Foundation

/// Session-level host / lobby actions, enforced server-side.
public enum SessionAction: Codable, Sendable, Equatable {
    /// Current host passes hosting to another seated member.
    case transferHost(to: PlayerID)
    /// Host ends the active match and returns the session to results / lobby.
    case endGame
    /// Host starts a match from the lobby or results.
    case startMatch(ruleSet: UnoRuleSet)
    /// Host takes everyone from results back to the lobby.
    case backToLobby
    /// Any member renames themselves (label only).
    case changeName(String)

    private enum CodingKeys: String, CodingKey {
        case type, to, ruleSet, name
    }

    private enum Kind: String, Codable {
        case transferHost
        case endGame
        case startMatch
        case backToLobby
        case changeName
    }

    public func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        switch self {
        case .transferHost(let to):
            try c.encode(Kind.transferHost, forKey: .type)
            try c.encode(to, forKey: .to)
        case .endGame:
            try c.encode(Kind.endGame, forKey: .type)
        case .startMatch(let ruleSet):
            try c.encode(Kind.startMatch, forKey: .type)
            try c.encode(ruleSet, forKey: .ruleSet)
        case .backToLobby:
            try c.encode(Kind.backToLobby, forKey: .type)
        case .changeName(let name):
            try c.encode(Kind.changeName, forKey: .type)
            try c.encode(name, forKey: .name)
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
        case .startMatch:
            self = .startMatch(ruleSet: try c.decode(UnoRuleSet.self, forKey: .ruleSet))
        case .backToLobby:
            self = .backToLobby
        case .changeName:
            self = .changeName(try c.decode(String.self, forKey: .name))
        }
    }
}

public enum SessionActionApplier {
    /// Applies a session action that doesn't touch match state. Starting a match needs the
    /// engine and a server seed, so the server handles `.startMatch` itself.
    @discardableResult
    public static func apply(
        _ action: SessionAction,
        from player: PlayerID,
        to session: inout Session
    ) throws -> [SessionEvent] {
        switch action {
        case .transferHost(let newHost):
            return [try session.transferHost(from: player, to: newHost)]
        case .endGame:
            return [try session.endGame(from: player)]
        case .backToLobby:
            guard player == session.hostId, session.phase == .results else { throw GameEngineError.illegalAction }
            session.phase = .lobby
            return [.phaseChanged(.lobby)]
        case .changeName(let name):
            return [try DisplayNameChange.apply(to: &session, playerId: player, rawName: name)]
        case .startMatch:
            throw GameEngineError.illegalAction
        }
    }
}
