import XCTest
@testable import LoungeClient
import LoungeCore

final class ClientWireTests: XCTestCase {
    func testWebSocketURLUsesTheSessionPath() throws {
        let base = try XCTUnwrap(LoungeServerURL.httpBase(from: "http://127.0.0.1:8080"))
        let url = try XCTUnwrap(LoungeServerURL.webSocketURL(sessionId: SessionID(rawValue: "abc"), httpBase: base))
        XCTAssertEqual(url.absoluteString, "ws://127.0.0.1:8080/v1/sessions/abc/ws")

        let secure = try XCTUnwrap(LoungeServerURL.httpBase(from: "https://api.example.com"))
        let wss = try XCTUnwrap(LoungeServerURL.webSocketURL(sessionId: SessionID(rawValue: "abc"), httpBase: secure))
        XCTAssertEqual(wss.scheme, "wss")
        XCTAssertNil(LoungeServerURL.httpBase(from: "ftp://127.0.0.1"))
    }

    func testAppGroupKeysExcludeSecrets() {
        XCTAssertFalse(SharedTableStore.persistedKeys.contains("inviteToken"))
        XCTAssertFalse(SharedTableStore.persistedKeys.contains("playerSecret"))
        XCTAssertFalse(SharedTableStore.persistedKeys.contains("accessToken"))
        XCTAssertTrue(SharedTableStore.persistedKeys.contains("lastSessionId"))
    }

    func testSharedStoreRoundTripDoesNotUseTheSecretKeys() {
        let defaults = UserDefaults(suiteName: "LoungeClientTests.\(UUID().uuidString)")!
        let store = SharedTableStore(defaults: defaults)
        store.displayName = "Nova"
        store.lastSessionId = "sess"
        store.lastSeq = 4
        store.serverBaseURL = SharedTableStore.defaultServerBaseURL
        XCTAssertEqual(store.displayName, "Nova")
        XCTAssertEqual(store.lastSessionId, "sess")
        XCTAssertEqual(store.lastSeq, 4)
        let keys = Set(defaults.dictionaryRepresentation().keys)
        XCTAssertTrue(SharedTableStore.persistedKeys.isSubset(of: keys))
        XCTAssertFalse(keys.contains("inviteToken"))
        XCTAssertFalse(keys.contains("playerSecret"))
    }

    func testOlderSnapshotSeqIsIgnored() {
        XCTAssertTrue(SnapshotSeq.shouldApply(seq: 0, alreadyApplied: nil))
        XCTAssertTrue(SnapshotSeq.shouldApply(seq: 4, alreadyApplied: 4), "an equal seq is the current snapshot, not an older one")
        XCTAssertTrue(SnapshotSeq.shouldApply(seq: 5, alreadyApplied: 4))
        XCTAssertFalse(SnapshotSeq.shouldApply(seq: 3, alreadyApplied: 4))
    }

    func testReconnectBackoffGrowsThenCaps() {
        XCTAssertEqual(ReconnectBackoff.delaySeconds(attempt: 0, jitterUnit: 0), 1)
        XCTAssertEqual(ReconnectBackoff.delaySeconds(attempt: 1, jitterUnit: 0), 2)
        XCTAssertEqual(ReconnectBackoff.delaySeconds(attempt: 3, jitterUnit: 0), 8)
        XCTAssertEqual(ReconnectBackoff.delaySeconds(attempt: 10, jitterUnit: 0), ReconnectBackoff.capSeconds)
        XCTAssertEqual(ReconnectBackoff.delaySeconds(attempt: 0, jitterUnit: 1), 1.2, accuracy: 0.001)
        XCTAssertEqual(ReconnectBackoff.delaySeconds(attempt: -2, jitterUnit: 0), 1)
    }
}
