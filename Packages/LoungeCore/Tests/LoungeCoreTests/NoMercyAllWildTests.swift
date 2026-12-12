import XCTest
@testable import LoungeCore

final class NoMercyAllWildTests: XCTestCase {
    private let a = PlayerID(rawValue: "a")
    private let b = PlayerID(rawValue: "b")
    private let c = PlayerID(rawValue: "c")

    private func state(
        rules: UnoRuleSet,
        hands: [[UnoCard]],
        top: UnoCard = UnoCard(id: "top", color: .red, rank: .five),
        drawPile: [UnoCard] = [UnoCard(id: "deck", color: .blue, rank: .nine)],
        pending: Int = 0
    ) -> UnoState {
        let ids = [a, b, c]
        return UnoState(
            ruleSet: rules,
            players: hands.enumerated().map { index, hand in
                UnoPlayerState(playerId: ids[index], displayName: ids[index].rawValue, seatIndex: index, marker: .coral, hand: hand)
            },
            drawPile: drawPile,
            discardPile: [top],
            currentPlayerIndex: 0,
            direction: 1,
            currentColor: top.color ?? .red,
            pendingDrawCount: pending,
            isDrawing: false,
            finished: false,
            winnerIds: [],
            seed: 1
        )
    }

    private func filler(_ count: Int, color: UnoColor = .yellow) -> [UnoCard] {
        (0..<count).map { UnoCard(id: "f\(color.rawValue)\($0)", color: color, rank: .two) }
    }

    // MARK: - No Mercy

    func testNoMercyDeckComposition() {
        let deck = UnoDeckFactory.noMercyDeck()
        XCTAssertEqual(deck.count, 168)
        XCTAssertEqual(Set(deck.map(\.id)).count, 168)
        XCTAssertEqual(deck.filter { $0.rank == .wildDrawTen }.count, 4)
        XCTAssertEqual(deck.filter { $0.rank == .wildColorRoulette }.count, 8)
        XCTAssertEqual(deck.filter { $0.rank == .discardAll }.count, 12)

        let rules = UnoRuleSet.preset(.noMercy)
        XCTAssertTrue(rules.sevenO)
        XCTAssertEqual(rules.mercyLimit, 25)
        XCTAssertEqual(rules.drawMode, .drawUntilMatchPlay)
    }

    func testStackAnyDrawOfEqualOrHigherValue() throws {
        let s = state(rules: .preset(.noMercy), hands: [
            [
                UnoCard(id: "d2", color: .blue, rank: .drawTwo),
                UnoCard(id: "d4", color: .green, rank: .drawFour),
                UnoCard(id: "w6", color: nil, rank: .wildDrawSix),
                UnoCard(id: "n5", color: .red, rank: .five),
            ],
            [UnoCard(id: "b1", color: .green, rank: .one)],
        ], top: UnoCard(id: "top", color: .red, rank: .drawFour), pending: 4)

        let stackable = Set(UnoEngine.legalActions(for: a, in: s).compactMap { action -> String? in
            if case .play(let id, _, _) = action { return id }
            return nil
        })
        XCTAssertEqual(stackable, ["d4", "w6"], "a +2 can't go on a +4; a red 5 can't stack")

        let next = try UnoEngine.apply(.play(cardId: "w6", chosenColor: .green), from: a, to: s)
        XCTAssertEqual(next.pendingDrawCount, 10)
        XCTAssertEqual(next.currentPlayerId, b)
    }

    func testWildReverseDrawFourHitsThePreviousPlayer() throws {
        let s = state(rules: .preset(.noMercy), hands: [
            [UnoCard(id: "wr4", color: nil, rank: .wildReverseDrawFour), UnoCard(id: "keep", color: .blue, rank: .one)],
            [UnoCard(id: "b1", color: .green, rank: .one)],
            [UnoCard(id: "c1", color: .green, rank: .two)],
        ])
        let next = try UnoEngine.apply(.play(cardId: "wr4", chosenColor: .blue), from: a, to: s)
        XCTAssertEqual(next.direction, -1)
        XCTAssertEqual(next.pendingDrawCount, 4)
        XCTAssertEqual(next.currentPlayerId, c)
    }

    func testSkipEveryoneKeepsTheTurn() throws {
        let s = state(rules: .preset(.noMercy), hands: [
            [UnoCard(id: "se", color: .red, rank: .skipEveryone), UnoCard(id: "keep", color: .blue, rank: .one)],
            [UnoCard(id: "b1", color: .green, rank: .one)],
            [UnoCard(id: "c1", color: .green, rank: .two)],
        ])
        let next = try UnoEngine.apply(.play(cardId: "se", chosenColor: nil), from: a, to: s)
        XCTAssertEqual(next.currentPlayerId, a)
    }

    func testDiscardAllDropsEveryCardOfThatColor() throws {
        let s = state(rules: .preset(.noMercy), hands: [
            [
                UnoCard(id: "da", color: .red, rank: .discardAll),
                UnoCard(id: "r1", color: .red, rank: .one),
                UnoCard(id: "r8", color: .red, rank: .eight),
                UnoCard(id: "keep", color: .blue, rank: .one),
            ],
            [UnoCard(id: "b1", color: .green, rank: .one)],
        ])
        let next = try UnoEngine.apply(.play(cardId: "da", chosenColor: nil), from: a, to: s)
        XCTAssertEqual(next.players[0].hand.map(\.id), ["keep"])
        XCTAssertEqual(next.discardTop?.id, "da")
        XCTAssertEqual(next.discardPile.count, 4)
    }

    func testDiscardAllCanWinTheRound() throws {
        let s = state(rules: .preset(.noMercy), hands: [
            [UnoCard(id: "da", color: .red, rank: .discardAll), UnoCard(id: "r1", color: .red, rank: .one)],
            [UnoCard(id: "b1", color: .green, rank: .one)],
        ])
        let next = try UnoEngine.apply(.play(cardId: "da", chosenColor: nil), from: a, to: s)
        XCTAssertEqual(next.winnerIds, [a])
    }

    func testColorRouletteFlipsUntilCalledColorAndSkipsVictim() throws {
        // popLast draws from the end: green, yellow, then blue (the called color).
        let s = state(rules: .preset(.noMercy), hands: [
            [UnoCard(id: "cr", color: nil, rank: .wildColorRoulette), UnoCard(id: "keep", color: .blue, rank: .one)],
            [UnoCard(id: "b1", color: .green, rank: .one)],
            [UnoCard(id: "c1", color: .green, rank: .two)],
        ], drawPile: [
            UnoCard(id: "under", color: .red, rank: .three),
            UnoCard(id: "blue", color: .blue, rank: .four),
            UnoCard(id: "yellow", color: .yellow, rank: .four),
            UnoCard(id: "green", color: .green, rank: .four),
        ])
        let next = try UnoEngine.apply(.play(cardId: "cr", chosenColor: .blue), from: a, to: s)
        XCTAssertEqual(next.players[1].hand.map(\.id), ["b1", "green", "yellow", "blue"])
        XCTAssertEqual(next.lastRoulette, UnoLaunch(playerId: b, count: 3, sequence: 1))
        XCTAssertEqual(next.currentPlayerId, c)
    }

    func testMercyRuleKnocksOutAtTwentyFiveAndSkipsThem() throws {
        let s = state(rules: .preset(.noMercy), hands: [
            [UnoCard(id: "d2", color: .red, rank: .drawTwo), UnoCard(id: "keep", color: .blue, rank: .one)],
            filler(23),
            [UnoCard(id: "c1", color: .green, rank: .two)],
        ], drawPile: filler(10, color: .green))
        var next = try UnoEngine.apply(.play(cardId: "d2", chosenColor: nil), from: a, to: s)
        XCTAssertEqual(next.currentPlayerId, b)
        next = try UnoEngine.apply(.draw, from: b, to: next)

        XCTAssertTrue(next.players[1].knockedOut)
        XCTAssertTrue(next.players[1].hand.isEmpty)
        XCTAssertEqual(next.drawPile.count, 8 + 25, "knocked-out hand goes under the draw pile")
        XCTAssertEqual(next.currentPlayerId, c)
        XCTAssertTrue(UnoEngine.publicView(next).players[1].knockedOut)
        XCTAssertFalse(next.finished)
    }

    func testLastPlayerStandingWins() throws {
        let s = state(rules: .preset(.noMercy), hands: [
            [UnoCard(id: "d2", color: .red, rank: .drawTwo), UnoCard(id: "keep", color: .blue, rank: .one)],
            filler(24),
        ], drawPile: filler(10, color: .green))
        var next = try UnoEngine.apply(.play(cardId: "d2", chosenColor: nil), from: a, to: s)
        next = try UnoEngine.apply(.draw, from: b, to: next)
        XCTAssertTrue(next.finished)
        XCTAssertEqual(next.winnerIds, [a])
    }

    func testClassicHasNoMercyLimit() throws {
        let s = state(rules: .preset(.classic), hands: [
            [UnoCard(id: "d2", color: .red, rank: .drawTwo), UnoCard(id: "keep", color: .blue, rank: .one)],
            filler(30),
        ], drawPile: filler(10, color: .green))
        var next = try UnoEngine.apply(.play(cardId: "d2", chosenColor: nil), from: a, to: s)
        next = try UnoEngine.apply(.draw, from: b, to: next)
        XCTAssertFalse(next.players[1].knockedOut)
        XCTAssertEqual(next.players[1].hand.count, 32)
    }

    func testNoMercySetupDealsAndStarts() {
        let seats = [a, b, c].enumerated().map { Seat(playerId: $1, displayName: $1.rawValue, seatIndex: $0) }
        let s = UnoEngine.setup(players: seats, teams: nil, ruleSet: .preset(.noMercy), seed: 9)
        XCTAssertTrue(s.players.allSatisfy { $0.hand.count == 7 })
        XCTAssertFalse(s.discardTop?.isWild ?? true)
        XCTAssertEqual(s.players.count * 7 + s.drawPile.count + s.discardPile.count, 168)
    }

    // MARK: - All Wild

    func testAllWildDeckIsColorless() {
        let deck = UnoDeckFactory.allWildDeck()
        XCTAssertEqual(deck.count, 80)
        XCTAssertTrue(deck.allSatisfy { $0.isWild && $0.color == nil })
        XCTAssertFalse(UnoRuleSet.preset(.allWild).usesColors)
    }

    func testAllWildPlaysNeedNoColor() throws {
        let s = state(rules: .preset(.allWild), hands: [
            [UnoCard(id: "w", color: nil, rank: .wild), UnoCard(id: "keep", color: nil, rank: .wildSkip)],
            [UnoCard(id: "b1", color: nil, rank: .wild)],
        ], top: UnoCard(id: "top", color: nil, rank: .wildDrawTwo))
        let legal = UnoEngine.legalActions(for: a, in: s)
        XCTAssertTrue(legal.contains(.play(cardId: "w", chosenColor: nil)))
        XCTAssertFalse(legal.contains(.play(cardId: "w", chosenColor: .red)))
        XCTAssertFalse(UnoEngine.publicView(s).usesColors)

        let next = try UnoEngine.apply(.play(cardId: "w", chosenColor: nil), from: a, to: s)
        XCTAssertEqual(next.currentPlayerId, b)
    }

    func testWildSkipReverseAndDrawTwo() throws {
        let hands: [[UnoCard]] = [
            [
                UnoCard(id: "ws", color: nil, rank: .wildSkip),
                UnoCard(id: "wr", color: nil, rank: .wildReverse),
                UnoCard(id: "w2", color: nil, rank: .wildDrawTwo),
            ],
            [UnoCard(id: "b1", color: nil, rank: .wild)],
            [UnoCard(id: "c1", color: nil, rank: .wild)],
        ]
        let s = state(rules: .preset(.allWild), hands: hands, top: UnoCard(id: "top", color: nil, rank: .wild))

        XCTAssertEqual(try UnoEngine.apply(.play(cardId: "ws", chosenColor: nil), from: a, to: s).currentPlayerId, c)

        let reversed = try UnoEngine.apply(.play(cardId: "wr", chosenColor: nil), from: a, to: s)
        XCTAssertEqual(reversed.direction, -1)
        XCTAssertEqual(reversed.currentPlayerId, c)

        let drew = try UnoEngine.apply(.play(cardId: "w2", chosenColor: nil), from: a, to: s)
        XCTAssertEqual(drew.pendingDrawCount, 2)
        XCTAssertEqual(drew.currentPlayerId, b)
    }

    func testWildSwapTradesHandsWithChosenPlayer() throws {
        let s = state(rules: .preset(.allWild), hands: [
            [UnoCard(id: "swap", color: nil, rank: .wildSwap), UnoCard(id: "a1", color: nil, rank: .wild), UnoCard(id: "a2", color: nil, rank: .wild)],
            [UnoCard(id: "b1", color: nil, rank: .wild)],
            [UnoCard(id: "c1", color: nil, rank: .wild)],
        ], top: UnoCard(id: "top", color: nil, rank: .wild))
        XCTAssertTrue(UnoEngine.needsSwapTarget(s.players[0].hand[0], playerIndex: 0, in: s))
        XCTAssertThrowsError(try UnoEngine.apply(.play(cardId: "swap", chosenColor: nil), from: a, to: s))

        let next = try UnoEngine.apply(.play(cardId: "swap", chosenColor: nil, swapWith: c), from: a, to: s)
        XCTAssertEqual(next.players[0].hand.map(\.id), ["c1"])
        XCTAssertEqual(next.players[2].hand.map(\.id), ["a1", "a2"])
    }

    func testAllWildSetupStartsOnAnyCard() {
        let seats = [a, b].enumerated().map { Seat(playerId: $1, displayName: $1.rawValue, seatIndex: $0) }
        let s = UnoEngine.setup(players: seats, teams: nil, ruleSet: .preset(.allWild), seed: 4)
        XCTAssertEqual(s.discardPile.count, 1)
        XCTAssertEqual(s.pendingDrawCount, 0)
    }
}
