import Foundation

public enum GamePickerMode: String, Codable, Sendable {
    case hostDecides
    case playersVote
}

public enum SessionPhase: String, Codable, Sendable {
    case lobby
    case voting
    case playing
    case results
}

public struct PlayerProfile: Codable, Sendable, Equatable {
    public var playerId: PlayerID
    /// Label only; changeable anytime including mid-match.
    public var displayName: String
    public var trophies: TrophyStats

    public init(playerId: PlayerID, displayName: String, trophies: TrophyStats = TrophyStats()) {
        self.playerId = playerId
        self.displayName = displayName
        self.trophies = trophies
    }
}

public struct SessionMember: Codable, Sendable, Equatable {
    public var profile: PlayerProfile
    public var seatIndex: Int?
    public var isConnected: Bool
    public var marker: SeatMarker

    public init(
        profile: PlayerProfile,
        seatIndex: Int? = nil,
        isConnected: Bool = true,
        marker: SeatMarker = .coral
    ) {
        self.profile = profile
        self.seatIndex = seatIndex
        self.isConnected = isConnected
        self.marker = marker
    }

    public var playerId: PlayerID { profile.playerId }
    public var displayName: String { profile.displayName }
}

/// Platform session (lobby / voting / results). Full match engine state lives server-side only.
public struct Session: Codable, Sendable, Equatable {
    public var id: SessionID
    public var hostId: PlayerID
    public var createdAt: Date
    public var members: [SessionMember]
    public var gamePickerMode: GamePickerMode
    public var enabledGames: [GameID]
    public var voteCountdownSeconds: Int
    public var seatShuffleInterval: Int
    public var matchCount: Int
    public var phase: SessionPhase
    /// Last-used rule payloads keyed by game (opaque Data for M1).
    public var lastRuleSets: [GameID: Data]

    public init(
        id: SessionID = SessionID(),
        hostId: PlayerID,
        createdAt: Date = Date(),
        members: [SessionMember] = [],
        gamePickerMode: GamePickerMode = .hostDecides,
        enabledGames: [GameID] = [.uno],
        voteCountdownSeconds: Int = 15,
        seatShuffleInterval: Int = 2,
        matchCount: Int = 0,
        phase: SessionPhase = .lobby,
        lastRuleSets: [GameID: Data] = [:]
    ) {
        self.id = id
        self.hostId = hostId
        self.createdAt = createdAt
        self.members = members
        self.gamePickerMode = gamePickerMode
        self.enabledGames = enabledGames
        self.voteCountdownSeconds = voteCountdownSeconds
        self.seatShuffleInterval = seatShuffleInterval
        self.matchCount = matchCount
        self.phase = phase
        self.lastRuleSets = lastRuleSets
    }

    public mutating func applyDisplayNameChange(playerId: PlayerID, newName: String) throws {
        let validated = try DisplayName.validatedOrThrow(newName)
        guard let idx = members.firstIndex(where: { $0.playerId == playerId }) else {
            throw GameEngineError.playerNotInGame
        }
        members[idx].profile.displayName = validated
    }

    @discardableResult
    public mutating func join(_ member: SessionMember) -> [SessionEvent] {
        var events: [SessionEvent] = []
        if let idx = members.firstIndex(where: { $0.playerId == member.playerId }) {
            members[idx].isConnected = true
        } else {
            var seated = member
            let taken = Set(members.compactMap(\.seatIndex))
            let seatIndex = seated.seatIndex.flatMap { taken.contains($0) ? nil : $0 }
                ?? (0...).first(where: { !taken.contains($0) })!
            seated.seatIndex = seatIndex
            seated.marker = SeatMarker.marker(forSeatIndex: seatIndex)
            members.append(seated)
            events.append(.memberJoined(
                playerId: seated.playerId,
                displayName: seated.displayName,
                seatIndex: seatIndex,
                marker: seated.marker
            ))
        }
        return events
    }

    public mutating func transferHost(from currentHost: PlayerID, to newHost: PlayerID) throws -> SessionEvent {
        guard currentHost == hostId else { throw GameEngineError.illegalAction }
        guard members.contains(where: { $0.playerId == newHost }) else { throw GameEngineError.playerNotInGame }
        hostId = newHost
        return .hostTransferred(newHostId: newHost)
    }

    /// Host ends the active match. Phase moves to `.results` so clients can show the board / leave.
    public mutating func endGame(from host: PlayerID) throws -> SessionEvent {
        guard host == hostId else { throw GameEngineError.illegalAction }
        guard phase == .playing || phase == .voting else { throw GameEngineError.illegalAction }
        phase = .results
        return .gameEnded(byHostId: host)
    }

    public func seats() -> [Seat] {
        members.compactMap { member in
            guard let seatIndex = member.seatIndex else { return nil }
            return Seat(
                playerId: member.playerId,
                displayName: member.displayName,
                seatIndex: seatIndex,
                marker: member.marker
            )
        }
        .sorted { $0.seatIndex < $1.seatIndex }
    }

    /// Shuffle seat indexes when matchCount indicates an interval boundary.
    public mutating func shuffleSeatsIfNeeded(seed: UInt64) {
        guard seatShuffleInterval > 0 else { return }
        guard matchCount > 0, matchCount % seatShuffleInterval == 0 else { return }
        let seated = members.enumerated().compactMap { offset, member -> (Int, Int)? in
            guard let seatIndex = member.seatIndex else { return nil }
            return (offset, seatIndex)
        }
        guard seated.count > 1 else { return }
        var indexes = seated.map(\.1)
        SeededShuffle.shuffle(&indexes, seed: seed)
        for (i, pair) in seated.enumerated() {
            members[pair.0].seatIndex = indexes[i]
            members[pair.0].marker = SeatMarker.marker(forSeatIndex: indexes[i])
        }
    }
}

/// One choice in the vote lobby: a game and, for Uno, which preset to play.
public struct VoteOption: Codable, Sendable, Hashable {
    public var game: GameID
    public var preset: UnoPreset?

    public init(game: GameID, preset: UnoPreset? = nil) {
        self.game = game
        self.preset = preset
    }

    /// Two different choices. While Uno is the only game, that means two different presets.
    /// Custom needs host toggles and Teams needs 4 or 6 players, so they're left out of random draws.
    public static func randomPair(
        games: [GameID],
        playerCount: Int,
        using rng: inout some RandomNumberGenerator
    ) -> [VoteOption] {
        var pool: [VoteOption] = games.filter { $0 != .uno }.map { VoteOption(game: $0) }
        if games.contains(.uno) || pool.isEmpty {
            pool += UnoPreset.votable(playerCount: playerCount).map { VoteOption(game: .uno, preset: $0) }
        }
        return Array(pool.shuffled(using: &rng).prefix(2))
    }
}

public extension UnoPreset {
    static func votable(playerCount: Int) -> [UnoPreset] {
        selectable.filter { preset in
            switch preset {
            case .custom: return false
            case .teams: return playerCount == 4 || playerCount == 6
            default: return true
            }
        }
    }
}

public struct VoteState: Codable, Sendable, Equatable {
    public var options: [VoteOption]
    public var votes: [String: VoteOption] // playerId.rawValue → choice
    public var endsAt: Date
    public var result: VoteOption?

    public init(options: [VoteOption], votes: [PlayerID: VoteOption] = [:], endsAt: Date, result: VoteOption? = nil) {
        precondition(options.count == 2, "Vote lobby shows exactly 2 choices")
        self.options = options
        self.votes = Dictionary(uniqueKeysWithValues: votes.map { ($0.key.rawValue, $0.value) })
        self.endsAt = endsAt
        self.result = result
    }
}

public struct ChatMessage: Codable, Sendable, Equatable, Identifiable {
    public var id: String
    public var sessionId: SessionID
    public var authorId: PlayerID
    public var text: String
    public var sentAt: Date

    public init(
        id: String = UUID().uuidString,
        sessionId: SessionID,
        authorId: PlayerID,
        text: String,
        sentAt: Date = Date()
    ) {
        self.id = id
        self.sessionId = sessionId
        self.authorId = authorId
        self.text = text
        self.sentAt = sentAt
    }
}
