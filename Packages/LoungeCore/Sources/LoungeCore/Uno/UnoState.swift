import Foundation

public struct UnoPlayerState: Codable, Sendable, Equatable {
    public var playerId: PlayerID
    public var displayName: String
    public var seatIndex: Int
    public var marker: SeatMarker
    public var hand: [UnoCard]
    public var calledUno: Bool
    /// Mercy rule: reached the card limit and left the round.
    public var knockedOut: Bool
    /// Flex: plays toward the next powered-up card, 0...UnoRuleSet.flexCharge.
    public var flexCharge: Int = 0

    public init(
        playerId: PlayerID,
        displayName: String,
        seatIndex: Int,
        marker: SeatMarker,
        hand: [UnoCard] = [],
        calledUno: Bool = false,
        knockedOut: Bool = false
    ) {
        self.playerId = playerId
        self.displayName = displayName
        self.seatIndex = seatIndex
        self.marker = marker
        self.hand = hand
        self.calledUno = calledUno
        self.knockedOut = knockedOut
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
    /// Teams: the current player already passed a card this turn.
    public var passedThisTurn: Bool = false
    /// Most recent launcher result (Attack), for clients to animate.
    public var lastLaunch: UnoLaunch?
    /// Most recent color roulette: who turned cards over and how many they kept.
    public var lastRoulette: UnoLaunch?
    /// Flip: the dark side is face up.
    public var darkSide: Bool = false

    public func teamIndex(of playerId: PlayerID) -> Int? {
        teams.firstIndex(where: { $0.contains(playerId) })
    }

    public func partner(of playerId: PlayerID) -> PlayerID? {
        guard let team = teamIndex(of: playerId) else { return nil }
        return teams[team].first(where: { $0 != playerId })
    }

    /// Knocked out by the mercy rule, or (teams) emptied their hand and waiting on their partner.
    public func isOut(_ index: Int) -> Bool {
        players[index].knockedOut || (!teams.isEmpty && players[index].hand.isEmpty)
    }

    public var currentPlayerId: PlayerID? {
        guard players.indices.contains(currentPlayerIndex) else { return nil }
        return players[currentPlayerIndex].playerId
    }

    public var discardTop: UnoCard? {
        discardPile.last
    }
}

public struct UnoLaunch: Codable, Sendable, Equatable {
    public var playerId: PlayerID
    public var count: Int
    /// Increments every launch so repeated identical results still read as new.
    public var sequence: Int

    public init(playerId: PlayerID, count: Int, sequence: Int) {
        self.playerId = playerId
        self.count = count
        self.sequence = sequence
    }
}
