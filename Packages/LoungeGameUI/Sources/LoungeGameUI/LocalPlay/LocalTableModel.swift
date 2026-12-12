import Foundation
import Observation
import LoungeCore

public enum LocalFlowPhase: Equatable, Sendable {
    case lobby
    case gamePicker
    case voting
    case passGate(PlayerID)
    case playing
    case results
    case settings
}

public struct LocalPlayer: Identifiable, Equatable, Sendable {
    public var id: PlayerID { playerId }
    public var playerId: PlayerID
    public var displayName: String
    public var isHuman: Bool
    public var marker: SeatMarker
    public var background: BackgroundTheme
    public var trophies: TrophyStats

    public init(
        playerId: PlayerID = PlayerID(),
        displayName: String,
        isHuman: Bool,
        marker: SeatMarker,
        background: BackgroundTheme = .mist,
        trophies: TrophyStats = TrophyStats()
    ) {
        self.playerId = playerId
        self.displayName = displayName
        self.isHuman = isHuman
        self.marker = marker
        self.background = background
        self.trophies = trophies
    }
}

@MainActor
@Observable
public final class LocalTableModel {
    public var players: [LocalPlayer]
    public var hostId: PlayerID
    public var phase: LocalFlowPhase = .lobby
    public var gamePickerMode: GamePickerMode = .hostDecides
    public var enabledGames: [GameID] = [.uno]
    public var selectedGame: GameID = .uno
    public var selectedPreset: UnoPreset = .classic
    public var selectedDrawMode: UnoDrawMode = .drawOne
    public var customStacking: Bool = false
    public var customSevenO: Bool = false
    public var customJumpIn: Bool = false
    public var voteCountdownSeconds: Int = 15
    public var voteOptions: [VoteOption] = []
    public var votes: [PlayerID: VoteOption] = [:]
    /// The choice that won the last vote, shown briefly before the match starts.
    public var voteResult: VoteOption?
    public var voteEndsAt: Date?
    public var voteSecondsRemaining: Int = 15
    public var matchCount: Int = 0
    public var seatShuffleInterval: Int = 2
    public var lastRuleSets: [GameID: UnoRuleSet] = [:]
    public var unoState: UnoState?
    public var viewingAs: PlayerID?
    public var errorMessage: String?
    public var nameDraft: String = ""
    public var nameError: String?
    /// One-line table event, e.g. a mock jumping in.
    public var tableNotice: String?
    /// Attack: this player's launcher result, shown before the turn moves on.
    public var launchReveal: UnoLaunch?

    /// When true, non-human seats auto-play after a short delay. The switch is shown only in testing builds.
    public var useMockOpponents: Bool = true

    private var voteTimer: Timer?
    private var mockTimer: Timer?

    public init(humanName: String? = nil) {
        let humanId = PlayerID()
        let name = humanName ?? DefaultDisplayNames.random()
        let human = LocalPlayer(
            playerId: humanId,
            displayName: name,
            isHuman: true,
            marker: .coral,
            background: .mist
        )
        let mocks: [LocalPlayer] = [
            LocalPlayer(displayName: DefaultDisplayNames.random(seed: 11), isHuman: false, marker: .teal, background: .grove),
            LocalPlayer(displayName: DefaultDisplayNames.random(seed: 22), isHuman: false, marker: .gold, background: .dusk),
            LocalPlayer(displayName: DefaultDisplayNames.random(seed: 33), isHuman: false, marker: .violet, background: .ember),
        ]
        self.players = [human] + mocks
        self.hostId = humanId
        self.viewingAs = humanId
        self.nameDraft = name
    }

    public var humanPlayer: LocalPlayer? {
        players.first(where: \.isHuman)
    }

    public var hostPlayer: LocalPlayer? {
        players.first(where: { $0.playerId == hostId })
    }

    public func isHost(_ playerId: PlayerID) -> Bool {
        playerId == hostId
    }

    public var seats: [Seat] {
        players.enumerated().map { index, player in
            Seat(
                playerId: player.playerId,
                displayName: player.displayName,
                seatIndex: index,
                marker: player.marker
            )
        }
    }

    public var currentBackground: BackgroundTheme {
        guard let viewingAs,
              let player = players.first(where: { $0.playerId == viewingAs }) else {
            return .mist
        }
        return player.background
    }

    public var publicView: UnoPublicView? {
        guard let unoState else { return nil }
        return UnoEngine.publicView(unoState)
    }

    /// Pass-and-play rule: a hand is visible only while that player has confirmed the pass gate
    /// and it is currently their turn. Other hands stay hidden between turns.
    public func visibleHand(for playerId: PlayerID) -> [UnoCard] {
        guard phase == .playing,
              let unoState,
              viewingAs == playerId,
              unoState.currentPlayerId == playerId || launchReveal?.playerId == playerId else {
            return []
        }
        return UnoEngine.privateView(for: playerId, in: unoState).hand
    }

    public var activeVisibleHand: [UnoCard] {
        guard let viewingAs else { return [] }
        return visibleHand(for: viewingAs)
    }

    // MARK: - Navigation

    public func openSettings() { phase = .settings }
    public func openGamePicker() { phase = .gamePicker }
    public func backToLobby() {
        stopTimers()
        phase = .lobby
        unoState = nil
        tableNotice = nil
        launchReveal = nil
    }

    // MARK: - Host

    /// Host ends the current match without recording a win (mirrors `SessionAction.endGame`).
    public func endGame() {
        guard let human = humanPlayer, isHost(human.playerId) else { return }
        stopTimers()
        unoState = nil
        tableNotice = nil
        launchReveal = nil
        phase = .results
    }

    /// Join payload for online play (M3a).
    public func makeJoinRequest(sessionId: SessionID, inviteToken: String?) -> JoinSessionRequest? {
        guard let human = humanPlayer else { return nil }
        return JoinSessionRequest(
            sessionId: sessionId,
            inviteToken: inviteToken,
            profile: PlayerProfile(playerId: human.playerId, displayName: human.displayName, trophies: human.trophies)
        )
    }

    // MARK: - Names

    public func applyNameChange(for playerId: PlayerID, raw: String) {
        switch DisplayName.validate(raw) {
        case .failure(.empty):
            nameError = "Name can’t be empty."
        case .failure(.tooLong(let max)):
            nameError = "Keep it to \(max) characters."
        case .success(let name):
            nameError = nil
            guard let idx = players.firstIndex(where: { $0.playerId == playerId }) else { return }
            players[idx].displayName = name
            if players[idx].isHuman { nameDraft = name }
            if var state = unoState, let pIdx = state.players.firstIndex(where: { $0.playerId == playerId }) {
                state.players[pIdx].displayName = name
                unoState = state
            }
        }
    }

    public func setBackground(_ theme: BackgroundTheme, for playerId: PlayerID) {
        guard let idx = players.firstIndex(where: { $0.playerId == playerId }) else { return }
        players[idx].background = theme
    }

    // MARK: - Vote

    public func startVote(hostPickedOptions: [VoteOption]? = nil) {
        if let hostPickedOptions, hostPickedOptions.count == 2 {
            voteOptions = hostPickedOptions
        } else {
            var rng = SystemRandomNumberGenerator()
            voteOptions = VoteOption.randomPair(
                games: enabledGames.isEmpty ? [.uno] : enabledGames,
                playerCount: players.count,
                using: &rng
            )
        }
        votes = [:]
        voteResult = nil
        voteSecondsRemaining = voteCountdownSeconds
        voteEndsAt = Date().addingTimeInterval(TimeInterval(voteCountdownSeconds))
        phase = .voting
        startVoteTimer()
    }

    public func castVote(playerId: PlayerID, option: VoteOption) {
        guard phase == .voting, voteResult == nil, voteOptions.contains(option) else { return }
        votes[playerId] = option
    }

    public func voteCount(for option: VoteOption) -> Int {
        votes.values.filter { $0 == option }.count
    }

    private func startVoteTimer() {
        voteTimer?.invalidate()
        voteTimer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in
            Task { @MainActor in
                guard let self else { return }
                self.voteSecondsRemaining = max(0, self.voteSecondsRemaining - 1)
                if self.voteSecondsRemaining == 0 {
                    self.finishVote()
                }
            }
        }
    }

    /// Most votes wins; ties break randomly. The winner shows for a moment, then the match starts.
    public func finishVote() {
        guard phase == .voting, voteResult == nil, !voteOptions.isEmpty else { return }
        voteTimer?.invalidate()
        voteTimer = nil
        let maxVotes = voteOptions.map(voteCount(for:)).max() ?? 0
        let winner = voteOptions.filter { voteCount(for: $0) == maxVotes }.randomElement() ?? voteOptions[0]
        voteResult = winner
        voteTimer = Timer.scheduledTimer(withTimeInterval: 1.6, repeats: false) { [weak self] _ in
            Task { @MainActor in self?.startVotedMatch() }
        }
    }

    private func startVotedMatch() {
        guard phase == .voting, let winner = voteResult else { return }
        voteTimer = nil
        if let preset = winner.preset {
            selectedPreset = preset
        }
        beginMatch(game: winner.game)
    }

    // MARK: - Match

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

    public func beginMatch(game: GameID = .uno) {
        startMatch(game: game, rules: selectedRuleSet)
    }

    private func startMatch(game: GameID, rules: UnoRuleSet) {
        selectedGame = game
        lastRuleSets[game] = rules
        tableNotice = nil
        launchReveal = nil

        if matchCount > 0, seatShuffleInterval > 0, matchCount % seatShuffleInterval == 0 {
            var order = Array(players.indices)
            SeededShuffle.shuffle(&order, seed: UInt64.random(in: 1...UInt64.max))
            players = order.map { players[$0] }
            for i in players.indices {
                players[i].marker = SeatMarker.marker(forSeatIndex: i)
            }
        }

        // Local seed for pass-and-play only (not a live online match).
        let seed = UInt64.random(in: 1...UInt64.max)
        let state = UnoEngine.setup(players: seats, teams: nil, ruleSet: rules, seed: seed, firstTurn: matchCount)
        unoState = state
        matchCount += 1
        enterTurn(for: state.currentPlayerId)
    }

    public func playAgain() {
        startMatch(game: selectedGame, rules: lastRuleSets[selectedGame] ?? selectedRuleSet)
    }

    private func enterTurn(for playerId: PlayerID?) {
        guard let playerId,
              let player = players.first(where: { $0.playerId == playerId }) else {
            phase = .results
            return
        }
        stopMockTimer()
        let mockControlled = !player.isHuman && useMockOpponents
        if phase == .playing, viewingAs == playerId {
            // Same player keeps the turn (passed a card, or still drawing): no pass gate.
            if mockControlled { scheduleMockMove(for: playerId) }
            return
        }
        if !mockControlled {
            viewingAs = nil
            phase = .passGate(playerId)
        } else {
            viewingAs = playerId
            phase = .playing
            scheduleMockMove(for: playerId)
        }
    }

    public func confirmPassGate(for playerId: PlayerID) {
        viewingAs = playerId
        phase = .playing
        if let player = players.first(where: { $0.playerId == playerId }), !player.isHuman, useMockOpponents {
            scheduleMockMove(for: playerId)
        }
    }

    public func applyUnoAction(_ action: UnoAction) {
        guard var state = unoState, let viewer = viewingAs else { return }
        let previous = state
        do {
            state = try UnoEngine.apply(action, from: viewer, to: state)
            unoState = state
            errorMessage = nil
            tableNotice = eventNotice(from: previous, to: state)
            if let launch = state.lastLaunch, launch != previous.lastLaunch {
                // Hold the turn change until the launcher animation finishes.
                launchReveal = launch
            } else {
                continueAfterMove()
            }
        } catch {
            errorMessage = "That move isn’t allowed."
        }
    }

    public func finishLaunchReveal() {
        guard launchReveal != nil else { return }
        launchReveal = nil
        continueAfterMove()
    }

    /// Teams: the partner's hand, visible only while this player's own hand is.
    public var activePartnerHand: [UnoCard]? {
        guard let viewingAs, let unoState, !visibleHand(for: viewingAs).isEmpty else { return nil }
        return UnoEngine.privateView(for: viewingAs, in: unoState).partnerHand
    }

    public var activePartner: LocalPlayer? {
        guard let viewingAs, let partner = unoState?.partner(of: viewingAs) else { return nil }
        return players.first(where: { $0.playerId == partner })
    }

    private func continueAfterMove() {
        guard let state = unoState else { return }
        if UnoEngine.isFinished(state) {
            finishMatch()
        } else if performMockJumpIn() {
            continueAfterMove()
        } else {
            enterTurn(for: state.currentPlayerId)
        }
    }

    /// Hands are hidden off-turn in pass-and-play, so only mocks can jump in locally.
    private func performMockJumpIn() -> Bool {
        guard useMockOpponents, let state = unoState, state.ruleSet.jumpIn else { return false }
        for player in players where !player.isHuman && player.playerId != state.currentPlayerId {
            guard let action = UnoEngine.legalActions(for: player.playerId, in: state).first,
                  let next = try? UnoEngine.apply(action, from: player.playerId, to: state) else { continue }
            unoState = next
            tableNotice = "\(player.displayName) jumped in!"
            return true
        }
        return false
    }

    private func finishMatch() {
        stopTimers()
        if let state = unoState {
            for winner in UnoEngine.winners(state) {
                if let idx = players.firstIndex(where: { $0.playerId == winner }) {
                    players[idx].trophies.recordWin(game: .uno)
                }
            }
        }
        phase = .results
    }

    private func scheduleMockMove(for playerId: PlayerID) {
        mockTimer?.invalidate()
        mockTimer = Timer.scheduledTimer(withTimeInterval: 0.7, repeats: false) { [weak self] _ in
            Task { @MainActor in
                self?.performMockMove(for: playerId)
            }
        }
    }

    private func performMockMove(for playerId: PlayerID) {
        guard var state = unoState, state.currentPlayerId == playerId else { return }
        let legal = UnoEngine.legalActions(for: playerId, in: state)
        let flex = legal.first(where: {
            if case .flexPlay = $0 { return true }
            return false
        })
        let action = flex ?? legal.first(where: {
            if case .play = $0 { return true }
            return false
        }) ?? legal.first ?? .draw
        let previous = state
        do {
            state = try UnoEngine.apply(action, from: playerId, to: state)
            unoState = state
            if let launch = state.lastLaunch, launch != previous.lastLaunch {
                tableNotice = "\(displayName(of: playerId)) hit the launcher: \(cardCount(launch.count))"
            }
            if let notice = eventNotice(from: previous, to: state) {
                tableNotice = notice
            }
            continueAfterMove()
        } catch {
            // Fall through
        }
    }

    /// Color roulette results and mercy knockouts, worded for the table.
    private func eventNotice(from old: UnoState, to new: UnoState) -> String? {
        var lines: [String] = []
        if new.darkSide != old.darkSide {
            lines.append(new.darkSide ? "Flipped to the dark side" : "Back to the light side")
        }
        if let spin = new.lastRoulette, spin != old.lastRoulette {
            let color = new.currentColor.displayTitle(dark: new.darkSide)
            lines.append("\(displayName(of: spin.playerId)) turned over \(cardCount(spin.count)) looking for \(color)")
        }
        for (before, after) in zip(old.players, new.players) where after.knockedOut && !before.knockedOut {
            lines.append("\(after.displayName) hit \(new.ruleSet.mercyLimit ?? 0) cards and is knocked out")
        }
        return lines.isEmpty ? nil : lines.joined(separator: "\n")
    }

    private func displayName(of playerId: PlayerID) -> String {
        players.first(where: { $0.playerId == playerId })?.displayName ?? "Someone"
    }

    private func cardCount(_ count: Int) -> String {
        count == 1 ? "1 card" : "\(count) cards"
    }

    private func stopMockTimer() {
        mockTimer?.invalidate()
        mockTimer = nil
    }

    private func stopTimers() {
        voteTimer?.invalidate()
        voteTimer = nil
        stopMockTimer()
    }
}
