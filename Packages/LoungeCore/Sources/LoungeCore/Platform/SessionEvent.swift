import Foundation

/// Session-level events. M1 models them; M3a wires fan-out over WebSockets.
public enum SessionEvent: Codable, Sendable, Equatable {
    /// Display name is a label only; seats/wins stay on playerId.
    case displayNameChanged(playerId: PlayerID, displayName: String)
    case memberJoined(playerId: PlayerID, displayName: String, seatIndex: Int, marker: SeatMarker)
    case memberLeft(playerId: PlayerID)
    case hostTransferred(newHostId: PlayerID)
    /// Host ended the match early via `SessionAction.endGame`.
    case gameEnded(byHostId: PlayerID)
    case phaseChanged(SessionPhase)
    case voteUpdated(VoteState)
    case chat(ChatMessage)

    private enum CodingKeys: String, CodingKey {
        case type, playerId, displayName, seatIndex, marker, newHostId, byHostId, phase, vote, chat
    }

    private enum Kind: String, Codable {
        case displayNameChanged
        case memberJoined
        case memberLeft
        case hostTransferred
        case gameEnded
        case phaseChanged
        case voteUpdated
        case chat
    }

    public func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        switch self {
        case .displayNameChanged(let playerId, let displayName):
            try c.encode(Kind.displayNameChanged, forKey: .type)
            try c.encode(playerId, forKey: .playerId)
            try c.encode(displayName, forKey: .displayName)
        case .memberJoined(let playerId, let displayName, let seatIndex, let marker):
            try c.encode(Kind.memberJoined, forKey: .type)
            try c.encode(playerId, forKey: .playerId)
            try c.encode(displayName, forKey: .displayName)
            try c.encode(seatIndex, forKey: .seatIndex)
            try c.encode(marker, forKey: .marker)
        case .memberLeft(let playerId):
            try c.encode(Kind.memberLeft, forKey: .type)
            try c.encode(playerId, forKey: .playerId)
        case .hostTransferred(let newHostId):
            try c.encode(Kind.hostTransferred, forKey: .type)
            try c.encode(newHostId, forKey: .newHostId)
        case .gameEnded(let byHostId):
            try c.encode(Kind.gameEnded, forKey: .type)
            try c.encode(byHostId, forKey: .byHostId)
        case .phaseChanged(let phase):
            try c.encode(Kind.phaseChanged, forKey: .type)
            try c.encode(phase, forKey: .phase)
        case .voteUpdated(let vote):
            try c.encode(Kind.voteUpdated, forKey: .type)
            try c.encode(vote, forKey: .vote)
        case .chat(let message):
            try c.encode(Kind.chat, forKey: .type)
            try c.encode(message, forKey: .chat)
        }
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        let type = try c.decode(Kind.self, forKey: .type)
        switch type {
        case .displayNameChanged:
            self = .displayNameChanged(
                playerId: try c.decode(PlayerID.self, forKey: .playerId),
                displayName: try c.decode(String.self, forKey: .displayName)
            )
        case .memberJoined:
            self = .memberJoined(
                playerId: try c.decode(PlayerID.self, forKey: .playerId),
                displayName: try c.decode(String.self, forKey: .displayName),
                seatIndex: try c.decode(Int.self, forKey: .seatIndex),
                marker: try c.decode(SeatMarker.self, forKey: .marker)
            )
        case .memberLeft:
            self = .memberLeft(playerId: try c.decode(PlayerID.self, forKey: .playerId))
        case .hostTransferred:
            self = .hostTransferred(newHostId: try c.decode(PlayerID.self, forKey: .newHostId))
        case .gameEnded:
            self = .gameEnded(byHostId: try c.decode(PlayerID.self, forKey: .byHostId))
        case .phaseChanged:
            self = .phaseChanged(try c.decode(SessionPhase.self, forKey: .phase))
        case .voteUpdated:
            self = .voteUpdated(try c.decode(VoteState.self, forKey: .vote))
        case .chat:
            self = .chat(try c.decode(ChatMessage.self, forKey: .chat))
        }
    }
}

/// Applies a validated name change and returns the event to broadcast (M3a).
public enum DisplayNameChange {
    public static func apply(
        to session: inout Session,
        playerId: PlayerID,
        rawName: String
    ) throws -> SessionEvent {
        try session.applyDisplayNameChange(playerId: playerId, newName: rawName)
        let name = session.members.first { $0.playerId == playerId }!.displayName
        return .displayNameChanged(playerId: playerId, displayName: name)
    }
}
