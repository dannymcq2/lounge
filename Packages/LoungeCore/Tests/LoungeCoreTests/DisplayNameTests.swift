import XCTest
@testable import LoungeCore

final class DisplayNameTests: XCTestCase {
    func testTrimAndAccept() throws {
        XCTAssertEqual(try DisplayName.validatedOrThrow("  Neo  "), "Neo")
    }

    func testRejectEmpty() {
        XCTAssertEqual(DisplayName.validate("   "), .failure(.empty))
        XCTAssertEqual(DisplayName.validate(""), .failure(.empty))
    }

    func testRejectTooLong() {
        let long = String(repeating: "a", count: 21)
        XCTAssertEqual(DisplayName.validate(long), .failure(.tooLong(max: 20)))
        XCTAssertEqual(DisplayName.validate(String(repeating: "b", count: 20)), .success(String(repeating: "b", count: 20)))
    }

    func testDefaultNamesWithinLimit() {
        for seed in UInt64(0)..<50 {
            let name = DefaultDisplayNames.random(seed: seed)
            XCTAssertFalse(name.isEmpty)
            XCTAssertLessThanOrEqual(name.count, DisplayName.maxLength)
            XCTAssertNotNil(try? DisplayName.validatedOrThrow(name))
        }
    }

    func testDisplayNameChangeEventDoesNotAffectPlayerIdOrTrophies() throws {
        let id = PlayerID(rawValue: "stable")
        var session = Session(
            hostId: id,
            members: [
                SessionMember(
                    profile: PlayerProfile(
                        playerId: id,
                        displayName: "Old",
                        trophies: TrophyStats(totalWins: 3, winsByGame: [.uno: 3])
                    ),
                    seatIndex: 0,
                    marker: .coral
                ),
            ]
        )
        let event = try DisplayNameChange.apply(to: &session, playerId: id, rawName: "  New Name ")
        XCTAssertEqual(session.members[0].displayName, "New Name")
        XCTAssertEqual(session.members[0].playerId, id)
        XCTAssertEqual(session.members[0].profile.trophies.totalWins, 3)
        XCTAssertEqual(event, .displayNameChanged(playerId: id, displayName: "New Name"))
    }

    func testDuplicateNamesAllowedWithDistinctMarkers() {
        let a = Seat(playerId: PlayerID(rawValue: "1"), displayName: "Sam", seatIndex: 0)
        let b = Seat(playerId: PlayerID(rawValue: "2"), displayName: "Sam", seatIndex: 1)
        XCTAssertEqual(a.displayName, b.displayName)
        XCTAssertNotEqual(a.marker, b.marker)
        XCTAssertNotEqual(a.playerId, b.playerId)
    }

    func testTrophiesKeyOffPlayerIdNotName() {
        var bag = PlayerTrophies(playerId: PlayerID(rawValue: "x"))
        bag.stats.recordWin(game: .uno)
        bag.stats.recordWin(game: .uno)
        XCTAssertEqual(bag.stats.totalWins, 2)
        XCTAssertEqual(bag.stats.wins(for: .uno), 2)
    }
}
