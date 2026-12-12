import Foundation
import LoungeCore
import Observation

/// Live table. Renders `ServerFrame` snapshots and sends actions. It does not run the rules or pick seeds.
@MainActor
@Observable
public final class OnlineTableModel {
    public var displayName: String
    public var serverBaseURL: String
    public var selectedPreset: UnoPreset = .classic
    public var selectedDrawMode: UnoDrawMode = .drawOne
    public var customStacking = false
    public var customSevenO = false
    public var customJumpIn = false

    public private(set) var playerId: PlayerID?
    public private(set) var session: Session?
    public private(set) var game: UnoClientView?
    public private(set) var inviteToken: String?
    public private(set) var isConnected = false
    public private(set) var isBusy = false
    public var errorMessage: String?
    public var tableNotice: String?
    public var launchReveal: UnoLaunch?
    public private(set) var activeRuleSet = UnoRuleSet()
    public private(set) var lastSeq: UInt64 = 0

    private let store: SharedTableStore
    private let socket = SessionSocket()
    private var accessToken: String?
    private var sawLaunchSequence: Int?

    public init(store: SharedTableStore = SharedTableStore()) {
        self.store = store
        let storedName = store.displayName
        if storedName.isEmpty {
            let generated = DefaultDisplayNames.random()
            store.displayName = generated
            displayName = generated
        } else {
            displayName = storedName
        }
        serverBaseURL = store.serverBaseURL
    }

    public var phase: SessionPhase? { session?.phase }

    public var isHost: Bool {
        guard let playerId, let session else { return false }
        return session.hostId == playerId
    }

    public var savedSessionId: SessionID? {
        guard let raw = store.lastSessionId, !raw.isEmpty else { return nil }
        return SessionID(rawValue: raw)
    }

    public var selectedRuleSet: UnoRuleSet {
        guard selectedPreset == .custom else {
            return UnoRuleSet.preset(selectedPreset, drawMode: selectedDrawMode)
        }
        return UnoRuleSet.custom(
            drawMode: selectedDrawMode,
            stacking: customStacking,
            sevenO: customSevenO,
            jumpIn: customJumpIn
        )
    }

    public func rememberServerURL() {
        let trimmed = serverBaseURL.trimmingCharacters(in: .whitespacesAndNewlines)
        serverBaseURL = trimmed.isEmpty ? SharedTableStore.defaultServerBaseURL : trimmed
        store.serverBaseURL = serverBaseURL
    }

    public func host() async {
        await run {
            try await withFreshToken { token in
                let created = try await makeClient().createSession(accessToken: token, displayName: displayName)
                inviteToken = created.inviteToken
                store.lastSessionId = created.sessionId.rawValue
                try await openSocket(sessionId: created.sessionId, token: token)
            }
        }
    }

    /// `inviteToken` is required for a new player and omitted for someone already seated.
    public func join(sessionId: SessionID, inviteToken: String?) async {
        await run {
            try await withFreshToken { token in
                let profile = PlayerProfile(playerId: try currentPlayerId(), displayName: displayName)
                try await makeClient().join(
                    accessToken: token,
                    body: JoinSessionRequest(sessionId: sessionId, inviteToken: inviteToken, profile: profile)
                )
                store.lastSessionId = sessionId.rawValue
                try await openSocket(sessionId: sessionId, token: token)
            }
        }
    }

    public func rejoinSavedSession() async {
        guard let sessionId = savedSessionId else { return }
        await join(sessionId: sessionId, inviteToken: nil)
    }

    public func open(_ url: URL) {
        guard let link = InvitePayload.parse(url) else { return }
        Task { await join(sessionId: link.sessionId, inviteToken: link.inviteToken) }
    }

    public func sendUno(_ action: UnoAction) {
        send(.uno(actionId: UUID().uuidString, action: action))
    }

    public func startMatch() {
        let rules = selectedRuleSet
        activeRuleSet = rules
        send(.session(actionId: UUID().uuidString, action: .startMatch(ruleSet: rules)))
    }

    public func playAgain() {
        send(.session(actionId: UUID().uuidString, action: .startMatch(ruleSet: activeRuleSet)))
    }

    public func endGame() {
        send(.session(actionId: UUID().uuidString, action: .endGame))
    }

    public func backToLobby() {
        send(.session(actionId: UUID().uuidString, action: .backToLobby))
    }

    public func changeName(_ raw: String) -> String? {
        switch DisplayName.validate(raw) {
        case .failure(.empty):
            return "Name can’t be empty."
        case .failure(.tooLong(let max)):
            return "Keep it to \(max) characters."
        case .success(let name):
            displayName = name
            store.displayName = name
            if session != nil {
                send(.session(actionId: UUID().uuidString, action: .changeName(name)))
            }
            return nil
        }
    }

    public func finishLaunchReveal() {
        launchReveal = nil
    }

    /// Closes the socket and forgets the in-memory invite. The last session id stays so a member can rejoin.
    public func closeTable() {
        socket.close()
        isConnected = false
        session = nil
        game = nil
        inviteToken = nil
        launchReveal = nil
        tableNotice = nil
        errorMessage = nil
        sawLaunchSequence = nil
    }

    public func reconnect() async {
        guard let session else { return }
        await run {
            let token = try await ensureAccessToken()
            try await openSocket(sessionId: session.id, token: token)
        }
    }

    private func send(_ message: ClientMessage) {
        guard isConnected else {
            errorMessage = "Not connected."
            return
        }
        socket.send(message)
    }

    private func run(_ work: () async throws -> Void) async {
        if isBusy { return }
        isBusy = true
        errorMessage = nil
        defer { isBusy = false }
        do {
            try await work()
        } catch let error as LoungeHTTPError {
            errorMessage = error.message
        } catch let error as KeychainIdentityError {
            errorMessage = keychainMessage(error)
        } catch {
            errorMessage = "Something went wrong."
        }
    }

    /// One retry: a restarted server forgets tokens, and the same id + secret gets a new one.
    private func withFreshToken(_ work: (String) async throws -> Void) async throws {
        do {
            try await work(try await ensureAccessToken())
        } catch let error as LoungeHTTPError where error.status == 401 {
            try? KeychainIdentity.clearAccessToken()
            accessToken = nil
            try await work(try await register())
        }
    }

    private func ensureAccessToken() async throws -> String {
        if let accessToken { return accessToken }
        if let stored = try KeychainIdentity.loadAccessToken() {
            accessToken = stored
            playerId = try KeychainIdentity.loadOrCreate().playerId
            return stored
        }
        return try await register()
    }

    private func register() async throws -> String {
        let identity = try KeychainIdentity.loadOrCreate()
        playerId = identity.playerId
        let response = try await makeClient().register(
            RegisterRequest(playerId: identity.playerId, playerSecret: identity.playerSecret)
        )
        try KeychainIdentity.saveAccessToken(response.accessToken)
        accessToken = response.accessToken
        return response.accessToken
    }

    private func currentPlayerId() throws -> PlayerID {
        if let playerId { return playerId }
        let identity = try KeychainIdentity.loadOrCreate()
        playerId = identity.playerId
        return identity.playerId
    }

    private func makeClient() throws -> LoungeHTTPClient {
        rememberServerURL()
        guard let url = LoungeServerURL.httpBase(from: serverBaseURL) else {
            throw LoungeHTTPError(status: 0, message: "The server address isn’t valid.")
        }
        return LoungeHTTPClient(baseURL: url)
    }

    private func openSocket(sessionId: SessionID, token: String) async throws {
        guard let http = LoungeServerURL.httpBase(from: serverBaseURL),
              let url = LoungeServerURL.webSocketURL(sessionId: sessionId, httpBase: http) else {
            throw LoungeHTTPError(status: 0, message: "The server address isn’t valid.")
        }
        accessToken = token
        socket.connect(url: url, accessToken: token, onText: { [weak self] text in
            self?.receive(text)
        }, onClose: { [weak self] in
            guard let self else { return }
            let hadTable = self.session != nil
            self.isConnected = false
            self.errorMessage = hadTable ? "Connection closed." : "Couldn’t open the table."
        })
        isConnected = true
    }

    private func receive(_ text: String) {
        guard let frame = try? LiveCoding.decoder().decode(ServerFrame.self, from: Data(text.utf8)) else {
            return
        }
        if session?.id != frame.session.id {
            lastSeq = 0
            sawLaunchSequence = nil
        }
        guard frame.seq >= lastSeq else { return }
        let previous = game?.publicView
        if let launch = frame.game?.publicView.lastLaunch, launch.sequence != sawLaunchSequence {
            sawLaunchSequence = launch.sequence
            launchReveal = launch
        }
        lastSeq = frame.seq
        store.lastSeq = frame.seq
        store.lastSessionId = frame.session.id.rawValue
        session = frame.session
        game = frame.game
        if let data = frame.session.lastRuleSets[.uno],
           let rules = try? JSONDecoder().decode(UnoRuleSet.self, from: data) {
            activeRuleSet = rules
        }
        if let notice = notice(from: frame.events, previous: previous, next: frame.game?.publicView) {
            tableNotice = notice
        }
        if let error = frame.error {
            errorMessage = error.message
        } else if frame.ack != nil {
            errorMessage = nil
        }
    }

    private func notice(from events: [SessionEvent], previous: UnoPublicView?, next: UnoPublicView?) -> String? {
        var lines: [String] = []
        for event in events {
            switch event {
            case .memberJoined(_, let name, _, _):
                lines.append("\(name) joined")
            case .displayNameChanged(_, let name):
                lines.append("Name is now \(name)")
            case .hostTransferred:
                lines.append("There’s a new host")
            case .gameEnded:
                lines.append("The host ended the match")
            default:
                break
            }
        }
        if let previous, let next, previous.darkSide != next.darkSide {
            lines.append(next.darkSide ? "Flipped to the dark side" : "Back to the light side")
        }
        return lines.isEmpty ? nil : lines.joined(separator: "\n")
    }

    private func keychainMessage(_ error: KeychainIdentityError) -> String {
        switch error {
        case .status(let status):
            return "Couldn’t save this device’s identity (\(status))."
        case .unreadable:
            return "Couldn’t read this device’s identity."
        }
    }
}
