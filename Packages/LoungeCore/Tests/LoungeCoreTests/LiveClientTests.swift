import XCTest
@testable import LoungeCore

final class LiveClientTests: XCTestCase {
    func testGeneratedSecretIsAtLeast32Bytes() {
        let secret = PlayerSecret.generate()
        XCTAssertTrue(PlayerSecret.meetsMinimumLength(secret))
        XCTAssertEqual(PlayerSecret.decodedByteCount(secret), PlayerSecret.generatedByteCount)
        XCTAssertGreaterThanOrEqual(PlayerSecret.generatedByteCount, 32)
        XCTAssertFalse(PlayerSecret.meetsMinimumLength(String(repeating: "a", count: 31)))
        XCTAssertTrue(PlayerSecret.meetsMinimumLength(String(repeating: "a", count: 32)))
    }

    func testClientMessageRoundTrip() throws {
        let messages: [ClientMessage] = [
            .uno(actionId: "play-1", action: .play(cardId: "red-5", chosenColor: .red, swapWith: PlayerID(rawValue: "p2"))),
            .uno(actionId: "draw-1", action: .draw),
            .session(actionId: "start-1", action: .startMatch(ruleSet: .preset(.classic))),
            .session(actionId: "name-1", action: .changeName("Nova")),
        ]
        let encoder = LiveCoding.encoder()
        let decoder = LiveCoding.decoder()
        for message in messages {
            let data = try encoder.encode(message)
            let json = String(decoding: data, as: UTF8.self)
            XCTAssertFalse(json.contains("seed"))
            XCTAssertEqual(try decoder.decode(ClientMessage.self, from: data), message)
            let object = try XCTUnwrap(JSONSerialization.jsonObject(with: data) as? [String: Any])
            XCTAssertEqual(object["actionId"] as? String, message.actionId)
            XCTAssertNotNil(object["type"] as? String)
        }
    }

    func testInvitePayloadIsSessionAndTokenOnly() throws {
        let sessionId = SessionID(rawValue: "sess-1")
        let url = InvitePayload.joinURL(sessionId: sessionId, inviteToken: "tok_en")
        let items = try XCTUnwrap(URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems)
        XCTAssertEqual(Set(items.map(\.name)), ["sessionId", "inviteToken"])
        XCTAssertTrue(InvitePayload.validate(queryKeys: items.map(\.name)))

        let parsed = try XCTUnwrap(InvitePayload.parse(url))
        XCTAssertEqual(parsed.sessionId, sessionId)
        XCTAssertEqual(parsed.inviteToken, "tok_en")

        let member = InvitePayload.memberURL(sessionId: sessionId)
        let memberItems = try XCTUnwrap(URLComponents(url: member, resolvingAgainstBaseURL: false)?.queryItems)
        XCTAssertEqual(memberItems.map(\.name), ["sessionId"])
        XCTAssertNil(InvitePayload.parse(member)?.inviteToken)

        XCTAssertNil(InvitePayload.parse(URL(string: "lounge://join?sessionId=sess-1&hand=red-5")!))
        XCTAssertNil(InvitePayload.parse(URL(string: "https://example.com/?sessionId=sess-1&inviteToken=tok")!))
    }
}
