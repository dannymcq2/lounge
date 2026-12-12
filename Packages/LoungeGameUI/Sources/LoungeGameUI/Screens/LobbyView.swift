import SwiftUI
import LoungeCore

public struct LobbyView: View {
    @Bindable var model: LocalTableModel
    @State private var showNameSheet = false
    var compact: Bool

    public init(model: LocalTableModel, compact: Bool = false) {
        self.model = model
        self.compact = compact
    }

    public var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: compact ? 14 : 20) {
                header
                playersSection
                Toggle("Mock opponents auto-play", isOn: $model.useMockOpponents)
                    .tint(SeatMarker.teal.color)
                actions
            }
            .padding(compact ? 12 : 20)
        }
        .sheet(isPresented: $showNameSheet) {
            if let human = model.humanPlayer {
                ChangeNameSheet(model: model, playerId: human.playerId)
            }
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(LoungeConfigProxy.displayName)
                .font(compact ? .title2.weight(.bold) : .largeTitle.weight(.bold))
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
                    handCount: nil
                )
            }
            Button {
                showNameSheet = true
            } label: {
                Label("Change my name", systemImage: "pencil")
            }
            .buttonStyle(.bordered)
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

/// Avoid importing app target; mirror LoungeConfig.displayName.
enum LoungeConfigProxy {
    static let displayName = "Lounge"
}
