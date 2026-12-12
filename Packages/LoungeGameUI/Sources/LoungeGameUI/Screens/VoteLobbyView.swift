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
            if let winner = model.voteResult {
                Text("\(winner.title) wins")
                    .font(.system(.title, design: .rounded).weight(.bold))
                    .transition(.scale.combined(with: .opacity))
            } else {
                Text("\(model.voteSecondsRemaining)s left")
                    .font(.system(.largeTitle, design: .rounded).weight(.bold))
                    .monospacedDigit()
                    .contentTransition(.numericText())
            }

            ForEach(model.voteOptions, id: \.self) { option in
                optionButton(option)
            }

            Text("Live counts update as players vote. Ties break randomly.")
                .font(.footnote)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)

            if model.voteResult == nil {
                if BuildChannel.isTesting {
                    Button("Have mocks vote") { castMockVotes() }
                        .buttonStyle(.bordered)
                }

                Button("End vote now") { model.finishVote() }
                    .buttonStyle(.borderedProminent)
            }
        }
        .padding(20)
        .animation(.spring(duration: 0.35), value: model.voteResult)
        .sensoryFeedback(.success, trigger: model.voteResult) { _, new in new != nil }
        .onAppear {
            guard model.useMockOpponents else { return }
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) {
                guard model.phase == .voting, model.votes.isEmpty else { return }
                castMockVotes()
            }
        }
    }

    private func optionButton(_ option: VoteOption) -> some View {
        let count = model.voteCount(for: option)
        let mine = model.humanPlayer.flatMap { model.votes[$0.playerId] } == option
        let won = model.voteResult == option
        let lost = model.voteResult != nil && !won
        return Button {
            if let human = model.humanPlayer {
                model.castVote(playerId: human.playerId, option: option)
            }
        } label: {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(option.title)
                        .font(.headline)
                    Text(option.blurb)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.leading)
                }
                Spacer()
                Text("\(count)")
                    .font(.title.weight(.bold))
                    .monospacedDigit()
                    .contentTransition(.numericText())
            }
            .padding()
            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .strokeBorder(won || (mine && model.voteResult == nil) ? SeatMarker.teal.color : .clear, lineWidth: 2)
            }
            .opacity(lost ? 0.45 : 1)
        }
        .buttonStyle(.plain)
        .allowsHitTesting(model.voteResult == nil)
        .animation(.snappy, value: count)
        .accessibilityValue("\(count) \(count == 1 ? "vote" : "votes")")
        .accessibilityAddTraits(mine ? .isSelected : [])
    }

    private func castMockVotes() {
        for player in model.players where !player.isHuman {
            if let pick = model.voteOptions.randomElement() {
                model.castVote(playerId: player.playerId, option: pick)
            }
        }
    }
}

extension VoteOption {
    var title: String {
        if let preset { return preset.displayTitle }
        switch game {
        case .uno: return UnoPreset.classic.displayTitle
        case .holdem: return "Texas Hold’em"
        case .battleship: return "Battleship"
        case .darts: return "Darts"
        case .pool: return "Pool"
        }
    }

    var blurb: String {
        if let preset { return preset.displayDescription }
        switch game {
        case .uno: return UnoPreset.classic.displayDescription
        case .holdem: return "Play-money poker with private hole cards."
        case .battleship: return "Secret fleets and turn-based shots."
        case .darts: return "Flick throws with fair scoring."
        case .pool: return "Turn-based 8-ball with shared physics results."
        }
    }
}
