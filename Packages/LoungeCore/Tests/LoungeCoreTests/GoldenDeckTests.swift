import XCTest
@testable import LoungeCore

final class GoldenDeckTests: XCTestCase {
    func testFixedSeedProducesFixedDeckOrder() {
        let seed: UInt64 = 0xDEAD_BEEF_CAFE_BABE
        let first = SeededShuffle.shuffled(UnoDeckFactory.standardDeck(), seed: seed)
        let second = SeededShuffle.shuffled(UnoDeckFactory.standardDeck(), seed: seed)
        XCTAssertEqual(first.map(\.id), second.map(\.id))
        // Golden checksum of full order — locks SplitMix64 + Fisher–Yates across platforms.
        let joined = first.map(\.id).joined(separator: ",")
        var hash: UInt64 = 0xcbf29ce484222325
        for byte in joined.utf8 {
            hash ^= UInt64(byte)
            hash = hash &* 0x100000001b3
        }
        XCTAssertEqual(hash, 0xb006_6654_daa2_67e2)
        XCTAssertEqual(first.count, 108)
    }

    func testDifferentSeedsDiffer() {
        let a = SeededShuffle.shuffled(UnoDeckFactory.standardDeck(), seed: 1).map(\.id)
        let b = SeededShuffle.shuffled(UnoDeckFactory.standardDeck(), seed: 2).map(\.id)
        XCTAssertNotEqual(a, b)
    }

    func testSetupIsDeterministicForSeed() {
        let seats = makeSeats(count: 3)
        let rules = UnoRuleSet.preset(.classic)
        let seed: UInt64 = 42
        let a = UnoEngine.setup(players: seats, teams: nil, ruleSet: rules, seed: seed)
        let b = UnoEngine.setup(players: seats, teams: nil, ruleSet: rules, seed: seed)
        XCTAssertEqual(a.players.map { $0.hand.map(\.id) }, b.players.map { $0.hand.map(\.id) })
        XCTAssertEqual(a.discardTop?.id, b.discardTop?.id)
        XCTAssertEqual(a.drawPile.map(\.id), b.drawPile.map(\.id))
    }
}

private func makeSeats(count: Int) -> [Seat] {
    (0..<count).map { i in
        Seat(
            playerId: PlayerID(rawValue: "p\(i)"),
            displayName: "Player \(i)",
            seatIndex: i
        )
    }
}
