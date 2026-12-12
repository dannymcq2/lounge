import Foundation

/// Visual marker so duplicate display names stay distinguishable.
public enum SeatMarker: String, Codable, Sendable, CaseIterable, Equatable {
    case coral
    case teal
    case gold
    case violet
    case sky
    case lime
    case rose
    case slate

    public static func marker(forSeatIndex index: Int) -> SeatMarker {
        let all = SeatMarker.allCases
        return all[index % all.count]
    }
}

public struct Seat: Codable, Sendable, Equatable, Identifiable {
    public var id: PlayerID { playerId }

    public var playerId: PlayerID
    /// Label only — never used as identity for wins/seats/trophies.
    public var displayName: String
    public var seatIndex: Int
    public var teamId: TeamID?
    /// Color/marker for UI when names collide.
    public var marker: SeatMarker

    public init(
        playerId: PlayerID,
        displayName: String,
        seatIndex: Int,
        teamId: TeamID? = nil,
        marker: SeatMarker? = nil
    ) {
        self.playerId = playerId
        self.displayName = displayName
        self.seatIndex = seatIndex
        self.teamId = teamId
        self.marker = marker ?? SeatMarker.marker(forSeatIndex: seatIndex)
    }
}

public struct Team: Codable, Sendable, Equatable, Identifiable {
    public var id: TeamID
    public var seatIndexes: [Int]

    public init(id: TeamID = TeamID(), seatIndexes: [Int]) {
        self.id = id
        self.seatIndexes = seatIndexes
    }
}
