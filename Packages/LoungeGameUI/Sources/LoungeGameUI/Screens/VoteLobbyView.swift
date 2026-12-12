import SwiftUI
import LoungeCore

public struct VoteLobbyView: View {
    @Bindable var model: LocalTableModel

    public init(model: LocalTableModel) {
        self.model = model
    }

    public var body: some View {
        VStack(spacing: 16) {
            Text("Vote lobby")
                .font(.title2.weight(.bold))
            Text("\(model.voteSecondsRemaining)s left")
                .font(.system(.largeTitle, design: .rounded).weight(.bold))
                .monospacedDigit()
                .contentTransition(.numericText())

            ForEach(Array(model.voteOptions.enumerated()), id: \.offset) { index, game in
                let count = model.votes.values.filter { $0 == game }.count
                Button {
                    if let human = model.humanPlayer {
                        model.castVote(playerId: human.playerId, game: game)
                    }
                } label: {
                    HStack {
                        VStack(alignment: .leading) {
                            Text(title(for: game, index: index))
                                .font(.headline)
                            Text(blurb(for: game))
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        Text("\(count)")
                            .font(.title.weight(.bold))
                            .monospacedDigit()
                    }
                    .padding()
                    .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                }
                .buttonStyle(.plain)
            }

            Text("Live counts update as players vote. Ties break randomly.")
                .font(.footnote)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)

            // Auto-cast mock votes once so the lobby feels alive in local mode.
            Button("Have mocks vote") {
                for player in model.players where !player.isHuman {
                    let pick = model.voteOptions.randomElement() ?? .uno
                    model.castVote(playerId: player.playerId, game: pick)
                }
            }
            .buttonStyle(.bordered)

            Button("End vote now") { model.finishVote() }
                .buttonStyle(.borderedProminent)
        }
        .padding(20)
        .onAppear {
            // Light-touch: cast mock votes after a beat if none yet.
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) {
                guard model.phase == .voting, model.votes.isEmpty else { return }
                for player in model.players where !player.isHuman {
                    model.castVote(playerId: player.playerId, game: model.voteOptions.randomElement() ?? .uno)
                }
            }
        }
    }

    private func title(for game: GameID, index: Int) -> String {
        switch game {
        case .uno: return index == 0 ? "Uno Classic table" : "Uno Party table"
        default: return game.rawValue.capitalized
        }
    }

    private func blurb(for game: GameID) -> String {
        switch game {
        case .uno: return "Cards, skips, wilds — more depth than GamePigeon."
        default: return "Coming soon"
        }
    }
}
