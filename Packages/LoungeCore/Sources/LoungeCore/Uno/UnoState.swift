import Foundation

public struct UnoPlayerState: Codable, Sendable, Equatable {
    public var playerId: PlayerID
    public var displayName: String
    public var seatIndex: Int
    public var marker: SeatMarker
    public var hand: [UnoCard]
    public var calledUno: Bool

    public init(
        playerId: PlayerID,
        displayName: String,
        seatIndex: Int,
        marker: SeatMarker,
        hand: [UnoCard] = [],
        calledUno: Bool = false
    ) {
        self.playerId = playerId
        self.displayName = displayName
        self.seatIndex = seatIndex
        self.marker = marker
        self.hand = hand
        self.calledUno = calledUno
    }
}

/// Authoritative Uno state — server only for live matches.
/// `seed` is retained for audit on the server and must never appear in client views.
public struct UnoState: Codable, Sendable, Equatable {
    public var ruleSet: UnoRuleSet
    public var players: [UnoPlayerState]
    public var drawPile: [UnoCard]
    public var discardPile: [UnoCard]
    public var currentPlayerIndex: Int
    public var direction: Int // +1 clockwise, -1 counterclockwise
    public var currentColor: UnoColor
    public var pendingDrawCount: Int
    public var isDrawing: Bool
    public var finished: Bool
    public var winnerIds: [PlayerID]
    /// Server-only secret. Never encode into ClientEnvelope / views intentionally exposed to clients.
    public var seed: UInt64
    /// Partner groups when `ruleSet.teamPlay` is on; empty for free-for-all.
    public var teams: [[PlayerID]] = []

    public func teamIndex(of playerId: PlayerID) -> Int? {
        teams.firstIndex(where: { $0.contains(playerId) })
    }

    public var currentPlayerId: PlayerID? {
        guard players.indices.contains(currentPlayerIndex) else { return nil }
        return players[currentPlayerIndex].playerId
    }

    public var discardTop: UnoCard? {
        discardPile.last
    }
}
