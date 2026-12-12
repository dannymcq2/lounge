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
        VStack(spacing: 18) {
            Text(winners.isEmpty ? "Game ended" : "Match over")
                .font(.title.weight(.bold))
            if let winner = winners.first {
                Circle().fill(winner.marker.color).frame(width: 56, height: 56)
                Text(winner.displayName)
                    .font(.title2.weight(.semibold))
                Text(winners.count > 1 ? "and partners win" : "wins")
                    .foregroundStyle(.secondary)
                TrophyBadge(wins: winner.trophies.totalWins)
            } else {
                Text("The host ended the match.")
                    .foregroundStyle(.secondary)
            }

            VStack(alignment: .leading, spacing: 8) {
                ForEach(model.players) { player in
                    HStack {
                        Circle().fill(player.marker.color).frame(width: 10, height: 10)
                        Text(player.displayName)
                        Spacer()
                        TrophyBadge(wins: player.trophies.totalWins, compact: true)
                    }
                }
            }
            .padding()
            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 16, style: .continuous))

            if !winners.isEmpty {
                Button {
                    model.playAgain()
                } label: {
                    Text("Play again")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
            }

            Button {
                model.openGamePicker()
            } label: {
                Text("Change game")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.bordered)

            Button {
                model.startVote()
            } label: {
                Text("Vote now")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.bordered)

            Button("Back to lobby") { model.backToLobby() }
        }
        .padding(20)
    }
}
