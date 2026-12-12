import LoungeCore
import Vapor

extension RegisterRequest: @retroactive Content {}
extension RegisterResponse: @retroactive Content {}
extension CreateSessionRequest: @retroactive Content {}
extension CreateSessionResponse: @retroactive Content {}
extension JoinSessionRequest: @retroactive Content {}
extension RegisterDeviceRequest: @retroactive Content {}

public struct LoungeServices: Sendable {
    let registry: PlayerRegistry
    let rooms: RoomStore

    public init(hostGrace: Duration = .seconds(120)) {
        self.init(registry: PlayerRegistry(), rooms: RoomStore(hostGrace: hostGrace))
    }

    init(registry: PlayerRegistry, rooms: RoomStore) {
        self.registry = registry
        self.rooms = rooms
    }
}

public func configure(_ app: Application, services: LoungeServices? = nil) throws {
    let graceSeconds = Environment.get("LOUNGE_HOST_GRACE_SECONDS").flatMap(Int.init) ?? 120
    let services = services ?? productionServices(app, hostGrace: .seconds(graceSeconds))
    if let port = Environment.get("PORT").flatMap(Int.init) {
        app.http.server.configuration.port = port
    }
    app.http.server.configuration.hostname = Environment.get("HOST") ?? "0.0.0.0"
    try routes(app, services: services)
}

private func productionServices(_ app: Application, hostGrace: Duration) -> LoungeServices {
    let registry = PlayerRegistry()
    let credentials = APNSConfig.load(environment: { Environment.get($0) })
    if credentials == nil {
        app.logger.notice("APNs credentials are not set; your-turn pushes will be skipped. Set APNS_KEY_ID, APNS_TEAM_ID, APNS_BUNDLE_ID, and APNS_KEY or APNS_KEY_PATH.")
    }
    let push = APNSTurnPush(http: app.client, logger: app.logger, registry: registry, credentials: credentials)
    return LoungeServices(registry: registry, rooms: RoomStore(hostGrace: hostGrace, push: push))
}
