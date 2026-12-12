import XCTest
@testable import LoungeCore

final class FlipFlexTests: XCTestCase {
    private let a = PlayerID(rawValue: "a")
    private let b = PlayerID(rawValue: "b")
    private let c = PlayerID(rawValue: "c")

    private func state(
        rules: UnoRuleSet,
        hands: [[UnoCard]],
        top: UnoCard = UnoCard(id: "top", color: .red, rank: .five),
        drawPile: [UnoCard] = (0..<10).map { UnoCard(id: "p\($0)", color: .green, rank: .three) },
        charge: Int = 0
    ) -> UnoState {
        let ids = [a, b, c]
        var s = UnoState(
            ruleSet: rules,
            players: hands.enumerated().map { index, hand in
                UnoPlayerState(playerId: ids[index], displayName: ids[index].rawValue, seatIndex: index, marker: .coral, hand: hand)
            },
            drawPile: drawPile,
            discardPile: [top],
            currentPlayerIndex: 0,
            direction: 1,
            currentColor: top.color ?? .red,
            pendingDrawCount: 0,
            isDrawing: false,
            finished: false,
            winnerIds: [],
            seed: 1
        )
        s.players[0].flexCharge = charge
        return s
    }

    private func twoSided(_ id: String, _ color: UnoColor?, _ rank: UnoRank, dark: UnoColor?, _ darkRank: UnoRank) -> UnoCard {
        UnoCard(id: id, color: color, rank: rank, otherSide: UnoFace(color: dark, rank: darkRank))
    }

    // MARK: - Flip

    func testFlipDeckHasTwoFullSides() {
        let deck = UnoDeckFactory.flipDeck(pairingSeed: 7)
        XCTAssertEqual(deck.count, 112)
        XCTAssertEqual(Set(deck.map(\.id)).count, 112)
        XCTAssertTrue(deck.allSatisfy { $0.otherSide != nil })
        XCTAssertEqual(deck.filter { $0.rank == .drawOne }.count, 8)
        XCTAssertEqual(deck.filter { $0.rank == .wildDrawTwo }.count, 4)

        let dark = deck.map { $0.flipped() }
        XCTAssertEqual(dark.filter { $0.rank == .drawFive }.count, 8)
        XCTAssertEqual(dark.filter { $0.rank == .skipEveryone }.count, 8)
        XCTAssertEqual(dark.filter { $0.rank == .wildDrawColor }.count, 4)
        XCTAssertEqual(dark.filter { $0.rank == .flip }.count, 8)
        XCTAssertNotEqual(
            UnoDeckFactory.flipDeck(pairingSeed: 1).map(\.otherSide),
            UnoDeckFactory.flipDeck(pairingSeed: 2).map(\.otherSide),
            "pairing changes per game"
        )
    }

    func testFlipCardTurnsTheWholeTableOver() throws {
        let s = state(rules: .preset(.flip), hands: [
            [twoSided("flip", .red, .flip, dark: .blue, .four), twoSided("a2", .green, .two, dark: .yellow, .drawFive)],
            [twoSided("b1", .blue, .one, dark: .red, .skipEveryone)],
            [twoSided("c1", .yellow, .six, dark: .green, .nine)],
        ], top: twoSided("top", .red, .five, dark: .green, .one))

        let next = try UnoEngine.apply(.play(cardId: "flip", chosenColor: nil), from: a, to: s)
        XCTAssertTrue(next.darkSide)
        XCTAssertTrue(UnoEngine.publicView(next).darkSide)
        XCTAssertEqual(next.discardTop?.rank, .four)
        XCTAssertEqual(next.currentColor, .blue)
        XCTAssertEqual(next.players[0].hand.first?.rank, .drawFive)
        XCTAssertEqual(next.players[1].hand.first?.rank, .skipEveryone)
        XCTAssertEqual(next.currentPlayerId, b)

        let back = next.players[0].hand[0].flipped()
        XCTAssertEqual(back.rank, .two, "flipping twice returns the original face")
    }

    func testDarkSideDrawFiveAndWildDrawColor() throws {
        var s = state(rules: .preset(.flip), hands: [
            [UnoCard(id: "d5", color: .red, rank: .drawFive), UnoCard(id: "keep", color: .blue, rank: .one)],
            [UnoCard(id: "b1", color: .blue, rank: .one)],
            [UnoCard(id: "c1", color: .yellow, rank: .six)],
        ])
        s.darkSide = true
        let drew = try UnoEngine.apply(.play(cardId: "d5", chosenColor: nil), from: a, to: s)
        XCTAssertEqual(drew.pendingDrawCount, 5)

        s.players[0].hand[0] = UnoCard(id: "wdc", color: nil, rank: .wildDrawColor)
        s.drawPile = [
            UnoCard(id: "hit", color: .blue, rank: .two),
            UnoCard(id: "miss", color: .green, rank: .two),
        ]
        let spun = try UnoEngine.apply(.play(cardId: "wdc", chosenColor: .blue), from: a, to: s)
        XCTAssertEqual(spun.players[1].hand.map(\.id), ["b1", "miss", "hit"])
        XCTAssertEqual(spun.currentPlayerId, c)
    }

    func testFlipSetupDealsLightSideUp() {
        let seats = [a, b].enumerated().map { Seat(playerId: $1, displayName: $1.rawValue, seatIndex: $0) }
        let s = UnoEngine.setup(players: seats, teams: nil, ruleSet: .preset(.flip), seed: 3)
        XCTAssertFalse(s.darkSide)
        let all = s.players.flatMap(\.hand) + s.drawPile + s.discardPile
        XCTAssertEqual(all.count, 112)
        XCTAssertFalse(all.contains { [.drawFive, .wildDrawColor, .skipEveryone].contains($0.rank) })
    }

    // MARK: - Flex

    func testFlexMeterChargesPerPlayAndCaps() throws {
        var s = state(rules: .preset(.flex), hands: [
            [UnoCard(id: "r1", color: .red, rank: .one), UnoCard(id: "r2", color: .red, rank: .two)],
            [UnoCard(id: "b1", color: .red, rank: .three), UnoCard(id: "b2", color: .blue, rank: .four)],
        ], charge: 2)
        s = try UnoEngine.apply(.play(cardId: "r1", chosenColor: nil), from: a, to: s)
        XCTAssertEqual(s.players[0].flexCharge, 3)
        XCTAssertEqual(UnoEngine.publicView(s).players[0].flexCharge, 3)
        s = try UnoEngine.apply(.play(cardId: "b1", chosenColor: nil), from: b, to: s)
        s = try UnoEngine.apply(.play(cardId: "r2", chosenColor: nil), from: a, to: s)
        XCTAssertEqual(s.players[0].flexCharge, 3, "capped")
    }

    func testFlexPlayNeedsFullMeterAndActionCard() {
        let hands: [[UnoCard]] = [
            [UnoCard(id: "skip", color: .red, rank: .skip), UnoCard(id: "r1", color: .red, rank: .one)],
            [UnoCard(id: "b1", color: .blue, rank: .one)],
        ]
        let empty = state(rules: .preset(.flex), hands: hands, charge: 2)
        XCTAssertFalse(UnoEngine.legalActions(for: a, in: empty).contains(.flexPlay(cardId: "skip", chosenColor: nil)))

        let full = state(rules: .preset(.flex), hands: hands, charge: 3)
        let legal = UnoEngine.legalActions(for: a, in: full)
        XCTAssertTrue(legal.contains(.flexPlay(cardId: "skip", chosenColor: nil)))
        XCTAssertFalse(legal.contains(.flexPlay(cardId: "r1", chosenColor: nil)), "number cards don't flex")

        let classic = state(rules: .preset(.classic), hands: hands, charge: 3)
        XCTAssertFalse(UnoEngine.legalActions(for: a, in: classic).contains(.flexPlay(cardId: "skip", chosenColor: nil)))
    }

    func testFlexedSkipKeepsTheTurnAndEmptiesMeter() throws {
        let s = state(rules: .preset(.flex), hands: [
            [UnoCard(id: "skip", color: .red, rank: .skip), UnoCard(id: "r1", color: .red, rank: .one)],
            [UnoCard(id: "b1", color: .blue, rank: .one)],
            [UnoCard(id: "c1", color: .blue, rank: .two)],
        ], charge: 3)
        let next = try UnoEngine.apply(.flexPlay(cardId: "skip", chosenColor: nil), from: a, to: s)
        XCTAssertEqual(next.currentPlayerId, a)
        XCTAssertEqual(next.players[0].flexCharge, 0)
    }

    func testFlexedDrawTwoHitsEveryoneElse() throws {
        let s = state(rules: .preset(.flex), hands: [
            [UnoCard(id: "d2", color: .red, rank: .drawTwo), UnoCard(id: "r1", color: .red, rank: .one)],
            [UnoCard(id: "b1", color: .blue, rank: .one)],
            [UnoCard(id: "c1", color: .blue, rank: .two)],
        ], charge: 3)
        let next = try UnoEngine.apply(.flexPlay(cardId: "d2", chosenColor: nil), from: a, to: s)
        XCTAssertEqual(next.players[1].hand.count, 3)
        XCTAssertEqual(next.players[2].hand.count, 3)
        XCTAssertEqual(next.pendingDrawCount, 0)
        XCTAssertEqual(next.currentPlayerId, b)
    }

    func testFlexedReverseAndWildAlsoSkip() throws {
        let hands: [[UnoCard]] = [
            [
                UnoCard(id: "rev", color: .red, rank: .reverse),
                UnoCard(id: "w", color: nil, rank: .wild),
                UnoCard(id: "r1", color: .red, rank: .one),
            ],
            [UnoCard(id: "b1", color: .blue, rank: .one)],
            [UnoCard(id: "c1", color: .blue, rank: .two)],
        ]
        let s = state(rules: .preset(.flex), hands: hands, charge: 3)

        let reversed = try UnoEngine.apply(.flexPlay(cardId: "rev", chosenColor: nil), from: a, to: s)
        XCTAssertEqual(reversed.direction, -1)
        XCTAssertEqual(reversed.currentPlayerId, b, "reverse goes to c, who is skipped")

        let wild = try UnoEngine.apply(.flexPlay(cardId: "w", chosenColor: .green), from: a, to: s)
        XCTAssertEqual(wild.currentColor, .green)
        XCTAssertEqual(wild.currentPlayerId, c)
    }

    func testFlexPlayRoundTripsThroughJSON() throws {
        let action = UnoAction.flexPlay(cardId: "w", chosenColor: .blue)
        XCTAssertEqual(try JSONDecoder().decode(UnoAction.self, from: JSONEncoder().encode(action)), action)
    }
}
