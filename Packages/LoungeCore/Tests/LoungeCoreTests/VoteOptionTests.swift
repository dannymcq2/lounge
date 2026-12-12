import XCTest
@testable import LoungeCore

final class VoteOptionTests: XCTestCase {
    func testUnoOnlyVoteOffersTwoDifferentPresets() {
        var rng = SplitMix64(seed: 1)
        for _ in 0..<200 {
            let pair = VoteOption.randomPair(games: [.uno], playerCount: 3, using: &rng)
            XCTAssertEqual(pair.count, 2)
            XCTAssertNotEqual(pair[0], pair[1])
            XCTAssertTrue(pair.allSatisfy { $0.game == .uno && $0.preset != nil })
            XCTAssertFalse(pair.contains { $0.preset == .custom })
            XCTAssertFalse(pair.contains { $0.preset == .teams }, "teams needs 4 or 6 players")
        }
    }

    func testTeamsIsVotableWithFourPlayers() {
        XCTAssertTrue(UnoPreset.votable(playerCount: 4).contains(.teams))
        XCTAssertFalse(UnoPreset.votable(playerCount: 5).contains(.teams))
        XCTAssertFalse(UnoPreset.votable(playerCount: 4).contains(.custom))
    }

    func testVoteStateRoundTripsThroughJSON() throws {
        let classic = VoteOption(game: .uno, preset: .classic)
        let noMercy = VoteOption(game: .uno, preset: .noMercy)
        let state = VoteState(
            options: [classic, noMercy],
            votes: [PlayerID(rawValue: "p1"): noMercy],
            endsAt: Date(timeIntervalSince1970: 100),
            result: noMercy
        )
        let decoded = try JSONDecoder().decode(VoteState.self, from: JSONEncoder().encode(state))
        XCTAssertEqual(decoded, state)
    }
}
