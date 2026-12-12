import SwiftUI
import LoungeCore

public struct VoteLobbyView: View {
    @Bindable var model: LocalTableModel

    public init(model: LocalTableModel) {
        self.model = model
    }

    public var body: some View {
        ScrollView {
            VStack(spacing: Lounge.Space.lg) {
                VStack(spacing: Lounge.Space.xs) {
                    SectionLabel("Vote lobby")
                    Text("\(model.voteSecondsRemaining)")
                        .font(.system(size: 64, weight: .semibold, design: .rounded))
                        .monospacedDigit()
                        .contentTransition(.numericText(countsDown: true))
                        .animation(Lounge.Motion.gentle, value: model.voteSecondsRemaining)
                    Text("seconds left")
                        .font(Lounge.Typeface.caption)
                        .foregroundStyle(.secondary)
                }
                .padding(.top, Lounge.Space.xl)

                VStack(spacing: Lounge.Space.xs) {
                    ForEach(Array(model.voteOptions.enumerated()), id: \.offset) { index, game in
                        voteRow(game: game, index: index)
                    }
                }

                Text("Counts update live. Ties break randomly.")
                    .font(Lounge.Typeface.caption)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)

                VStack(spacing: Lounge.Space.sm) {
                    Button("End vote now") { model.finishVote() }
                        .buttonStyle(.loungePrimary)
                    if BuildChannel.isTesting {
                        Button("Have mocks vote") {
                            for player in model.players where !player.isHuman {
                                let pick = model.voteOptions.randomElement() ?? .uno
                                model.castVote(playerId: player.playerId, game: pick)
                            }
                        }
                        .buttonStyle(.loungeGhost)
                    }
                }
            }
            .padding(.horizontal, Lounge.Space.lg)
            .padding(.bottom, Lounge.Space.lg)
        }
        .scrollIndicators(.hidden)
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

    private func voteRow(game: GameID, index: Int) -> some View {
        let count = model.votes.values.filter { $0 == game }.count
        let mine = model.humanPlayer.flatMap { model.votes[$0.playerId] } == game
        let total = max(1, model.votes.count)
        return Button {
            if let human = model.humanPlayer {
                model.castVote(playerId: human.playerId, game: game)
            }
        } label: {
            VStack(alignment: .leading, spacing: Lounge.Space.sm) {
                HStack(alignment: .firstTextBaseline) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(title(for: game, index: index))
                            .font(Lounge.Typeface.headline)
                        Text(blurb(for: game, index: index))
                            .font(Lounge.Typeface.caption)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.leading)
                    }
                    Spacer()
                    Text("\(count)")
                        .font(Lounge.Typeface.number)
                        .monospacedDigit()
                        .contentTransition(.numericText())
                }
                VoteMeter(fraction: Double(count) / Double(total))
            }
            .contentShape(Rectangle())
            .loungeSurface(padding: Lounge.Space.md, highlighted: mine)
        }
        .buttonStyle(.plain)
        .animation(Lounge.Motion.gentle, value: count)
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

private struct VoteMeter: View {
    @Environment(\.loungeTheme) private var theme
    var fraction: Double

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule().fill(Color.primary.opacity(0.07))
                Capsule()
                    .fill(theme.accent)
                    .frame(width: max(0, geo.size.width * fraction))
            }
        }
        .frame(height: 6)
        .accessibilityHidden(true)
    }
}
