import XCTest
@testable import LoungeCore

final class RuleVariantTests: XCTestCase {
    private let a = PlayerID(rawValue: "a")
    private let b = PlayerID(rawValue: "b")
    private let c = PlayerID(rawValue: "c")
    private let d = PlayerID(rawValue: "d")

    private func state(
        rules: UnoRuleSet,
        hands: [[UnoCard]],
        top: UnoCard = UnoCard(id: "top", color: .red, rank: .five),
        current: Int = 0,
        teams: [[PlayerID]] = []
    ) -> UnoState {
        let ids = [a, b, c, d]
        return UnoState(
            ruleSet: rules,
            players: hands.enumerated().map { index, hand in
                UnoPlayerState(playerId: ids[index], displayName: ids[index].rawValue, seatIndex: index, marker: .coral, hand: hand)
            },
            drawPile: [UnoCard(id: "deck", color: .blue, rank: .nine)],
            discardPile: [top],
            currentPlayerIndex: current,
            direction: 1,
            currentColor: top.color ?? .red,
            pendingDrawCount: 0,
            isDrawing: false,
            finished: false,
            winnerIds: [],
            seed: 1,
            teams: teams
        )
    }

    func testSevenSwapsHandsWithChosenPlayer() throws {
        var s = state(rules: .preset(.sevenO), hands: [
            [UnoCard(id: "r7", color: .red, rank: .seven), UnoCard(id: "a2", color: .blue, rank: .two)],
            [UnoCard(id: "b1", color: .green, rank: .one)],
            [UnoCard(id: "c1", color: .green, rank: .three), UnoCard(id: "c2", color: .green, rank: .four)],
        ])
        let legal = UnoEngine.legalActions(for: a, in: s)
        XCTAssertTrue(legal.contains(.play(cardId: "r7", chosenColor: nil, swapWith: b)))
        XCTAssertTrue(legal.contains(.play(cardId: "r7", chosenColor: nil, swapWith: c)))
        XCTAssertFalse(legal.contains(.play(cardId: "r7", chosenColor: nil)))

        s = try UnoEngine.apply(.play(cardId: "r7", chosenColor: nil, swapWith: b), from: a, to: s)
        XCTAssertEqual(s.players[0].hand.map(\.id), ["b1"])
        XCTAssertEqual(s.players[1].hand.map(\.id), ["a2"])
        XCTAssertEqual(s.currentPlayerId, b)
    }

    func testSevenAsLastCardWinsWithoutTarget() throws {
        var s = state(rules: .preset(.sevenO), hands: [
            [UnoCard(id: "r7", color: .red, rank: .seven)],
            [UnoCard(id: "b1", color: .green, rank: .one)],
        ])
        s = try UnoEngine.apply(.play(cardId: "r7", chosenColor: nil), from: a, to: s)
        XCTAssertEqual(s.winnerIds, [a])
    }

    func testZeroRotatesHandsInDirectionOfPlay() throws {
        var s = state(rules: .preset(.sevenO), hands: [
            [UnoCard(id: "r0", color: .red, rank: .zero), UnoCard(id: "a1", color: .blue, rank: .one)],
            [UnoCard(id: "b1", color: .green, rank: .one)],
            [UnoCard(id: "c1", color: .green, rank: .three)],
        ])
        s = try UnoEngine.apply(.play(cardId: "r0", chosenColor: nil), from: a, to: s)
        XCTAssertEqual(s.players[0].hand.map(\.id), ["c1"])
        XCTAssertEqual(s.players[1].hand.map(\.id), ["a1"])
        XCTAssertEqual(s.players[2].hand.map(\.id), ["b1"])
    }

    func testClassicSevenAndZeroHaveNoEffect() throws {
        var s = state(rules: .preset(.classic), hands: [
            [UnoCard(id: "r7", color: .red, rank: .seven), UnoCard(id: "a1", color: .blue, rank: .one)],
            [UnoCard(id: "b1", color: .green, rank: .one)],
        ])
        s = try UnoEngine.apply(.play(cardId: "r7", chosenColor: nil), from: a, to: s)
        XCTAssertEqual(s.players[0].hand.map(\.id), ["a1"])
    }

    func testJumpInTakesTurnFromJumper() throws {
        let rules = UnoRuleSet.custom(drawMode: .drawOne, stacking: false, sevenO: false, jumpIn: true)
        var s = state(rules: rules, hands: [
            [UnoCard(id: "a1", color: .blue, rank: .one)],
            [UnoCard(id: "b1", color: .green, rank: .one)],
            [UnoCard(id: "same", color: .red, rank: .five), UnoCard(id: "c2", color: .green, rank: .four)],
            [UnoCard(id: "d1", color: .green, rank: .two)],
        ])
        XCTAssertEqual(UnoEngine.legalActions(for: c, in: s), [.play(cardId: "same", chosenColor: nil)])
        s = try UnoEngine.apply(.play(cardId: "same", chosenColor: nil), from: c, to: s)
        XCTAssertEqual(s.discardTop?.id, "same")
        XCTAssertEqual(s.currentPlayerId, d)
    }

    func testJumpInOffRejectsOutOfTurnPlay() {
        let s = state(rules: .preset(.classic), hands: [
            [UnoCard(id: "a1", color: .blue, rank: .one)],
            [UnoCard(id: "same", color: .red, rank: .five)],
        ])
        XCTAssertThrowsError(try UnoEngine.apply(.play(cardId: "same", chosenColor: nil), from: b, to: s)) { error in
            XCTAssertEqual(error as? GameEngineError, .notPlayersTurn)
        }
    }

    func testCustomStackingToggleAllowsStacking() throws {
        let rules = UnoRuleSet.custom(drawMode: .drawOne, stacking: true, sevenO: false, jumpIn: false)
        var s = state(rules: rules, hands: [
            [UnoCard(id: "d2a", color: .red, rank: .drawTwo), UnoCard(id: "a1", color: .blue, rank: .one)],
            [UnoCard(id: "d2b", color: .green, rank: .drawTwo), UnoCard(id: "b1", color: .green, rank: .one)],
        ])
        s = try UnoEngine.apply(.play(cardId: "d2a", chosenColor: nil), from: a, to: s)
        s = try UnoEngine.apply(.play(cardId: "d2b", chosenColor: nil), from: b, to: s)
        XCTAssertEqual(s.pendingDrawCount, 4)
    }

    func testTeamsPairOppositeSeatsAndShareTheWin() throws {
        let seats = [a, b, c, d].enumerated().map { Seat(playerId: $1, displayName: $1.rawValue, seatIndex: $0) }
        let setup = UnoEngine.setup(players: seats, teams: nil, ruleSet: .preset(.teams), seed: 5)
        XCTAssertEqual(setup.teams, [[a, c], [b, d]])
        XCTAssertEqual(UnoEngine.publicView(setup).players.map(\.teamIndex), [0, 1, 0, 1])

        var s = state(rules: .preset(.teams), hands: [
            [UnoCard(id: "a1", color: .blue, rank: .one)],
            [],
            [UnoCard(id: "c1", color: .green, rank: .three)],
            [UnoCard(id: "last", color: .red, rank: .two)],
        ], current: 3, teams: [[a, c], [b, d]])
        s = try UnoEngine.apply(.play(cardId: "last", chosenColor: nil), from: d, to: s)
        XCTAssertEqual(Set(s.winnerIds), [b, d])
    }

    func testTeamsFirstPartnerOutSitsOutUntilPartnerFinishes() throws {
        var s = state(rules: .preset(.teams), hands: [
            [UnoCard(id: "last", color: .red, rank: .two)],
            [UnoCard(id: "b1", color: .red, rank: .one), UnoCard(id: "b2", color: .blue, rank: .one)],
            [UnoCard(id: "c1", color: .red, rank: .three)],
            [UnoCard(id: "d1", color: .green, rank: .four), UnoCard(id: "d2", color: .green, rank: .five)],
        ], teams: [[a, c], [b, d]])
        s = try UnoEngine.apply(.play(cardId: "last", chosenColor: nil), from: a, to: s)
        XCTAssertFalse(s.finished)
        XCTAssertEqual(s.currentPlayerId, b)

        // b draws, c plays its last card: a and c are both out, so their team wins.
        s = try UnoEngine.apply(.draw, from: b, to: s)
        XCTAssertEqual(s.currentPlayerId, c)
        s = try UnoEngine.apply(.play(cardId: "c1", chosenColor: nil), from: c, to: s)
        XCTAssertEqual(Set(s.winnerIds), [a, c])
    }

    func testTeamsTurnOrderSkipsPlayerWhoIsOut() throws {
        var s = state(rules: .preset(.teams), hands: [
            [],
            [UnoCard(id: "b1", color: .red, rank: .one), UnoCard(id: "b2", color: .blue, rank: .one)],
            [UnoCard(id: "c1", color: .yellow, rank: .three), UnoCard(id: "c2", color: .green, rank: .five)],
            [UnoCard(id: "d1", color: .red, rank: .four), UnoCard(id: "d2", color: .green, rank: .six)],
        ], current: 3, teams: [[a, c], [b, d]])
        s = try UnoEngine.apply(.play(cardId: "d1", chosenColor: nil), from: d, to: s)
        XCTAssertEqual(s.currentPlayerId, b)
    }

    func testTeamsPassOneCardPerTurnToPartner() throws {
        var s = state(rules: .preset(.teams), hands: [
            [UnoCard(id: "gift", color: .green, rank: .one), UnoCard(id: "keep", color: .blue, rank: .two)],
            [UnoCard(id: "b1", color: .green, rank: .one)],
            [UnoCard(id: "c1", color: .green, rank: .three)],
            [UnoCard(id: "d1", color: .green, rank: .four)],
        ], teams: [[a, c], [b, d]])
        XCTAssertTrue(UnoEngine.legalActions(for: a, in: s).contains(.passCard(cardId: "gift")))

        s = try UnoEngine.apply(.passCard(cardId: "gift"), from: a, to: s)
        XCTAssertEqual(s.players[2].hand.map(\.id), ["c1", "gift"])
        XCTAssertEqual(s.currentPlayerId, a)
        XCTAssertThrowsError(try UnoEngine.apply(.passCard(cardId: "keep"), from: a, to: s))

        XCTAssertEqual(UnoEngine.privateView(for: c, in: s).partnerHand?.map(\.id), ["keep"])

        s = try UnoEngine.apply(.draw, from: a, to: s)
        XCTAssertFalse(s.passedThisTurn)
        XCTAssertFalse(UnoEngine.legalActions(for: b, in: s).contains(.passCard(cardId: "b1")), "last card can't be passed")
    }

    func testClassicHasNoPartnerOrCardPassing() {
        let s = state(rules: .preset(.classic), hands: [
            [UnoCard(id: "a1", color: .blue, rank: .one), UnoCard(id: "a2", color: .blue, rank: .two)],
            [UnoCard(id: "b1", color: .green, rank: .one)],
        ])
        XCTAssertNil(UnoEngine.privateView(for: a, in: s).partnerHand)
        XCTAssertFalse(UnoEngine.legalActions(for: a, in: s).contains(where: {
            if case .passCard = $0 { return true }
            return false
        }))
    }

    func testLauncherDrawsZeroToEightAndEndsTurn() throws {
        var counts = Set<Int>()
        for seed in 1...200 {
            var s = state(rules: .preset(.attack), hands: [
                [UnoCard(id: "a1", color: .blue, rank: .one)],
                [UnoCard(id: "b1", color: .green, rank: .one)],
            ])
            s.seed = UInt64(seed)
            s.drawPile = (0..<20).map { UnoCard(id: "p\($0)", color: .yellow, rank: .two) }
            let before = s.players[0].hand.count
            let again = s
            s = try UnoEngine.apply(.draw, from: a, to: s)
            let launched = s.players[0].hand.count - before
            XCTAssertTrue((0...8).contains(launched))
            XCTAssertEqual(s.lastLaunch, UnoLaunch(playerId: a, count: launched, sequence: 1))
            XCTAssertEqual(UnoEngine.publicView(s).lastLaunch?.count, launched)
            XCTAssertEqual(s.currentPlayerId, b)
            XCTAssertEqual(try UnoEngine.apply(.draw, from: a, to: again), s, "same state, same launch")
            counts.insert(launched)
        }
        XCTAssertTrue(counts.contains(0))
        XCTAssertTrue(counts.contains(where: { $0 >= 6 }))
    }

    func testLauncherStillTakesPendingDrawPenaltyNormally() throws {
        var s = state(rules: .preset(.attack), hands: [
            [UnoCard(id: "a1", color: .blue, rank: .one)],
            [UnoCard(id: "b1", color: .green, rank: .one)],
        ])
        s.pendingDrawCount = 2
        s.drawPile = (0..<5).map { UnoCard(id: "p\($0)", color: .yellow, rank: .two) }
        s = try UnoEngine.apply(.draw, from: a, to: s)
        XCTAssertEqual(s.players[0].hand.count, 3)
        XCTAssertNil(s.lastLaunch)
    }

    func testExpressDeckAndHandSize() {
        let deck = UnoDeckFactory.expressDeck()
        XCTAssertEqual(deck.count, 56)
        XCTAssertEqual(Set(deck.map(\.id)).count, 56)
        XCTAssertEqual(deck.filter(\.rank.isAction).count, 28)

        let seats = [a, b, c].enumerated().map { Seat(playerId: $1, displayName: $1.rawValue, seatIndex: $0) }
        let s = UnoEngine.setup(players: seats, teams: nil, ruleSet: .preset(.express), seed: 3)
        XCTAssertTrue(s.players.allSatisfy { $0.hand.count == 5 })
        XCTAssertEqual(s.players.count * 5 + s.drawPile.count + s.discardPile.count, 56)
    }

    func testFirstTurnRotatesAroundTheTable() {
        let seats = [a, b, c].enumerated().map { Seat(playerId: $1, displayName: $1.rawValue, seatIndex: $0) }
        for seed: UInt64 in [1, 2, 3, 4, 5, 6, 7, 8] {
            let base = UnoEngine.setup(players: seats, teams: nil, ruleSet: .preset(.classic), seed: seed, firstTurn: 0)
            for round in 1...4 {
                let s = UnoEngine.setup(players: seats, teams: nil, ruleSet: .preset(.classic), seed: seed, firstTurn: round)
                XCTAssertEqual(s.currentPlayerIndex, (base.currentPlayerIndex + round) % 3, "seed \(seed) round \(round)")
            }
        }
    }

    func testTeamsFallBackToFreeForAllWithOddPlayers() {
        let seats = [a, b, c].enumerated().map { Seat(playerId: $1, displayName: $1.rawValue, seatIndex: $0) }
        let s = UnoEngine.setup(players: seats, teams: nil, ruleSet: .preset(.teams), seed: 5)
        XCTAssertTrue(s.teams.isEmpty)
    }

    func testPickerListsEveryBuiltPreset() {
        XCTAssertEqual(UnoPreset.selectable, [.classic, .flip, .noMercy, .attack, .teams, .sevenO, .express, .allWild, .flex, .custom])
    }

    func testJoinSeatsMemberAndHostTransfer() throws {
        var session = Session(hostId: a, members: [
            SessionMember(profile: PlayerProfile(playerId: a, displayName: "A"), seatIndex: 0),
        ])
        let joinEvents = session.join(SessionMember(profile: PlayerProfile(playerId: b, displayName: "B")))
        XCTAssertEqual(session.hostId, a)
        XCTAssertEqual(joinEvents, [.memberJoined(playerId: b, displayName: "B", seatIndex: 1, marker: SeatMarker.marker(forSeatIndex: 1))])

        XCTAssertTrue(session.join(SessionMember(profile: PlayerProfile(playerId: b, displayName: "B"))).isEmpty)

        session.join(SessionMember(profile: PlayerProfile(playerId: c, displayName: "C")))
        XCTAssertThrowsError(try session.transferHost(from: b, to: c))
        XCTAssertEqual(try session.transferHost(from: a, to: c), .hostTransferred(newHostId: c))
        XCTAssertEqual(session.hostId, c)
    }

    func testSessionActionEndGameAndTransfer() throws {
        var session = Session(
            hostId: a,
            members: [
                SessionMember(profile: PlayerProfile(playerId: a, displayName: "A"), seatIndex: 0),
                SessionMember(profile: PlayerProfile(playerId: b, displayName: "B"), seatIndex: 1),
            ],
            phase: .playing
        )
        XCTAssertThrowsError(try SessionActionApplier.apply(.endGame, from: b, to: &session))
        XCTAssertEqual(
            try SessionActionApplier.apply(.endGame, from: a, to: &session),
            [.gameEnded(byHostId: a)]
        )
        XCTAssertEqual(session.phase, .results)

        session.phase = .lobby
        XCTAssertThrowsError(try SessionActionApplier.apply(.endGame, from: a, to: &session))

        session.phase = .playing
        XCTAssertEqual(
            try SessionActionApplier.apply(.transferHost(to: b), from: a, to: &session),
            [.hostTransferred(newHostId: b)]
        )
        XCTAssertEqual(session.hostId, b)
    }

    func testSwapTargetRoundTripsThroughJSON() throws {
        let action = UnoAction.play(cardId: "r7", chosenColor: nil, swapWith: b)
        let data = try JSONEncoder().encode(action)
        XCTAssertEqual(try JSONDecoder().decode(UnoAction.self, from: data), action)
    }
}
