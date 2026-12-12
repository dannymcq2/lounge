import XCTest
@testable import LoungeCore

final class UnoEngineTests: XCTestCase {
    private func seats(_ n: Int = 3) -> [Seat] {
        (0..<n).map {
            Seat(playerId: PlayerID(rawValue: "u\($0)"), displayName: "U\($0)", seatIndex: $0)
        }
    }

    func testTurnOrderAdvances() throws {
        var state = UnoEngine.setup(
            players: seats(3),
            teams: nil,
            ruleSet: .preset(.classic, drawMode: .drawOne),
            seed: 1001
        )
        // Avoid pending draw from starter if present.
        if state.pendingDrawCount > 0 {
            let pid = state.currentPlayerId!
            state = try UnoEngine.apply(.draw, from: pid, to: state)
        }
        let first = state.currentPlayerId!
        let legal = UnoEngine.legalActions(for: first, in: state)
        if let play = legal.first(where: {
            if case .play = $0 { return true }
            return false
        }) {
            let before = state.currentPlayerIndex
            state = try UnoEngine.apply(play, from: first, to: state)
            if !state.finished {
                XCTAssertNotEqual(state.currentPlayerIndex, before)
            }
        } else {
            state = try UnoEngine.apply(.draw, from: first, to: state)
            XCTAssertNotEqual(state.currentPlayerId, first)
        }
    }

    func testSkipReverseDrawTwoAndWild() throws {
        // Construct a minimal controlled state.
        let p0 = PlayerID(rawValue: "a")
        let p1 = PlayerID(rawValue: "b")
        let p2 = PlayerID(rawValue: "c")
        var state = UnoState(
            ruleSet: .preset(.classic),
            players: [
                UnoPlayerState(playerId: p0, displayName: "A", seatIndex: 0, marker: .coral, hand: [
                    UnoCard(id: "skip", color: .red, rank: .skip),
                    UnoCard(id: "rev", color: .red, rank: .reverse),
                    UnoCard(id: "d2", color: .red, rank: .drawTwo),
                    UnoCard(id: "wild", color: nil, rank: .wild),
                    UnoCard(id: "n1", color: .blue, rank: .one),
                ]),
                UnoPlayerState(playerId: p1, displayName: "B", seatIndex: 1, marker: .teal, hand: [
                    UnoCard(id: "b1", color: .green, rank: .two),
                ]),
                UnoPlayerState(playerId: p2, displayName: "C", seatIndex: 2, marker: .gold, hand: [
                    UnoCard(id: "c1", color: .green, rank: .three),
                ]),
            ],
            drawPile: [
                UnoCard(id: "deck1", color: .yellow, rank: .four),
                UnoCard(id: "deck2", color: .yellow, rank: .five),
                UnoCard(id: "deck3", color: .yellow, rank: .six),
                UnoCard(id: "deck4", color: .yellow, rank: .seven),
            ],
            discardPile: [UnoCard(id: "top", color: .red, rank: .three)],
            currentPlayerIndex: 0,
            direction: 1,
            currentColor: .red,
            pendingDrawCount: 0,
            isDrawing: false,
            finished: false,
            winnerIds: [],
            seed: 1
        )

        // Skip: A plays skip → C's turn (B skipped).
        state = try UnoEngine.apply(.play(cardId: "skip", chosenColor: nil), from: p0, to: state)
        XCTAssertEqual(state.currentPlayerId, p2)

        // Let C draw to pass turn back toward testing reverse from a red top… rebuild for reverse.
        state.currentPlayerIndex = 0
        state.currentColor = .red
        state.discardPile = [UnoCard(id: "top2", color: .red, rank: .five)]
        state = try UnoEngine.apply(.play(cardId: "rev", chosenColor: nil), from: p0, to: state)
        XCTAssertEqual(state.direction, -1)

        // Draw two from a fresh controlled state.
        state.currentPlayerIndex = 0
        state.direction = 1
        state.currentColor = .red
        state.discardPile = [UnoCard(id: "top3", color: .red, rank: .six)]
        state.pendingDrawCount = 0
        state = try UnoEngine.apply(.play(cardId: "d2", chosenColor: nil), from: p0, to: state)
        XCTAssertEqual(state.pendingDrawCount, 2)
        XCTAssertEqual(state.currentPlayerId, p1)
        let handBefore = state.players[1].hand.count
        state = try UnoEngine.apply(.draw, from: p1, to: state)
        XCTAssertEqual(state.players[1].hand.count, handBefore + 2)
        XCTAssertEqual(state.pendingDrawCount, 0)

        // Wild sets color.
        state.currentPlayerIndex = 0
        state.currentColor = .red
        state.discardPile.append(UnoCard(id: "top4", color: .red, rank: .seven))
        state = try UnoEngine.apply(.play(cardId: "wild", chosenColor: .blue), from: p0, to: state)
        XCTAssertEqual(state.currentColor, .blue)
    }

    func testDrawModeDrawOneEndsTurn() throws {
        let p0 = PlayerID(rawValue: "d0")
        let p1 = PlayerID(rawValue: "d1")
        var state = UnoState(
            ruleSet: UnoRuleSet(preset: .classic, drawMode: .drawOne),
            players: [
                UnoPlayerState(playerId: p0, displayName: "A", seatIndex: 0, marker: .coral, hand: [
                    UnoCard(id: "no", color: .blue, rank: .one),
                ]),
                UnoPlayerState(playerId: p1, displayName: "B", seatIndex: 1, marker: .teal, hand: [
                    UnoCard(id: "b", color: .red, rank: .two),
                ]),
            ],
            drawPile: [UnoCard(id: "g", color: .green, rank: .three)],
            discardPile: [UnoCard(id: "top", color: .red, rank: .nine)],
            currentPlayerIndex: 0,
            direction: 1,
            currentColor: .red,
            pendingDrawCount: 0,
            isDrawing: false,
            finished: false,
            winnerIds: [],
            seed: 2
        )
        state = try UnoEngine.apply(.draw, from: p0, to: state)
        XCTAssertEqual(state.currentPlayerId, p1)
        XCTAssertEqual(state.players[0].hand.count, 2)
        XCTAssertFalse(state.isDrawing)
    }

    func testDrawUntilMatchPlayForcesPlay() throws {
        let p0 = PlayerID(rawValue: "m0")
        let p1 = PlayerID(rawValue: "m1")
        var state = UnoState(
            ruleSet: UnoRuleSet(preset: .classic, drawMode: .drawUntilMatchPlay),
            players: [
                UnoPlayerState(playerId: p0, displayName: "A", seatIndex: 0, marker: .coral, hand: [
                    UnoCard(id: "no", color: .blue, rank: .one),
                ]),
                UnoPlayerState(playerId: p1, displayName: "B", seatIndex: 1, marker: .teal, hand: [
                    UnoCard(id: "b", color: .yellow, rank: .two),
                ]),
            ],
            drawPile: [
                UnoCard(id: "match", color: .red, rank: .four), // drawn last (popLast)
            ].reversed() + [
                UnoCard(id: "miss", color: .green, rank: .five),
            ],
            discardPile: [UnoCard(id: "top", color: .red, rank: .nine)],
            currentPlayerIndex: 0,
            direction: 1,
            currentColor: .red,
            pendingDrawCount: 0,
            isDrawing: false,
            finished: false,
            winnerIds: [],
            seed: 3
        )
        // drawPile popLast: ensure order — last element drawn first.
        state.drawPile = [
            UnoCard(id: "match", color: .red, rank: .four),
            UnoCard(id: "miss", color: .green, rank: .five),
        ]
        // popLast draws "miss" first, then "match".
        state = try UnoEngine.apply(.draw, from: p0, to: state)
        XCTAssertEqual(state.discardTop?.id, "match")
        XCTAssertFalse(state.players[0].hand.contains(where: { $0.id == "match" }))
        XCTAssertEqual(state.currentPlayerId, p1)
    }

    func testDrawUntilMatchOptionalAllowsStop() throws {
        let p0 = PlayerID(rawValue: "o0")
        let p1 = PlayerID(rawValue: "o1")
        var state = UnoState(
            ruleSet: UnoRuleSet(preset: .classic, drawMode: .drawUntilMatchOptional),
            players: [
                UnoPlayerState(playerId: p0, displayName: "A", seatIndex: 0, marker: .coral, hand: [
                    UnoCard(id: "no", color: .blue, rank: .one),
                ]),
                UnoPlayerState(playerId: p1, displayName: "B", seatIndex: 1, marker: .teal, hand: [
                    UnoCard(id: "b", color: .yellow, rank: .two),
                ]),
            ],
            drawPile: [UnoCard(id: "match", color: .red, rank: .four)],
            discardPile: [UnoCard(id: "top", color: .red, rank: .nine)],
            currentPlayerIndex: 0,
            direction: 1,
            currentColor: .red,
            pendingDrawCount: 0,
            isDrawing: false,
            finished: false,
            winnerIds: [],
            seed: 4
        )
        state = try UnoEngine.apply(.draw, from: p0, to: state)
        XCTAssertTrue(state.isDrawing)
        XCTAssertEqual(state.currentPlayerId, p0)
        let legal = UnoEngine.legalActions(for: p0, in: state)
        XCTAssertTrue(legal.contains(.stopDrawing))
        state = try UnoEngine.apply(.stopDrawing, from: p0, to: state)
        XCTAssertEqual(state.currentPlayerId, p1)
        XCTAssertFalse(state.isDrawing)
    }

    func testWinDetection() throws {
        let p0 = PlayerID(rawValue: "w0")
        let p1 = PlayerID(rawValue: "w1")
        var state = UnoState(
            ruleSet: .preset(.classic),
            players: [
                UnoPlayerState(playerId: p0, displayName: "A", seatIndex: 0, marker: .coral, hand: [
                    UnoCard(id: "last", color: .red, rank: .two),
                ]),
                UnoPlayerState(playerId: p1, displayName: "B", seatIndex: 1, marker: .teal, hand: [
                    UnoCard(id: "b", color: .green, rank: .three),
                    UnoCard(id: "b2", color: .green, rank: .four),
                ]),
            ],
            drawPile: [],
            discardPile: [UnoCard(id: "top", color: .red, rank: .nine)],
            currentPlayerIndex: 0,
            direction: 1,
            currentColor: .red,
            pendingDrawCount: 0,
            isDrawing: false,
            finished: false,
            winnerIds: [],
            seed: 5
        )
        state = try UnoEngine.apply(.play(cardId: "last", chosenColor: nil), from: p0, to: state)
        XCTAssertTrue(UnoEngine.isFinished(state))
        XCTAssertEqual(UnoEngine.winners(state), [p0])
    }

    func testOutOfTurnRejected() {
        let state = UnoEngine.setup(
            players: seats(2),
            teams: nil,
            ruleSet: .preset(.classic),
            seed: 8
        )
        let other = state.players.first(where: { $0.playerId != state.currentPlayerId })!.playerId
        XCTAssertThrowsError(try UnoEngine.apply(.draw, from: other, to: state)) { error in
            XCTAssertEqual(error as? GameEngineError, .notPlayersTurn)
        }
    }
}
