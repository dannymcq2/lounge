import SwiftUI
import LoungeCore

public struct LobbyView: View {
    @Bindable var model: LocalTableModel
    @State private var showNameSheet = false
    @State private var showPassHost = false

    public init(model: LocalTableModel) {
        self.model = model
    }

    private var humanIsHost: Bool {
        model.humanPlayer.map { model.isHost($0.playerId) } ?? false
    }

    public var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                header
                playersSection
                actions
            }
            .padding(20)
        }
        .sheet(isPresented: $showNameSheet) {
            if let human = model.humanPlayer {
                ChangeNameSheet(model: model, playerId: human.playerId)
            }
        }
        .passHostDialog(model: model, isPresented: $showPassHost)
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(LoungeConfigProxy.displayName)
                .font(.largeTitle.weight(.bold))
            Text("Local table — pass the phone between turns. Hands stay hidden.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
    }

    private var playersSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Players")
                .font(.headline)
            ForEach(model.players) { player in
                SeatChip(
                    name: player.displayName,
                    marker: player.marker,
                    wins: player.trophies.totalWins,
                    isActive: player.isHuman,
                    handCount: nil,
                    isHost: model.isHost(player.playerId)
                )
            }
            HStack(spacing: 10) {
                Button {
                    showNameSheet = true
                } label: {
                    Label("Change my name", systemImage: "pencil")
                }
                .buttonStyle(.bordered)
                if humanIsHost {
                    Button {
                        showPassHost = true
                    } label: {
                        Label("Pass host", systemImage: "crown")
                    }
                    .buttonStyle(.bordered)
                }
            }
        }
    }

    private var actions: some View {
        VStack(spacing: 10) {
            Button {
                model.openGamePicker()
            } label: {
                Text("Choose a game")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)

            Button {
                model.startVote()
            } label: {
                Text("Vote on a game")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.bordered)

            Button {
                model.openSettings()
            } label: {
                Label("Settings", systemImage: "gearshape")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.bordered)
        }
    }
}

extension View {
    func passHostDialog(model: LocalTableModel, isPresented: Binding<Bool>) -> some View {
        confirmationDialog("Pass host to", isPresented: isPresented, titleVisibility: .visible) {
            ForEach(model.players.filter { !model.isHost($0.playerId) }) { player in
                Button(player.displayName) { model.transferHost(to: player.playerId) }
            }
            Button("Cancel", role: .cancel) {}
        }
    }
}

/// Avoid importing app target; mirror LoungeConfig.displayName.
enum LoungeConfigProxy {
    static let displayName = "Lounge"
}
