import Foundation
import LoungeCore

/// Decides whether a turn change should wake a player who has no open socket.
enum TurnPushPolicy {
    static func recipient(
        phase: SessionPhase,
        previousTurn: PlayerID?,
        currentTurn: PlayerID?,
        connected: Set<PlayerID>
    ) -> PlayerID? {
        guard phase == .playing, let currentTurn, currentTurn != previousTurn else { return nil }
        guard !connected.contains(currentTurn) else { return nil }
        return currentTurn
    }
}

protocol TurnPushing: Sendable {
    func yourTurn(playerId: PlayerID, sessionId: SessionID) async
}

struct SkippingTurnPush: TurnPushing {
    func yourTurn(playerId: PlayerID, sessionId: SessionID) async {}
}

/// Alert body for a your-turn push. Session id is optional context for the app; cards, seeds, and hands are not included.
struct YourTurnPayload: Encodable, Equatable {
    struct Alert: Encodable, Equatable {
        var alert: String
        var sound: String
    }

    var aps: Alert
    var sessionId: String

    static func make(sessionId: SessionID) -> YourTurnPayload {
        YourTurnPayload(
            aps: Alert(alert: "Your turn", sound: "default"),
            sessionId: sessionId.rawValue
        )
    }

    static func data(sessionId: SessionID) throws -> Data {
        try JSONEncoder().encode(make(sessionId: sessionId))
    }
}
