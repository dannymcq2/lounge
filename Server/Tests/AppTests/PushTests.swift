import Crypto
@testable import App
import LoungeCore
import XCTest

final class PushTests: XCTestCase {
    func testPushSkippedWhenConnectedAndSentWhenTheSocketIsClosed() {
        let alice = PlayerID(rawValue: "alice")
        let bob = PlayerID(rawValue: "bob")
        XCTAssertNil(TurnPushPolicy.recipient(
            phase: .playing,
            previousTurn: alice,
            currentTurn: bob,
            connected: [alice, bob]
        ))
        XCTAssertEqual(
            TurnPushPolicy.recipient(
                phase: .playing,
                previousTurn: alice,
                currentTurn: bob,
                connected: [alice]
            ),
            bob
        )
        XCTAssertNil(TurnPushPolicy.recipient(
            phase: .playing,
            previousTurn: bob,
            currentTurn: bob,
            connected: []
        ))
        XCTAssertNil(TurnPushPolicy.recipient(
            phase: .lobby,
            previousTurn: nil,
            currentTurn: bob,
            connected: []
        ))
    }

    func testPushPayloadHasNoCardIDs() throws {
        let alice = PlayerProfile(playerId: PlayerID(rawValue: "alice"), displayName: "Alice")
        let bob = PlayerProfile(playerId: PlayerID(rawValue: "bob"), displayName: "Bob")
        var core = RoomCore(host: alice, inviteToken: "invite", makeSeed: { 42 })
        _ = try core.join(bob)
        _ = core.handle(.session(actionId: "start", action: .startMatch(ruleSet: UnoRuleSet())), from: alice.playerId)

        let aliceCards = try XCTUnwrap(core.frame(for: alice.playerId).game).privateView.hand.map(\.id)
        let bobCards = try XCTUnwrap(core.frame(for: bob.playerId).game).privateView.hand.map(\.id)
        XCTAssertFalse(aliceCards.isEmpty)
        XCTAssertFalse(bobCards.isEmpty)

        let data = try YourTurnPayload.data(sessionId: core.session.id)
        let text = String(decoding: data, as: UTF8.self)
        let object = try XCTUnwrap(JSONSerialization.jsonObject(with: data) as? [String: Any])
        XCTAssertEqual(Set(object.keys), ["aps", "sessionId"])
        let aps = try XCTUnwrap(object["aps"] as? [String: Any])
        XCTAssertEqual(Set(aps.keys), ["alert", "sound"])
        XCTAssertEqual(aps["alert"] as? String, "Your turn")
        XCTAssertFalse(text.contains("\"seed\""))
        XCTAssertFalse(text.contains("hand"))
        XCTAssertFalse(text.contains("drawPile"))
        for id in aliceCards + bobCards {
            XCTAssertFalse(text.contains(id), "payload includes card id \(id)")
        }
    }

    func testAbsentAPNSCredentialsDoNotReadAKeyFile() {
        let creds = APNSConfig.load(environment: { _ in nil }, readFile: { path in
            XCTFail("read \(path)")
            return ""
        })
        XCTAssertNil(creds)

        let partial = APNSConfig.load(environment: { key in
            key == "APNS_KEY_ID" ? "ABC123" : nil
        }, readFile: { path in
            XCTFail("read \(path)")
            return ""
        })
        XCTAssertNil(partial)
    }

    func testEphemeralKeySignsAJWT() throws {
        let key = P256.Signing.PrivateKey()
        let credentials = APNSCredentials(
            keyID: "KEYID123",
            teamID: "TEAMID123",
            bundleID: "com.dannymchugh.Lounge",
            pem: key.pemRepresentation,
            sandbox: true
        )
        let issued = Date(timeIntervalSince1970: 1_700_000_000)
        let token = try APNSJWT.token(credentials: credentials, issuedAt: issued)
        let parts = token.split(separator: ".")
        XCTAssertEqual(parts.count, 3)
        let signingInput = Data((parts[0] + "." + parts[1]).utf8)
        let raw = try Self.base64urlDecode(String(parts[2]))
        let signature = try P256.Signing.ECDSASignature(rawRepresentation: raw)
        XCTAssertTrue(key.publicKey.isValidSignature(signature, for: signingInput))

        let header = try JSONSerialization.jsonObject(with: try Self.base64urlDecode(String(parts[0]))) as? [String: String]
        XCTAssertEqual(header?["alg"], "ES256")
        XCTAssertEqual(header?["kid"], "KEYID123")
    }

    private static func base64urlDecode(_ string: String) throws -> Data {
        var padded = string.replacingOccurrences(of: "-", with: "+").replacingOccurrences(of: "_", with: "/")
        while padded.count % 4 != 0 { padded.append("=") }
        return try XCTUnwrap(Data(base64Encoded: padded))
    }
}
