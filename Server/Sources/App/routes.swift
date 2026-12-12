import LoungeCore
import Vapor

func routes(_ app: Application, services: LoungeServices) throws {
    let registry = services.registry
    let rooms = services.rooms

    app.get("health") { _ in "ok" }

    let v1 = app.grouped("v1")

    v1.post("register") { req async throws -> RegisterResponse in
        let body = try req.content.decode(RegisterRequest.self)
        do {
            return RegisterResponse(accessToken: try await registry.register(body))
        } catch RegistryError.wrongSecret {
            throw Abort(.unauthorized)
        } catch RegistryError.weakSecret {
            throw Abort(.badRequest, reason: "playerSecret must be at least 32 bytes")
        }
    }

    v1.post("sessions") { req async throws -> CreateSessionResponse in
        let player = try await authenticatedPlayer(req, registry: registry)
        let body = try req.content.decode(CreateSessionRequest.self)
        do {
            return try await rooms.create(host: PlayerProfile(playerId: player, displayName: body.displayName))
        } catch let error as DisplayName.ValidationError {
            throw Abort(.badRequest, reason: RoomCore.describe(error))
        }
    }

    v1.post("sessions", ":id", "join") { req async throws -> HTTPStatus in
        let player = try await authenticatedPlayer(req, registry: registry)
        let room = try await room(req, rooms: rooms)
        let body = try req.content.decode(JoinSessionRequest.self)
        guard body.sessionId == (await room.sessionId) else { throw Abort(.badRequest) }
        // Members can rejoin without the invite; newcomers need it.
        if !(await room.isMember(player)) {
            guard let invite = body.inviteToken, await room.checkInvite(invite) else { throw Abort(.forbidden) }
        }
        var profile = body.profile
        profile.playerId = player
        do {
            try await room.join(profile)
        } catch {
            throw Abort(.badRequest, reason: RoomCore.describe(error))
        }
        return .noContent
    }

    v1.post("devices") { req async throws -> HTTPStatus in
        let player = try await authenticatedPlayer(req, registry: registry)
        let body = try req.content.decode(RegisterDeviceRequest.self)
        let token = body.token.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !token.isEmpty, token.count <= 200, token.allSatisfy(\.isHexDigit) else {
            throw Abort(.badRequest, reason: "Device token must be hex.")
        }
        await registry.setDeviceToken(token, for: player)
        return .noContent
    }

    v1.webSocket("sessions", ":id", "ws", shouldUpgrade: { req in
        let player = try await authenticatedPlayer(req, registry: registry)
        guard await (try room(req, rooms: rooms)).isMember(player) else { throw Abort(.forbidden) }
        return [:]
    }) { req, ws async in
        guard let player = try? await authenticatedPlayer(req, registry: registry),
              let room = try? await room(req, rooms: rooms) else {
            try? await ws.close(code: .policyViolation)
            return
        }
        // Ping every 15s. WebSocketKit closes the socket if that ping is still unanswered
        // when the next one is due, so a dead client is already dropped.
        ws.pingInterval = .seconds(15)
        let sink = SocketSink(ws)
        let decoder = LiveCoding.decoder()

        ws.onText { _, text async in
            guard let message = try? decoder.decode(ClientMessage.self, from: Data(text.utf8)) else { return }
            await room.handle(message, from: player)
        }
        ws.onClose.whenComplete { _ in
            Task { await room.disconnect(player, sink: sink) }
        }
        await room.connect(player, sink: sink)
    }
}

private func authenticatedPlayer(_ req: Request, registry: PlayerRegistry) async throws -> PlayerID {
    guard let token = req.headers.bearerAuthorization?.token,
          let player = await registry.player(forToken: token) else {
        throw Abort(.unauthorized)
    }
    return player
}

private func room(_ req: Request, rooms: RoomStore) async throws -> Room {
    guard let id = req.parameters.get("id"), let room = await rooms.room(LoungeCore.SessionID(rawValue: id)) else {
        throw Abort(.notFound)
    }
    return room
}

final class SocketSink: FrameSink, @unchecked Sendable {
    private let ws: WebSocket
    private let encoder = LiveCoding.encoder()

    init(_ ws: WebSocket) {
        self.ws = ws
    }

    func send(_ frame: ServerFrame) async {
        guard let data = try? encoder.encode(frame), let text = String(data: data, encoding: .utf8) else { return }
        try? await ws.send(text)
    }
}
