import Foundation

public enum UnoEngine: GameEngine {
    public typealias State = UnoState
    public typealias Action = UnoAction
    public typealias PublicView = UnoPublicView
    public typealias PrivateView = UnoPrivateView
    public typealias RuleSet = UnoRuleSet

    public static var gameID: GameID { .uno }
    public static var supportedModes: Set<PlayMode> { [.freeForAll, .oneVone] }
    public static var playerRange: ClosedRange<Int> { 2...6 }

    public static func setup(
        players: [Seat],
        teams: [Team]?,
        ruleSet: UnoRuleSet,
        seed: UInt64
    ) -> UnoState {
        precondition(playerRange.contains(players.count), "Uno supports 2...6 players")

        var deck = UnoDeckFactory.deck(ruleSet.deck)
        SeededShuffle.shuffle(&deck, seed: seed)

        let ordered = players.sorted { $0.seatIndex < $1.seatIndex }
        var playerStates: [UnoPlayerState] = ordered.map {
            UnoPlayerState(
                playerId: $0.playerId,
                displayName: $0.displayName,
                seatIndex: $0.seatIndex,
                marker: $0.marker
            )
        }

        for i in playerStates.indices {
            var hand: [UnoCard] = []
            for _ in 0..<ruleSet.startingHandSize {
                guard let card = deck.popLast() else { break }
                hand.append(card)
            }
            playerStates[i].hand = hand
        }

        // Flip until a non-wild starter (classic). If all wild (allWild deck), accept wild and set red.
        var discard: [UnoCard] = []
        var currentColor: UnoColor = .red
        while let card = deck.popLast() {
            discard.append(card)
            if card.isWild {
                if ruleSet.deck == .allWild {
                    currentColor = .red
                    break
                }
                continue
            }
            currentColor = card.color ?? .red
            break
        }

        // Apply starter action effects for skip/reverse/drawTwo on initial flip.
        var direction = 1
        var currentIndex = 0
        var pendingDraw = 0
        if let top = discard.last, !top.isWild {
            switch top.rank {
            case .skip:
                currentIndex = (currentIndex + direction + playerStates.count) % playerStates.count
            case .reverse:
                direction = -1
                if playerStates.count == 2 {
                    currentIndex = (currentIndex + direction + playerStates.count) % playerStates.count
                }
            case .drawTwo:
                pendingDraw = 2
            default:
                break
            }
        }

        return UnoState(
            ruleSet: ruleSet,
            players: playerStates,
            drawPile: deck,
            discardPile: discard,
            currentPlayerIndex: currentIndex,
            direction: direction,
            currentColor: currentColor,
            pendingDrawCount: pendingDraw,
            isDrawing: false,
            finished: false,
            winnerIds: [],
            seed: seed,
            teams: ruleSet.teamPlay ? partnerGroups(ordered: ordered, teams: teams) : []
        )
    }

    /// Explicit `teams` win; otherwise partners sit opposite (needs 4 or 6 players, else free-for-all).
    private static func partnerGroups(ordered: [Seat], teams: [Team]?) -> [[PlayerID]] {
        if let teams, !teams.isEmpty {
            return teams.map { team in
                team.seatIndexes.compactMap { index in
                    ordered.first(where: { $0.seatIndex == index })?.playerId
                }
            }
        }
        guard ordered.count == 4 || ordered.count == 6 else { return [] }
        let half = ordered.count / 2
        return (0..<half).map { [ordered[$0].playerId, ordered[$0 + half].playerId] }
    }

    public static func legalActions(for player: PlayerID, in state: UnoState) -> [UnoAction] {
        guard !state.finished else { return [] }
        guard let pIndex = state.players.firstIndex(where: { $0.playerId == player }) else { return [] }
        let hand = state.players[pIndex].hand
        guard let top = state.discardTop else { return [] }

        var actions: [UnoAction] = []

        guard state.currentPlayerId == player else {
            guard state.ruleSet.jumpIn, state.pendingDrawCount == 0, !state.isDrawing, !top.isWild else { return [] }
            for card in hand where !card.isWild && card.color == top.color && card.rank == top.rank {
                appendPlay(&actions, card: card, playerIndex: pIndex, in: state)
            }
            return uniqueActions(actions)
        }

        if state.pendingDrawCount > 0 {
            if state.ruleSet.allowStackDrawTwo {
                for card in hand where card.rank == .drawTwo {
                    actions.append(.play(cardId: card.id, chosenColor: nil))
                }
            }
            if state.ruleSet.allowStackWildDrawFour {
                for card in hand where card.rank == .wildDrawFour {
                    for color in UnoColor.allCases {
                        actions.append(.play(cardId: card.id, chosenColor: color))
                    }
                }
            }
            actions.append(.draw) // accept the pending draws
            return uniqueActions(actions)
        }

        if state.isDrawing {
            switch state.ruleSet.drawMode {
            case .drawOne:
                break
            case .drawUntilMatchPlay:
                // Still drawing until match; only draw is legal until a match appears (then auto-play in apply).
                actions.append(.draw)
            case .drawUntilMatchOptional:
                actions.append(.draw)
                let playable = hand.filter { $0.matches(top: top, currentColor: state.currentColor) }
                if !playable.isEmpty {
                    actions.append(.stopDrawing)
                    for card in playable {
                        appendPlay(&actions, card: card, playerIndex: pIndex, in: state)
                    }
                }
            }
            return uniqueActions(actions)
        }

        let playable = hand.filter { $0.matches(top: top, currentColor: state.currentColor) }
        for card in playable {
            appendPlay(&actions, card: card, playerIndex: pIndex, in: state)
        }
        actions.append(.draw)
        if hand.count == 1 {
            actions.append(.callUno)
        }
        if canPassCard(playerIndex: pIndex, in: state) {
            for card in hand {
                actions.append(.passCard(cardId: card.id))
            }
        }
        return uniqueActions(actions)
    }

    /// Once per turn, never your last card, and only to a partner who is still in.
    private static func canPassCard(playerIndex: Int, in state: UnoState) -> Bool {
        guard state.ruleSet.teamPlay,
              !state.passedThisTurn,
              state.players[playerIndex].hand.count > 1,
              let partner = state.partner(of: state.players[playerIndex].playerId),
              let partnerIndex = state.players.firstIndex(where: { $0.playerId == partner }) else {
            return false
        }
        return !state.isOut(partnerIndex)
    }

    public static func apply(_ action: UnoAction, from player: PlayerID, to state: UnoState) throws -> UnoState {
        guard !state.finished else { throw GameEngineError.gameAlreadyFinished }
        let legal = legalActions(for: player, in: state)

        if state.currentPlayerId != player {
            // Jump-in: an identical card played out of turn takes the turn from there.
            guard case .play(let cardId, let chosenColor, let swapWith) = action,
                  legal.contains(action),
                  let pIndex = state.players.firstIndex(where: { $0.playerId == player }) else {
                throw GameEngineError.notPlayersTurn
            }
            var next = state
            next.currentPlayerIndex = pIndex
            next.passedThisTurn = false
            return try applyPlay(playerIndex: pIndex, cardId: cardId, chosenColor: chosenColor, swapWith: swapWith, state: next)
        }

        guard legal.contains(action) || softContains(legal, action) else {
            throw GameEngineError.illegalAction
        }

        var next = state
        guard let pIndex = next.players.firstIndex(where: { $0.playerId == player }) else {
            throw GameEngineError.playerNotInGame
        }

        switch action {
        case .callUno:
            next.players[pIndex].calledUno = true
            return next

        case .draw:
            return try applyDraw(playerIndex: pIndex, state: next)

        case .stopDrawing:
            guard next.isDrawing, next.ruleSet.drawMode == .drawUntilMatchOptional else {
                throw GameEngineError.illegalAction
            }
            next.isDrawing = false
            advanceTurn(&next)
            return next

        case .pass:
            guard next.isDrawing == false else { throw GameEngineError.illegalAction }
            advanceTurn(&next)
            return next

        case .play(let cardId, let chosenColor, let swapWith):
            return try applyPlay(playerIndex: pIndex, cardId: cardId, chosenColor: chosenColor, swapWith: swapWith, state: next)

        case .passCard(let cardId):
            guard let partner = next.partner(of: player),
                  let partnerIndex = next.players.firstIndex(where: { $0.playerId == partner }),
                  let cardIndex = next.players[pIndex].hand.firstIndex(where: { $0.id == cardId }) else {
                throw GameEngineError.illegalAction
            }
            let card = next.players[pIndex].hand.remove(at: cardIndex)
            next.players[partnerIndex].hand.append(card)
            next.players[partnerIndex].calledUno = false
            next.passedThisTurn = true
            return next
        }
    }

    public static func publicView(_ state: UnoState) -> UnoPublicView {
        UnoPublicView(
            players: state.players.map {
                UnoPublicPlayer(
                    playerId: $0.playerId,
                    displayName: $0.displayName,
                    seatIndex: $0.seatIndex,
                    marker: $0.marker,
                    handCount: $0.hand.count,
                    calledUno: $0.calledUno,
                    teamIndex: state.teamIndex(of: $0.playerId)
                )
            },
            currentPlayerId: state.currentPlayerId,
            directionClockwise: state.direction > 0,
            discardTop: state.discardTop,
            currentColor: state.currentColor,
            drawPileCount: state.drawPile.count,
            pendingDrawCount: state.pendingDrawCount,
            drawMode: state.ruleSet.drawMode,
            finished: state.finished,
            winners: state.winnerIds,
            isDrawing: state.isDrawing,
            usesLauncher: state.ruleSet.launcher,
            lastLaunch: state.lastLaunch
        )
    }

    public static func privateView(for player: PlayerID, in state: UnoState) -> UnoPrivateView {
        let hand = state.players.first(where: { $0.playerId == player })?.hand ?? []
        let partnerHand = state.partner(of: player).flatMap { partner in
            state.players.first(where: { $0.playerId == partner })?.hand
        }
        return UnoPrivateView(playerId: player, hand: hand, partnerHand: partnerHand)
    }

    public static func isFinished(_ state: UnoState) -> Bool {
        state.finished
    }

    public static func winners(_ state: UnoState) -> [PlayerID] {
        state.winnerIds
    }

    // MARK: - Internals

    private static func appendPlay(_ actions: inout [UnoAction], card: UnoCard, playerIndex: Int, in state: UnoState) {
        let colors: [UnoColor?] = card.isWild ? UnoColor.allCases : [nil]
        let targets: [PlayerID?] = needsSwapTarget(card, playerIndex: playerIndex, in: state)
            ? state.players.indices.filter { $0 != playerIndex && !state.isOut($0) }.map { state.players[$0].playerId }
            : [nil]
        for color in colors {
            for target in targets {
                actions.append(.play(cardId: card.id, chosenColor: color, swapWith: target))
            }
        }
    }

    /// A 7 under Seven-O needs a target, unless it is the player's last card (they win instead).
    public static func needsSwapTarget(_ card: UnoCard, playerIndex: Int, in state: UnoState) -> Bool {
        state.ruleSet.sevenO && card.rank == .seven && state.players[playerIndex].hand.count > 1
    }

    /// Forced plays pick the opponent holding the fewest cards.
    private static func defaultSwapTarget(playerIndex: Int, in state: UnoState) -> PlayerID? {
        state.players.indices
            .filter { $0 != playerIndex && !state.isOut($0) }
            .min(by: { state.players[$0].hand.count < state.players[$1].hand.count })
            .map { state.players[$0].playerId }
    }

    private static func uniqueActions(_ actions: [UnoAction]) -> [UnoAction] {
        var seen = Set<String>()
        var result: [UnoAction] = []
        let encoder = JSONEncoder()
        for action in actions {
            let data = (try? encoder.encode(action)) ?? Data()
            let key = data.base64EncodedString()
            if seen.insert(key).inserted {
                result.append(action)
            }
        }
        return result
    }

    private static func softContains(_ legal: [UnoAction], _ action: UnoAction) -> Bool {
        legal.contains(action)
    }

    private static func applyDraw(playerIndex: Int, state: UnoState) throws -> UnoState {
        var next = state

        if next.pendingDrawCount > 0 {
            for _ in 0..<next.pendingDrawCount {
                try drawOne(into: &next, playerIndex: playerIndex)
            }
            next.pendingDrawCount = 0
            next.isDrawing = false
            advanceTurn(&next)
            return next
        }

        if next.ruleSet.launcher {
            let count = launcherRoll(next)
            for _ in 0..<count {
                try drawOne(into: &next, playerIndex: playerIndex)
            }
            next.lastLaunch = UnoLaunch(
                playerId: next.players[playerIndex].playerId,
                count: count,
                sequence: (next.lastLaunch?.sequence ?? 0) + 1
            )
            next.isDrawing = false
            advanceTurn(&next)
            return next
        }

        switch next.ruleSet.drawMode {
        case .drawOne:
            try drawOne(into: &next, playerIndex: playerIndex)
            next.isDrawing = false
            advanceTurn(&next)
            return next

        case .drawUntilMatchPlay:
            next.isDrawing = true
            while true {
                try drawOne(into: &next, playerIndex: playerIndex)
                guard let top = next.discardTop else { break }
                if let drawn = next.players[playerIndex].hand.last,
                   drawn.matches(top: top, currentColor: next.currentColor) {
                    // Must play the matching card.
                    return try applyPlay(
                        playerIndex: playerIndex,
                        cardId: drawn.id,
                        chosenColor: drawn.isWild ? .red : nil,
                        swapWith: needsSwapTarget(drawn, playerIndex: playerIndex, in: next)
                            ? defaultSwapTarget(playerIndex: playerIndex, in: next)
                            : nil,
                        state: next,
                        fromForcedDraw: true
                    )
                }
                if next.drawPile.isEmpty && next.discardPile.count <= 1 {
                    next.isDrawing = false
                    advanceTurn(&next)
                    return next
                }
            }
            return next

        case .drawUntilMatchOptional:
            next.isDrawing = true
            try drawOne(into: &next, playerIndex: playerIndex)
            return next
        }
    }

    /// Weighted 0–8: often small, occasionally brutal. Deterministic from the secret seed and table state.
    static func launcherRoll(_ state: UnoState) -> Int {
        let weights = [25, 20, 15, 12, 10, 7, 5, 3, 3]
        let mix = state.seed
            ^ (UInt64(state.discardPile.count) << 32)
            ^ (UInt64(state.drawPile.count) << 16)
            ^ UInt64((state.lastLaunch?.sequence ?? 0) + 1) &* 0x9E3779B97F4A7C15
        var rng = SplitMix64(seed: mix)
        var roll = Int(rng.next() % UInt64(weights.reduce(0, +)))
        for (count, weight) in weights.enumerated() {
            if roll < weight { return count }
            roll -= weight
        }
        return 0
    }

    private static func applyPlay(
        playerIndex: Int,
        cardId: String,
        chosenColor: UnoColor?,
        swapWith: PlayerID? = nil,
        state: UnoState,
        fromForcedDraw: Bool = false
    ) throws -> UnoState {
        var next = state
        guard let cardIndex = next.players[playerIndex].hand.firstIndex(where: { $0.id == cardId }) else {
            throw GameEngineError.illegalAction
        }
        let card = next.players[playerIndex].hand[cardIndex]
        guard let top = next.discardTop else { throw GameEngineError.illegalAction }

        if next.pendingDrawCount > 0 {
            let stackingOK =
                (card.rank == .drawTwo && next.ruleSet.allowStackDrawTwo)
                || (card.rank == .wildDrawFour && next.ruleSet.allowStackWildDrawFour)
            guard stackingOK else { throw GameEngineError.illegalAction }
        } else if !fromForcedDraw {
            guard card.matches(top: top, currentColor: next.currentColor) else {
                throw GameEngineError.illegalAction
            }
        }

        var swapIndex: Int?
        if needsSwapTarget(card, playerIndex: playerIndex, in: next) {
            guard let swapWith,
                  let target = next.players.firstIndex(where: { $0.playerId == swapWith }),
                  target != playerIndex else {
                throw GameEngineError.illegalAction
            }
            swapIndex = target
        }

        if card.isWild {
            guard let chosenColor else { throw GameEngineError.illegalAction }
            next.currentColor = chosenColor
        } else if let color = card.color {
            next.currentColor = color
        }

        next.players[playerIndex].hand.remove(at: cardIndex)
        next.discardPile.append(card)
        next.isDrawing = false

        if next.players[playerIndex].hand.count == 0 {
            let player = next.players[playerIndex].playerId
            if let team = next.teamIndex(of: player) {
                let partners = next.teams[team]
                let allOut = partners.allSatisfy { id in
                    next.players.first(where: { $0.playerId == id })?.hand.isEmpty ?? true
                }
                if allOut {
                    next.finished = true
                    next.winnerIds = partners
                    return next
                }
            } else {
                next.finished = true
                next.winnerIds = [player]
                return next
            }
        }

        if next.players[playerIndex].hand.count == 1 {
            // Uno reminder is optional; not calling is allowed in M1 classic.
        } else {
            next.players[playerIndex].calledUno = false
        }

        if let swapIndex {
            let mine = next.players[playerIndex].hand
            next.players[playerIndex].hand = next.players[swapIndex].hand
            next.players[swapIndex].hand = mine
            next.players[playerIndex].calledUno = false
            next.players[swapIndex].calledUno = false
        } else if next.ruleSet.sevenO, card.rank == .zero {
            let active = next.players.indices.filter { !next.isOut($0) }
            let hands = active.map { next.players[$0].hand }
            let step = next.direction > 0 ? 1 : active.count - 1
            for (i, hand) in hands.enumerated() {
                next.players[active[(i + step) % active.count]].hand = hand
            }
            for i in next.players.indices {
                next.players[i].calledUno = false
            }
        }

        switch card.rank {
        case .skip:
            advanceTurn(&next)
            advanceTurn(&next)
        case .reverse:
            next.direction *= -1
            if next.players.indices.filter({ !next.isOut($0) }).count == 2 {
                advanceTurn(&next)
            }
            advanceTurn(&next)
        case .drawTwo:
            next.pendingDrawCount += 2
            advanceTurn(&next)
        case .wildDrawFour:
            next.pendingDrawCount += 4
            advanceTurn(&next)
        case .wild:
            advanceTurn(&next)
        default:
            advanceTurn(&next)
        }
        return next
    }

    private static func drawOne(into state: inout UnoState, playerIndex: Int) throws {
        if state.drawPile.isEmpty {
            reshuffleDiscardIntoDraw(&state)
        }
        guard let card = state.drawPile.popLast() else {
            return
        }
        state.players[playerIndex].hand.append(card)
        state.players[playerIndex].calledUno = false
    }

    private static func reshuffleDiscardIntoDraw(_ state: inout UnoState) {
        guard state.discardPile.count > 1 else { return }
        let top = state.discardPile.removeLast()
        var rest = state.discardPile
        state.discardPile = [top]
        // Reshuffle using a derived seed so clients never need the original secret exposed;
        // still server-side only. Derived deterministically from secret seed + discard count.
        let derived = state.seed &+ UInt64(rest.count) &* 0x9E3779B97F4A7C15
        SeededShuffle.shuffle(&rest, seed: derived)
        state.drawPile = rest
    }

    private static func advanceTurn(_ state: inout UnoState) {
        let count = state.players.count
        guard count > 0 else { return }
        state.passedThisTurn = false
        for _ in 0..<count {
            state.currentPlayerIndex =
                (state.currentPlayerIndex + state.direction + count) % count
            if !state.isOut(state.currentPlayerIndex) { return }
        }
    }
}
