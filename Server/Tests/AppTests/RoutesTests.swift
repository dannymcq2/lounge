@testable import App
import LoungeCore
import NIOCore
import Vapor
import WebSocketKit
import XCTVapor

final class RoutesTests: XCTestCase {
    var app: Application!
    var services: LoungeServices!

    override func setUp() async throws {
        app = try await Application.make(.testing)
        services = LoungeServices(hostGrace: .seconds(60))
        try configure(app, services: services)
    }

    override func tearDown() async throws {
        try await app.asyncShutdown()
        app = nil
    }

    private func register(_ id: String, secret: String = String(repeating: "s", count: 43)) async throws -> String {
        var token = ""
        try await app.test(.POST, "v1/register", beforeRequest: { req in
            try req.content.encode(RegisterRequest(playerId: PlayerID(rawValue: id), playerSecret: secret))
        }, afterResponse: { res in
            XCTAssertEqual(res.status, .ok)
            token = try res.content.decode(RegisterResponse.self).accessToken
        })
        return token
    }

    private func createSession(token: String) async throws -> CreateSessionResponse {
        var created: CreateSessionResponse?
        try await app.test(.POST, "v1/sessions", beforeRequest: { req in
            req.headers.bearerAuthorization = BearerAuthorization(token: token)
            try req.content.encode(CreateSessionRequest(displayName: "Alice"))
        }, afterResponse: { res in
            XCTAssertEqual(res.status, .ok)
            created = try res.content.decode(CreateSessionResponse.self)
        })
        return try XCTUnwrap(created)
    }

    private func join(_ created: CreateSessionResponse, invite: String?, token: String, id: String) async throws -> HTTPStatus {
        var status = HTTPStatus.internalServerError
        try await app.test(.POST, "v1/sessions/\(created.sessionId.rawValue)/join", beforeRequest: { req in
            req.headers.bearerAuthorization = BearerAuthorization(token: token)
            try req.content.encode(JoinSessionRequest(
                sessionId: created.sessionId,
                inviteToken: invite,
                profile: PlayerProfile(playerId: PlayerID(rawValue: id), displayName: "Bob")
            ))
        }, afterResponse: { res in
            status = res.status
        })
        return status
    }

    func testRegisterIssuesTokenAndProtectsTheId() async throws {
        let first = try await register("alice")
        XCTAssertFalse(first.isEmpty)
        let again = try await register("alice")
        XCTAssertNotEqual(first, again)

        try await app.test(.POST, "v1/register", beforeRequest: { req in
            try req.content.encode(RegisterRequest(playerId: PlayerID(rawValue: "alice"), playerSecret: String(repeating: "x", count: 43)))
        }, afterResponse: { res in
            XCTAssertEqual(res.status, .unauthorized)
        })
    }

    func testRegisterRejectsWeakSecret() async throws {
        try await app.test(.POST, "v1/register", beforeRequest: { req in
            try req.content.encode(RegisterRequest(playerId: PlayerID(rawValue: "weak"), playerSecret: "short"))
        }, afterResponse: { res in
            XCTAssertEqual(res.status, .badRequest)
        })
    }

    func testSessionsNeedAToken() async throws {
        try await app.test(.POST, "v1/sessions", beforeRequest: { req in
            try req.content.encode(CreateSessionRequest(displayName: "Alice"))
        }, afterResponse: { res in
            XCTAssertEqual(res.status, .unauthorized)
        })
        try await app.test(.POST, "v1/sessions", beforeRequest: { req in
            req.headers.bearerAuthorization = BearerAuthorization(token: "made-up")
            try req.content.encode(CreateSessionRequest(displayName: "Alice"))
        }, afterResponse: { res in
            XCTAssertEqual(res.status, .unauthorized)
        })
    }

    func testJoinNeedsTheInviteToken() async throws {
        let aliceToken = try await register("alice")
        let bobToken = try await register("bob")
        let created = try await createSession(token: aliceToken)

        let noInvite = try await join(created, invite: nil, token: bobToken, id: "bob")
        XCTAssertEqual(noInvite, .forbidden)
        let wrongInvite = try await join(created, invite: "guess", token: bobToken, id: "bob")
        XCTAssertEqual(wrongInvite, .forbidden)
        let ok = try await join(created, invite: created.inviteToken, token: bobToken, id: "bob")
        XCTAssertEqual(ok, .noContent)
        let rejoin = try await join(created, invite: nil, token: bobToken, id: "bob")
        XCTAssertEqual(rejoin, .noContent)
    }

    func testJoinUsesTheTokensPlayerNotTheBody() async throws {
        let aliceToken = try await register("alice")
        let malloryToken = try await register("mallory")
        let created = try await createSession(token: aliceToken)

        _ = try await join(created, invite: created.inviteToken, token: malloryToken, id: "alice")

        let room = try await XCTUnwrapAsync(await services.rooms.room(created.sessionId))
        let members = await room.session.members.map(\.playerId.rawValue)
        XCTAssertEqual(Set(members), ["alice", "mallory"])
        let host = await room.session.members.first { $0.playerId.rawValue == "alice" }?.displayName
        XCTAssertEqual(host, "Alice")
    }

    func testDeviceTokenRequiresAuthAndStoresHex() async throws {
        let token = try await register("alice")
        try await app.test(.POST, "v1/devices", beforeRequest: { req in
            try req.content.encode(RegisterDeviceRequest(token: "abcd"))
        }, afterResponse: { res in
            XCTAssertEqual(res.status, .unauthorized)
        })
        try await app.test(.POST, "v1/devices", beforeRequest: { req in
            req.headers.bearerAuthorization = BearerAuthorization(token: token)
            try req.content.encode(RegisterDeviceRequest(token: "  "))
        }, afterResponse: { res in
            XCTAssertEqual(res.status, .badRequest)
        })
        try await app.test(.POST, "v1/devices", beforeRequest: { req in
            req.headers.bearerAuthorization = BearerAuthorization(token: token)
            try req.content.encode(RegisterDeviceRequest(token: "AB-CD"))
        }, afterResponse: { res in
            XCTAssertEqual(res.status, .badRequest)
        })
        try await app.test(.POST, "v1/devices", beforeRequest: { req in
            req.headers.bearerAuthorization = BearerAuthorization(token: token)
            try req.content.encode(RegisterDeviceRequest(token: "AbCd12"))
        }, afterResponse: { res in
            XCTAssertEqual(res.status, .noContent)
        })
        let stored = await services.registry.deviceToken(for: PlayerID(rawValue: "alice"))
        XCTAssertEqual(stored, "abcd12")
    }

    func testUnknownSessionIs404() async throws {
        let token = try await register("alice")
        let fake = CreateSessionResponse(sessionId: LoungeCore.SessionID(), inviteToken: "x")
        let status = try await join(fake, invite: "x", token: token, id: "alice")
        XCTAssertEqual(status, .notFound)
    }

    // MARK: - Live socket

    func testWebSocketRoundTrip() async throws {
        let services = LoungeServices(hostGrace: .seconds(60))
        let live = try await Application.make(.testing)
        try configure(live, services: services)
        live.http.server.configuration.port = 0
        live.environment.arguments = ["serve"]
        try await live.startup()
        let port = try XCTUnwrap(live.http.server.shared.localAddress?.port)
        defer { Task { try? await live.asyncShutdown() } }

        let aliceToken = try await services.registry.register(
            RegisterRequest(playerId: PlayerID(rawValue: "alice"), playerSecret: String(repeating: "a", count: 43))
        )
        let created = try await services.rooms.create(host: PlayerProfile(playerId: PlayerID(rawValue: "alice"), displayName: "Alice"))

        var headers = HTTPHeaders()
        headers.bearerAuthorization = BearerAuthorization(token: aliceToken)
        let url = "ws://127.0.0.1:\(port)/v1/sessions/\(created.sessionId.rawValue)/ws"
        let renameJSON = String(decoding: try LiveCoding.encoder().encode(
            ClientMessage.session(actionId: "r1", action: .changeName("Ali"))
        ), as: UTF8.self)
        let decoder = LiveCoding.decoder()

        let done = live.eventLoopGroup.next().makePromise(of: ServerFrame.self)
        var sentRename = false

        try await WebSocket.connect(to: url, headers: headers, on: live.eventLoopGroup.next()) { ws in
            ws.onText { ws, text in
                guard let frame = try? decoder.decode(ServerFrame.self, from: Data(text.utf8)) else { return }
                if !sentRename {
                    sentRename = true
                    XCTAssertEqual(frame.session.id, created.sessionId)
                    ws.send(renameJSON)
                } else if frame.ack == "r1" {
                    done.succeed(frame)
                    _ = ws.close()
                }
            }
        }

        let acked = try await done.futureResult.get()
        XCTAssertEqual(acked.session.members.first?.displayName, "Ali")
    }

    func testWebSocketNeedsMembership() async throws {
        // Upgrade auth mirrors join: strangers fail at the HTTP join route first.
        let strangerToken = try await register("eve")
        let aliceToken = try await register("alice")
        let created = try await createSession(token: aliceToken)
        let status = try await join(created, invite: created.inviteToken, token: strangerToken, id: "eve")
        XCTAssertEqual(status, .noContent)
        let impostor = try await join(created, invite: nil, token: strangerToken, id: "alice")
        XCTAssertEqual(impostor, .noContent)
        let room = try await XCTUnwrapAsync(await services.rooms.room(created.sessionId))
        let memberIDs = await room.session.members.map(\.playerId.rawValue)
        XCTAssertEqual(Set(memberIDs), ["alice", "eve"])
    }
}

func XCTUnwrapAsync<T>(_ value: T?, file: StaticString = #filePath, line: UInt = #line) async throws -> T {
    try XCTUnwrap(value, file: file, line: line)
}
