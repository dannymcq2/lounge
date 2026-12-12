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
}
