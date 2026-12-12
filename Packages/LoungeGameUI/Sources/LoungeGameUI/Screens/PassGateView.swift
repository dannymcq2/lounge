import SwiftUI
import LoungeCore

/// Hides all hands between turns. The next player confirms before seeing their cards.
public struct PassGateView: View {
    @Bindable var model: LocalTableModel
    var playerId: PlayerID

    public init(model: LocalTableModel, playerId: PlayerID) {
        self.model = model
        self.playerId = playerId
    }

    private var player: LocalPlayer? {
        model.players.first(where: { $0.playerId == playerId })
    }

    public var body: some View {
        VStack(spacing: 24) {
            Spacer()
            Circle()
                .fill(player?.marker.color ?? .gray)
                .frame(width: 72, height: 72)
            Text("Pass the phone to")
                .font(.title3)
                .foregroundStyle(.secondary)
            Text(player?.displayName ?? "Next player")
                .font(.largeTitle.weight(.bold))
            if let player {
                TrophyBadge(wins: player.trophies.totalWins)
            }
            Text("Hands stay hidden until you tap Ready.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal)
            Button {
                model.confirmPassGate(for: playerId)
            } label: {
                Text("Ready — show my hand")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .padding(.horizontal, 24)
            Spacer()
        }
        .padding()
    }
}
