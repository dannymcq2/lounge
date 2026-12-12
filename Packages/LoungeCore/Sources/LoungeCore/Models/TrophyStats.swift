import Foundation

/// Win counts keyed by playerId — never by display name.
public struct TrophyStats: Codable, Sendable, Equatable {
    public var totalWins: Int
    public var winsByGame: [GameID: Int]

    public init(totalWins: Int = 0, winsByGame: [GameID: Int] = [:]) {
        self.totalWins = totalWins
        self.winsByGame = winsByGame
    }

    public mutating func recordWin(game: GameID) {
        totalWins += 1
        winsByGame[game, default: 0] += 1
    }

    public func wins(for game: GameID) -> Int {
        winsByGame[game, default: 0]
    }
}

/// Per-player trophy bag; identity is always playerId.
public struct PlayerTrophies: Codable, Sendable, Equatable {
    public var playerId: PlayerID
    public var stats: TrophyStats

    public init(playerId: PlayerID, stats: TrophyStats = TrophyStats()) {
        self.playerId = playerId
        self.stats = stats
    }
}
