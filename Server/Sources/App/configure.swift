import LoungeCore
import Vapor

extension RegisterRequest: @retroactive Content {}
extension RegisterResponse: @retroactive Content {}
extension CreateSessionRequest: @retroactive Content {}
extension CreateSessionResponse: @retroactive Content {}
extension JoinSessionRequest: @retroactive Content {}

public struct LoungeServices: Sendable {
    let registry: PlayerRegistry
    let rooms: RoomStore

    public init(hostGrace: Duration = .seconds(120)) {
        registry = PlayerRegistry()
        rooms = RoomStore(hostGrace: hostGrace)
    }
}

public func configure(_ app: Application, services: LoungeServices? = nil) throws {
    let graceSeconds = Environment.get("LOUNGE_HOST_GRACE_SECONDS").flatMap(Int.init) ?? 120
    let services = services ?? LoungeServices(hostGrace: .seconds(graceSeconds))
    if let port = Environment.get("PORT").flatMap(Int.init) {
        app.http.server.configuration.port = port
    }
    app.http.server.configuration.hostname = Environment.get("HOST") ?? "0.0.0.0"
    try routes(app, services: services)
}
