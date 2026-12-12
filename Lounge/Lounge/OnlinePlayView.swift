import SwiftUI
import UIKit
import Combine
import LoungeCore
import LoungeClient
import LoungeGameUI

struct OnlinePlayView: View {
    @Bindable var model: OnlineTableModel
    @State private var inviteLink = ""
    @State private var sessionField = ""
    @State private var tokenField = ""
    @State private var nameText = ""
    @State private var nameError: String?
    @State private var showName = false
    @State private var copied = false

    var body: some View {
        ZStack {
            BackgroundTheme.mist.gradient
                .ignoresSafeArea()
            VStack(spacing: 0) {
                if model.session != nil, !model.isConnected {
                    reconnectBar
                }
                content
            }
            if model.isBusy || (model.isConnected && model.session == nil) {
                ProgressView()
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(.ultraThinMaterial)
            }
        }
        .onAppear { nameText = model.displayName }
        .task(id: model.session?.id.rawValue) {
            guard model.session != nil else { return }
            TurnAlerts.registerForRemoteNotifications()
        }
        .onReceive(NotificationCenter.default.publisher(for: .loungeDeviceToken)) { note in
            guard let token = note.userInfo?["token"] as? String else { return }
            Task { await model.registerDeviceToken(token) }
        }
        .sheet(isPresented: $showName) { nameSheet }
    }

    @ViewBuilder
    private var content: some View {
        switch model.phase {
        case nil:
            connectForm
        case .lobby, .voting:
            lobby
        case .playing:
            if let state = playState {
                UnoTableSurface(
                    state: state,
                    onAction: { model.sendUno($0) },
                    onEndGame: { model.endGame() },
                    onFinishLaunch: { model.finishLaunchReveal() }
                )
            } else {
                ProgressView("Dealing…")
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        case .results:
            results
        }
    }

    private var reconnectBar: some View {
        HStack {
            Text(model.errorMessage ?? "Connection closed.")
                .font(.footnote)
            Spacer()
            Button("Reconnect") {
                Task { await model.reconnect() }
            }
            .buttonStyle(.bordered)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
    }

    private var connectForm: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text("Online table")
                    .font(.largeTitle.weight(.bold))
                Text("Host a table and send an invite, or join one you were sent.")
                    .foregroundStyle(.secondary)

                TextField("Server", text: $model.serverBaseURL)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .textFieldStyle(.roundedBorder)
                Text("Simulator default is \(SharedTableStore.defaultServerBaseURL).")
                    .font(.caption)
                    .foregroundStyle(.secondary)

                Button {
                    model.rememberServerURL()
                    Task { await model.host() }
                } label: {
                    Text("Host a table")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)

                TextField("Invite link", text: $inviteLink)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .textFieldStyle(.roundedBorder)
                TextField("Session ID", text: $sessionField)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .textFieldStyle(.roundedBorder)
                TextField("Invite token", text: $tokenField)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .textFieldStyle(.roundedBorder)
                Button {
                    model.rememberServerURL()
                    Task { await submitJoin() }
                } label: {
                    Text("Join")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)

                if model.savedSessionId != nil {
                    Button("Rejoin last table") {
                        model.rememberServerURL()
                        Task { await model.rejoinSavedSession() }
                    }
                    .buttonStyle(.bordered)
                }

                Button {
                    nameText = model.displayName
                    showName = true
                } label: {
                    Label(model.displayName, systemImage: "pencil")
                }
                .buttonStyle(.bordered)

                if let error = model.errorMessage, model.isConnected || model.session == nil {
                    Text(error)
                        .font(.footnote)
                        .foregroundStyle(.red)
                }
            }
            .padding(20)
        }
    }

    private var lobby: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text("Table")
                    .font(.largeTitle.weight(.bold))
                if model.phase == .voting {
                    Text("Waiting for the host.")
                        .foregroundStyle(.secondary)
                }
                members
                if model.isHost, let token = model.inviteToken, let session = model.session {
                    inviteBox(sessionId: session.id, token: token)
                }
                if model.isHost {
                    rules
                    Button {
                        model.startMatch()
                    } label: {
                        Text(canStart ? "Start match" : "Need 2 to 6 players")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    .disabled(!canStart)
                } else {
                    Text("Waiting for the host to start.")
                        .foregroundStyle(.secondary)
                }
                Button("Change my name") {
                    nameText = model.displayName
                    showName = true
                }
                .buttonStyle(.bordered)
                Button("Close", role: .destructive) { model.closeTable() }
                    .buttonStyle(.bordered)
                if let error = model.errorMessage {
                    Text(error).font(.footnote).foregroundStyle(.red)
                }
                if let nameError {
                    Text(nameError).font(.footnote).foregroundStyle(.red)
                }
            }
            .padding(20)
        }
    }

    private var members: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Players")
                .font(.headline)
            ForEach(model.session?.members ?? [], id: \.playerId) { member in
                SeatChip(
                    name: member.displayName,
                    marker: member.marker,
                    wins: member.profile.trophies.totalWins,
                    isActive: member.playerId == model.playerId,
                    isHost: member.playerId == model.session?.hostId
                )
            }
        }
    }

    private var canStart: Bool {
        let count = model.session?.members.count ?? 0
        return model.isHost && (2...6).contains(count) && !model.isBusy
    }

    private var rules: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Rules")
                .font(.headline)
            ForEach(UnoPreset.selectable, id: \.self) { preset in
                Button {
                    model.selectedPreset = preset
                } label: {
                    HStack {
                        Image(systemName: model.selectedPreset == preset ? "checkmark.circle.fill" : "circle")
                        Text(preset.displayTitle)
                        Spacer()
                    }
                }
                .buttonStyle(.plain)
            }
            if model.selectedPreset == .custom {
                Toggle("Stacking", isOn: $model.customStacking)
                Toggle("Seven-O", isOn: $model.customSevenO)
                Toggle("Jump-In", isOn: $model.customJumpIn)
            }
            if ![.attack, .noMercy].contains(model.selectedPreset) {
                Picker("Draw", selection: $model.selectedDrawMode) {
                    ForEach(UnoDrawMode.allCases, id: \.self) { mode in
                        Text(mode.displayTitle).tag(mode)
                    }
                }
                .pickerStyle(.menu)
            }
        }
    }

    private func inviteBox(sessionId: SessionID, token: String) -> some View {
        let link = InvitePayload.joinURL(sessionId: sessionId, inviteToken: token)
        return VStack(alignment: .leading, spacing: 8) {
            Text("Invite")
                .font(.headline)
            Text("Send this from Messages, or paste it on the other phone. It only has the session and the invite token.")
                .font(.caption)
                .foregroundStyle(.secondary)
            Text(link.absoluteString)
                .font(.caption.monospaced())
                .textSelection(.enabled)
            Button(copied ? "Copied" : "Copy invite") {
                UIPasteboard.general.string = link.absoluteString
                copied = true
            }
            .buttonStyle(.bordered)
            ShareLink(item: link) {
                Label("Share invite", systemImage: "square.and.arrow.up")
            }
            .buttonStyle(.bordered)
        }
    }

    private var results: some View {
        let winners = winnerNames
        return VStack(spacing: 16) {
            Text(winners.isEmpty ? "Game ended" : "Match over")
                .font(.title.weight(.bold))
            if winners.isEmpty {
                Text("The host ended the match.")
                    .foregroundStyle(.secondary)
            } else {
                ForEach(winners, id: \.self) { name in
                    Text(name)
                        .font(.title2.weight(.semibold))
                }
            }
            if model.isHost {
                Button {
                    model.playAgain()
                } label: {
                    Text("Play again")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                Button {
                    model.backToLobby()
                } label: {
                    Text("Back to the table")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
            } else {
                Text("Waiting for the host.")
                    .foregroundStyle(.secondary)
            }
            Button("Close", role: .destructive) { model.closeTable() }
            if let error = model.errorMessage {
                Text(error).font(.footnote).foregroundStyle(.red)
            }
        }
        .padding(20)
    }

    private var winnerNames: [String] {
        let ids = model.game?.publicView.winners ?? []
        return ids.map { id in
            model.session?.members.first { $0.playerId == id }?.displayName
                ?? model.game?.publicView.players.first { $0.playerId == id }?.displayName
                ?? "Player"
        }
    }

    private var playState: UnoTablePlayState? {
        guard let game = model.game, let viewer = model.playerId else { return nil }
        var wins: [PlayerID: Int] = [:]
        for member in model.session?.members ?? [] {
            wins[member.playerId] = member.profile.trophies.totalWins
        }
        return UnoTablePlayState(
            publicView: game.publicView,
            hand: game.privateView.hand,
            legalActions: game.legalActions,
            partnerHand: game.privateView.partnerHand,
            partnerName: partnerName(in: game, viewer: viewer),
            viewerId: viewer,
            hostId: model.session?.hostId,
            winsByPlayer: wins,
            canEndGame: model.isHost,
            errorMessage: model.errorMessage,
            tableNotice: model.tableNotice,
            launchReveal: model.launchReveal
        )
    }

    private func partnerName(in game: UnoClientView, viewer: PlayerID) -> String? {
        guard game.privateView.partnerHand != nil,
              let me = game.publicView.players.first(where: { $0.playerId == viewer }),
              let team = me.teamIndex else { return nil }
        return game.publicView.players.first { $0.playerId != viewer && $0.teamIndex == team }?.displayName
    }

    private var nameSheet: some View {
        NavigationStack {
            Form {
                TextField("Display name", text: $nameText)
                    .textInputAutocapitalization(.words)
                if let nameError {
                    Text(nameError).foregroundStyle(.red)
                }
            }
            .navigationTitle("Your name")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { showName = false }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        if let error = model.changeName(nameText) {
                            nameError = error
                        } else {
                            nameError = nil
                            showName = false
                        }
                    }
                }
            }
        }
    }

    private func submitJoin() async {
        let pasted = inviteLink.trimmingCharacters(in: .whitespacesAndNewlines)
        if let url = URL(string: pasted), let link = InvitePayload.parse(url) {
            await model.join(sessionId: link.sessionId, inviteToken: link.inviteToken)
            return
        }
        let sessionId = sessionField.trimmingCharacters(in: .whitespacesAndNewlines)
        let token = tokenField.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !sessionId.isEmpty, !token.isEmpty else {
            model.errorMessage = "Paste an invite link, or a session ID and invite token."
            return
        }
        await model.join(sessionId: SessionID(rawValue: sessionId), inviteToken: token)
    }
}
