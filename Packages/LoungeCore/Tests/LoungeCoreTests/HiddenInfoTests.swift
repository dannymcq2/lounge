import XCTest
@testable import LoungeCore

final class HiddenInfoTests: XCTestCase {
    func testPrivateViewsAreDisjoint() throws {
        let seats = (0..<4).map {
            Seat(playerId: PlayerID(rawValue: "h\($0)"), displayName: "H\($0)", seatIndex: $0)
        }
        let state = UnoEngine.setup(
            players: seats,
            teams: nil,
            ruleSet: .preset(.classic),
            seed: 99
        )

        let a = UnoEngine.privateView(for: seats[0].playerId, in: state)
        let b = UnoEngine.privateView(for: seats[1].playerId, in: state)
        let aIDs = Set(a.hand.map(\.id))
        let bIDs = Set(b.hand.map(\.id))
        XCTAssertTrue(aIDs.isDisjoint(with: bIDs))

        let encoder = JSONEncoder()
        let aJSON = String(decoding: try encoder.encode(a), as: UTF8.self)
        for id in bIDs {
            XCTAssertFalse(aJSON.contains(id), "B card \(id) leaked into A private encoding")
        }
    }

    func testPublicViewHasNoHands() throws {
        let seats = (0..<3).map {
            Seat(playerId: PlayerID(rawValue: "p\($0)"), displayName: "P\($0)", seatIndex: $0)
        }
        let state = UnoEngine.setup(
            players: seats,
            teams: nil,
            ruleSet: .preset(.classic),
            seed: 7
        )
        let pub = UnoEngine.publicView(state)
        let encoder = JSONEncoder()
        let json = String(decoding: try encoder.encode(pub), as: UTF8.self)

        for player in state.players {
            for card in player.hand {
                XCTAssertFalse(json.contains(card.id), "hand card \(card.id) leaked into public view")
            }
        }
        XCTAssertFalse(json.contains("\"hand\""))
        for player in pub.players {
            XCTAssertEqual(player.handCount, 7)
        }
    }

    func testInvitePayloadAllowlist() {
        let items = InvitePayload.makeQueryItems(
            sessionId: SessionID(rawValue: "abc"),
            inviteToken: "tok"
        )
        XCTAssertTrue(InvitePayload.validate(queryKeys: items.map(\.name)))
        XCTAssertFalse(InvitePayload.validate(queryKeys: ["sessionId", "hand"]))
    }
}
