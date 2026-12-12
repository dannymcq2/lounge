import Foundation
import LoungeCore

/// Something that can deliver a frame to one connected player. A socket in production, a recorder in tests.
protocol FrameSink: AnyObject, Sendable {
    func send(_ frame: ServerFrame) async
}

/// Wraps `RoomCore` with live connections, presence, and the host grace period.
actor Room {
    private var core: RoomCore
    private var sinks: [PlayerID: [ObjectIdentifier: any FrameSink]] = [:]
    private var hostGraceTask: Task<Void, Never>?
    private let hostGrace: Duration

    init(core: RoomCore, hostGrace: Duration) {
        self.core = core
        self.hostGrace = hostGrace
    }

    var sessionId: SessionID { core.session.id }
    var session: Session { core.session }

    func checkInvite(_ token: String) -> Bool {
        Secrets.constantTimeEqual(token, core.inviteToken)
    }

    func isMember(_ player: PlayerID) -> Bool {
        core.isMember(player)
    }

    func join(_ profile: PlayerProfile) async throws {
        await deliver(try core.join(profile))
    }

    /// A player's socket opened: send them the current snapshot, then tell everyone they're here.
    func connect(_ player: PlayerID, sink: any FrameSink) async {
        sinks[player, default: [:]][ObjectIdentifier(sink)] = sink
        await sink.send(core.frame(for: player))
        await deliver(core.setConnected(player, true))
        if player == core.session.hostId {
            hostGraceTask?.cancel()
            hostGraceTask = nil
        }
    }

    func disconnect(_ player: PlayerID, sink: any FrameSink) async {
        sinks[player]?[ObjectIdentifier(sink)] = nil
        guard sinks[player]?.isEmpty ?? true else { return }
        sinks[player] = nil
        await deliver(core.setConnected(player, false))
        if player == core.session.hostId {
            scheduleHostTransfer()
        }
    }

    func handle(_ message: ClientMessage, from player: PlayerID) async {
        await deliver(core.handle(message, from: player))
    }

    private func scheduleHostTransfer() {
        hostGraceTask?.cancel()
        let grace = hostGrace
        hostGraceTask = Task { [weak self] in
            try? await Task.sleep(for: grace)
            guard !Task.isCancelled else { return }
            await self?.transferHostIfAway()
        }
    }

    private func transferHostIfAway() async {
        hostGraceTask = nil
        await deliver(core.transferHostIfAway())
    }

    private func deliver(_ outbound: [RoomCore.Outbound]) async {
        for item in outbound {
            for sink in (sinks[item.to] ?? [:]).values {
                await sink.send(item.frame)
            }
        }
    }
}

/// All live sessions. In memory for now: a restart ends every session.
actor RoomStore {
    private var rooms: [SessionID: Room] = [:]
    private let hostGrace: Duration

    init(hostGrace: Duration) {
        self.hostGrace = hostGrace
    }

    func create(host: PlayerProfile) throws -> CreateSessionResponse {
        var host = host
        host.displayName = try DisplayName.validatedOrThrow(host.displayName)
        let invite = Secrets.token(bytes: 16)
        let core = RoomCore(host: host, inviteToken: invite, makeSeed: Secrets.seed)
        let room = Room(core: core, hostGrace: hostGrace)
        let id = core.session.id
        rooms[id] = room
        return CreateSessionResponse(sessionId: id, inviteToken: invite)
    }

    func room(_ id: SessionID) -> Room? {
        rooms[id]
    }
}
