import SwiftUI
import LoungeCore

public struct SettingsView: View {
    @Bindable var model: LocalTableModel
    @State private var showNameSheet = false

    public init(model: LocalTableModel) {
        self.model = model
    }

    public var body: some View {
        NavigationStack {
            Form {
                if let human = model.humanPlayer {
                    Section("Profile") {
                        HStack {
                            Circle().fill(human.marker.color).frame(width: 12, height: 12)
                            Text(human.displayName)
                            Spacer()
                            TrophyBadge(wins: human.trophies.totalWins, compact: true)
                        }
                        Button("Change name") { showNameSheet = true }
                    }

                    Section("Background") {
                        ForEach(BackgroundTheme.allCases) { theme in
                            Button {
                                model.setBackground(theme, for: human.playerId)
                            } label: {
                                HStack {
                                    RoundedRectangle(cornerRadius: 8)
                                        .fill(theme.gradient)
                                        .frame(width: 44, height: 28)
                                    Text(theme.title)
                                    Spacer()
                                    if human.background == theme {
                                        Image(systemName: "checkmark")
                                    }
                                }
                            }
                        }
                    }
                }

                Section("Table") {
                    Stepper("Vote countdown: \(model.voteCountdownSeconds)s", value: $model.voteCountdownSeconds, in: 5...60)
                    Stepper("Seat shuffle every \(model.seatShuffleInterval) matches", value: $model.seatShuffleInterval, in: 1...6)
                    if BuildChannel.isTesting {
                        Toggle("Mock opponents", isOn: $model.useMockOpponents)
                    }
                }

                if BuildChannel.isTesting {
                    Section("Developer") {
                        Toggle("Always host when I join", isOn: $model.alwaysHostOnJoin)
                        Text("Testing builds only. You take host back whenever you return to the lobby. Online joins ask for host once M3a ships.")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                }

                if let human = model.humanPlayer, model.isHost(human.playerId) {
                    Section("Host") {
                        ForEach(model.players.filter { $0.playerId != model.hostId }) { player in
                            Button("Pass host to \(player.displayName)") {
                                model.transferHost(to: player.playerId)
                            }
                        }
                    }
                }

                Section {
                    Button("Done") { model.backToLobby() }
                }
            }
            .navigationTitle("Settings")
            .sheet(isPresented: $showNameSheet) {
                if let human = model.humanPlayer {
                    ChangeNameSheet(model: model, playerId: human.playerId)
                }
            }
        }
    }
}
