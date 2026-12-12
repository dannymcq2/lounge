import Foundation

public struct UnoPublicPlayer: Codable, Sendable, Equatable {
    public var playerId: PlayerID
    public var displayName: String
    public var seatIndex: Int
    public var marker: SeatMarker
    public var handCount: Int
    public var calledUno: Bool
    public var teamIndex: Int?
    public var knockedOut: Bool
    public var flexCharge: Int
}

public struct UnoPublicView: Codable, Sendable, Equatable {
    public var players: [UnoPublicPlayer]
    public var currentPlayerId: PlayerID?
    public var directionClockwise: Bool
    public var discardTop: UnoCard?
    public var currentColor: UnoColor?
    public var drawPileCount: Int
    public var pendingDrawCount: Int
    public var drawMode: UnoDrawMode
    public var finished: Bool
    public var winners: [PlayerID]
    /// True when the current player is in a multi-draw sequence (drawUntilMatch*).
    public var isDrawing: Bool
    public var usesLauncher: Bool
    public var lastLaunch: UnoLaunch?
    /// False for All Wild: no color to call or show.
    public var usesColors: Bool
    public var lastRoulette: UnoLaunch?
    public var darkSide: Bool
    public var usesFlex: Bool
}

public struct UnoPrivateView: Codable, Sendable, Equatable {
    public var playerId: PlayerID
    public var hand: [UnoCard]
    /// Teams: partners may look at each other's hand.
    public var partnerHand: [UnoCard]?
}
