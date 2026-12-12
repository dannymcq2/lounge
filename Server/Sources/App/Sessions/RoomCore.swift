import Foundation
import LoungeCore

enum RoomError: Error, Equatable {
    case notAMember
    case notHost
    case wrongPhase
    case tableFull
    case badPlayerCount
}

/// One session's authoritative state and rules, with no networking. Every change bumps `seq`
/// and produces a frame per member, each built from that member's own view.
struct RoomCore {
    struct Outbound: Equatable {
        var to: PlayerID
        var frame: ServerFrame
    }

    static let maxSeats = UnoEngine.playerRange.upperBound

    private(set) var session: Session
    let inviteToken: String
    /// Full match state, seed included. Server memory only.
    private(set) var uno: UnoState?
    private(set) var seq: UInt64 = 0
    private let makeSeed: () -> UInt64

    init(id: SessionID = SessionID(), host: PlayerProfile, inviteToken: String, makeSeed: @escaping () -> UInt64) {
        var session = Session(id: id, hostId: host.playerId)
        session.join(SessionMember(profile: host, isConnected: false))
        self.session = session
        self.inviteToken = inviteToken
        self.makeSeed = makeSeed
    }

    func isMember(_ player: PlayerID) -> Bool {
        session.members.contains { $0.playerId == player }
    }

    /// Whose turn it is while a match is in progress. Nil in the lobby and after the match.
    var currentTurn: PlayerID? {
        guard session.phase == .playing else { return nil }
        return uno?.currentPlayerId
    }

    func frame(for player: PlayerID, events: [SessionEvent] = [], ack: String? = nil, error: ServerError? = nil) -> ServerFrame {
        let game = uno.map { state in
            UnoClientView(
                publicView: UnoEngine.publicView(state),
                privateView: UnoEngine.privateView(for: player, in: state),
                legalActions: UnoEngine.legalActions(for: player, in: state)
            )
        }
        return ServerFrame(seq: seq, session: session, game: game, events: events, ack: ack, error: error)
    }

    // MARK: - Membership

    mutating func join(_ profile: PlayerProfile) throws -> [Outbound] {
        var profile = profile
        profile.displayName = try DisplayName.validatedOrThrow(profile.displayName)
        let existing = session.members.first { $0.playerId == profile.playerId }
        if existing == nil {
            guard session.members.count < Self.maxSeats else { throw RoomError.tableFull }
        }
        let events = session.join(SessionMember(profile: profile, isConnected: false))
        // Presence follows the socket, not the join call.
        if let index = session.members.firstIndex(where: { $0.playerId == profile.playerId }) {
            session.members[index].isConnected = existing?.isConnected ?? false
        }
        return commit(events)
    }

    mutating func setConnected(_ player: PlayerID, _ connected: Bool) -> [Outbound] {
        guard let index = session.members.firstIndex(where: { $0.playerId == player }),
              session.members[index].isConnected != connected else { return [] }
        session.members[index].isConnected = connected
        return commit([])
    }

    /// After the host's grace period: hand hosting to the first connected member by seat.
    mutating func transferHostIfAway() -> [Outbound] {
        guard let host = session.members.first(where: { $0.playerId == session.hostId }), !host.isConnected,
              let next = session.members
                .filter({ $0.isConnected })
                .min(by: { ($0.seatIndex ?? .max) < ($1.seatIndex ?? .max) }) else { return [] }
        session.hostId = next.playerId
        return commit([.hostTransferred(newHostId: next.playerId)])
    }

    // MARK: - Actions

    mutating func handle(_ message: ClientMessage, from player: PlayerID) -> [Outbound] {
        do {
            guard isMember(player) else { throw RoomError.notAMember }
            let events: [SessionEvent]
            switch message {
            case .uno(_, let action):
                events = try applyUno(action, from: player)
            case .session(_, .startMatch(let ruleSet)):
                events = try startMatch(ruleSet, from: player)
            case .session(_, let action):
                events = try SessionActionApplier.apply(action, from: player, to: &session)
                if case .endGame = action { uno = nil }
            }
            return commit(events, ack: (player, message.actionId))
        } catch {
            let rejection = ServerError(actionId: message.actionId, message: Self.describe(error))
            return [Outbound(to: player, frame: frame(for: player, error: rejection))]
        }
    }

    private mutating func applyUno(_ action: UnoAction, from player: PlayerID) throws -> [SessionEvent] {
        guard session.phase == .playing, let state = uno else { throw RoomError.wrongPhase }
        let next = try UnoEngine.apply(action, from: player, to: state)
        uno = next
        guard next.finished else { return [] }
        session.phase = .results
        session.matchCount += 1
        for winner in next.winnerIds {
            if let index = session.members.firstIndex(where: { $0.playerId == winner }) {
                session.members[index].profile.trophies.recordWin(game: .uno)
            }
        }
        return [.phaseChanged(.results)]
    }

    private mutating func startMatch(_ ruleSet: UnoRuleSet, from player: PlayerID) throws -> [SessionEvent] {
        guard player == session.hostId else { throw RoomError.notHost }
        guard session.phase == .lobby || session.phase == .results else { throw RoomError.wrongPhase }
        session.shuffleSeatsIfNeeded(seed: makeSeed())
        let seats = session.seats()
        guard UnoEngine.playerRange.contains(seats.count) else { throw RoomError.badPlayerCount }
        uno = UnoEngine.setup(players: seats, teams: nil, ruleSet: ruleSet, seed: makeSeed(), firstTurn: session.matchCount)
        session.lastRuleSets[.uno] = try JSONEncoder().encode(ruleSet)
        session.phase = .playing
        return [.phaseChanged(.playing)]
    }

    private mutating func commit(_ events: [SessionEvent], ack: (PlayerID, String)? = nil) -> [Outbound] {
        seq += 1
        return session.members.map { member in
            let ackId = ack.flatMap { $0.0 == member.playerId ? $0.1 : nil }
            return Outbound(to: member.playerId, frame: frame(for: member.playerId, events: events, ack: ackId))
        }
    }

    static func describe(_ error: Error) -> String {
        switch error {
        case GameEngineError.notPlayersTurn: return "It’s not your turn."
        case GameEngineError.illegalAction: return "That move isn’t allowed."
        case GameEngineError.gameAlreadyFinished: return "This game is over."
        case GameEngineError.playerNotInGame: return "You’re not in this game."
        case GameEngineError.invalidPlayerCount, RoomError.badPlayerCount: return "Uno needs 2 to 6 players."
        case RoomError.notAMember: return "Join the session first."
        case RoomError.notHost: return "Only the host can do that."
        case RoomError.wrongPhase: return "That isn’t available right now."
        case RoomError.tableFull: return "This table is full."
        case DisplayName.ValidationError.empty: return "Name can’t be empty."
        case DisplayName.ValidationError.tooLong(let max): return "Name must be \(max) characters or fewer."
        default: return "Something went wrong."
        }
    }
}
