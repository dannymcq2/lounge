import SwiftUI
import LoungeCore

public struct ResultsView: View {
    @Bindable var model: LocalTableModel

    public init(model: LocalTableModel) {
        self.model = model
    }

    private var winners: [LocalPlayer] {
        guard let state = model.unoState else { return [] }
        let ids = Set(UnoEngine.winners(state))
        return model.players.filter { ids.contains($0.playerId) }
    }

    public var body: some View {
        ScrollView {
            VStack(spacing: Lounge.Space.lg) {
                VStack(spacing: Lounge.Space.sm) {
                    SectionLabel(winners.isEmpty ? "Game ended" : "Match over")
                    if let winner = winners.first {
                        Text(String(winner.displayName.prefix(1)).uppercased())
                            .font(.system(size: 30, weight: .bold, design: .rounded))
                            .foregroundStyle(.white)
                            .frame(width: 72, height: 72)
                            .background(Circle().fill(winner.marker.color))
                            .background(Circle().fill(winner.marker.color.opacity(0.2)).padding(-14))
                            .padding(.vertical, Lounge.Space.sm)
                            .accessibilityHidden(true)
                        Text(winner.displayName)
                            .font(Lounge.Typeface.display)
                        Text(winners.count > 1 ? "and partners win" : "wins the round")
                            .font(Lounge.Typeface.callout)
                            .foregroundStyle(.secondary)
                    } else {
                        Text("No winner this time")
                            .font(Lounge.Typeface.title)
                        Text("The host ended the match.")
                            .font(Lounge.Typeface.callout)
                            .foregroundStyle(.secondary)
                    }
                }
                .padding(.top, Lounge.Space.xl)

                VStack(alignment: .leading, spacing: Lounge.Space.sm) {
                    SectionLabel("Standings")
                    VStack(spacing: 0) {
                        ForEach(Array(model.players.enumerated()), id: \.element.id) { index, player in
                            if index > 0 { Divider().opacity(0.5) }
                            HStack(spacing: Lounge.Space.sm) {
                                MarkerDot(player.marker.color)
                                Text(player.displayName)
                                    .font(Lounge.Typeface.body.weight(.medium))
                                Spacer()
                                TrophyBadge(wins: player.trophies.totalWins, compact: true)
                            }
                            .padding(.vertical, Lounge.Space.sm)
                        }
                    }
                    .padding(.horizontal, Lounge.Space.md)
                    .loungeSurface(padding: 0)
                }

                VStack(spacing: Lounge.Space.sm) {
                    if !winners.isEmpty {
                        Button("Play again") { model.playAgain() }
                            .buttonStyle(.loungePrimary)
                    }
                    HStack(spacing: Lounge.Space.sm) {
                        Button("Change game") { model.openGamePicker() }
                            .buttonStyle(.loungeSecondary)
                        Button("Vote") { model.startVote() }
                            .buttonStyle(.loungeSecondary)
                    }
                    Button("Back to lobby") { model.backToLobby() }
                        .buttonStyle(.loungeGhost)
                }
            }
            .padding(.horizontal, Lounge.Space.lg)
            .padding(.bottom, Lounge.Space.lg)
        }
        .scrollIndicators(.hidden)
    }
}
