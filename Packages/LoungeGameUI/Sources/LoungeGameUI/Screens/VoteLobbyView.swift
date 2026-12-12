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
                        VStack(alignment: .leading, spacing: 4) {
                            Text(title(for: game, index: index))
                                .font(.headline)
                            Text(blurb(for: game, index: index))
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .multilineTextAlignment(.leading)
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

            if BuildChannel.isTesting {
                Button("Have mocks vote") {
                    for player in model.players where !player.isHuman {
                        let pick = model.voteOptions.randomElement() ?? .uno
                        model.castVote(playerId: player.playerId, game: pick)
                    }
                }
                .buttonStyle(.bordered)
            }

            Button("End vote now") { model.finishVote() }
                .buttonStyle(.borderedProminent)
        }
        .padding(20)
        .onAppear {
            guard BuildChannel.isTesting, model.useMockOpponents else { return }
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
        case .uno:
            return index == 0 ? "Classic" : "No Mercy"
        case .holdem:
            return "Texas Hold’em"
        case .battleship:
            return "Battleship"
        case .darts:
            return "Darts"
        case .pool:
            return "Pool"
        }
    }

    private func blurb(for game: GameID, index: Int) -> String {
        switch game {
        case .uno:
            return index == 0
                ? "Standard rules, steady pace — skips, reverses, and wilds."
                : "Stacking draws and harsh penalties for a louder table."
        case .holdem:
            return "Play-money poker with private hole cards."
        case .battleship:
            return "Secret fleets and turn-based shots."
        case .darts:
            return "Flick throws with fair scoring."
        case .pool:
            return "Turn-based 8-ball with shared physics results."
        }
    }
}
