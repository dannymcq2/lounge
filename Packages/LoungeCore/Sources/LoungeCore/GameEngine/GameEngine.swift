import Foundation

/// Shared game contract. Live matches run `apply` only on the server.
/// `seed` is supplied by the caller (server for online play); never invent live seeds on clients.
public protocol GameEngine: Sendable {
    associatedtype State: Codable & Sendable
    associatedtype Action: Codable & Sendable
    associatedtype PublicView: Codable & Sendable
    associatedtype PrivateView: Codable & Sendable
    associatedtype RuleSet: Codable & Sendable

    static var gameID: GameID { get }
    static var supportedModes: Set<PlayMode> { get }
    static var playerRange: ClosedRange<Int> { get }

    static func setup(
        players: [Seat],
        teams: [Team]?,
        ruleSet: RuleSet,
        seed: UInt64
    ) -> State

    static func legalActions(for player: PlayerID, in state: State) -> [Action]
    static func apply(_ action: Action, from player: PlayerID, to state: State) throws -> State

    static func publicView(_ state: State) -> PublicView
    static func privateView(for player: PlayerID, in state: State) -> PrivateView

    static func isFinished(_ state: State) -> Bool
    static func winners(_ state: State) -> [PlayerID]
}

public enum GameEngineError: Error, Equatable, Sendable {
    case notPlayersTurn
    case illegalAction
    case gameAlreadyFinished
    case invalidPlayerCount
    case playerNotInGame
}
