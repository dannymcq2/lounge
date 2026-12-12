import XCTest
@testable import LoungeCore

final class SeedSecrecyTests: XCTestCase {
    func testSeedAbsentFromEncodedClientViews() throws {
        let seed: UInt64 = 0xFEED_FACE_CAFE_BABE
        let seats = (0..<3).map {
            Seat(playerId: PlayerID(rawValue: "s\($0)"), displayName: "S\($0)", seatIndex: $0)
        }
        let state = UnoEngine.setup(
            players: seats,
            teams: nil,
            ruleSet: .preset(.classic),
            seed: seed
        )

        let pub = UnoEngine.publicView(state)
        let priv = UnoEngine.privateView(for: seats[0].playerId, in: state)
        let envelope = ClientEnvelope(seq: 1, publicView: pub, privateView: priv)

        let encoder = JSONEncoder()
        let blobs = try [
            encoder.encode(pub),
            encoder.encode(priv),
            encoder.encode(envelope),
        ]

        let seedString = String(seed)
        let seedHex = String(seed, radix: 16)
        for data in blobs {
            let text = String(decoding: data, as: UTF8.self)
            XCTAssertFalse(text.contains(seedString), "seed decimal leaked into client encoding")
            XCTAssertFalse(text.lowercased().contains(seedHex.lowercased()), "seed hex leaked")
            XCTAssertFalse(text.contains("\"seed\""), "seed key must not appear in client views")
        }

        // Authoritative state may contain seed server-side.
        let stateData = try encoder.encode(state)
        let stateText = String(decoding: stateData, as: UTF8.self)
        XCTAssertTrue(stateText.contains("seed") || stateText.contains(seedString))
    }
}
