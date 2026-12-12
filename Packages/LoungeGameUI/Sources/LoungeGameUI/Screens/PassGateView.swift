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
        VStack(spacing: Lounge.Space.lg) {
            Spacer()
            ZStack {
                Circle()
                    .fill((player?.marker.color ?? .gray).opacity(0.18))
                    .frame(width: 132, height: 132)
                Circle()
                    .fill((player?.marker.color ?? .gray).opacity(0.3))
                    .frame(width: 100, height: 100)
                Text(String((player?.displayName ?? "?").prefix(1)).uppercased())
                    .font(.system(size: 40, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
                    .frame(width: 76, height: 76)
                    .background(Circle().fill(player?.marker.color ?? .gray))
            }
            .accessibilityHidden(true)
            VStack(spacing: Lounge.Space.xs) {
                Text("Pass the phone to")
                    .font(Lounge.Typeface.callout)
                    .foregroundStyle(.secondary)
                Text(player?.displayName ?? "Next player")
                    .font(Lounge.Typeface.display)
                if let player {
                    TrophyBadge(wins: player.trophies.totalWins)
                        .padding(.top, Lounge.Space.xxs)
                }
            }
            Text("Hands stay hidden until you tap Ready.")
                .font(Lounge.Typeface.caption)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
            Spacer()
            Button("I'm ready") { model.confirmPassGate(for: playerId) }
                .buttonStyle(.loungePrimary)
        }
        .padding(.horizontal, Lounge.Space.lg)
        .padding(.bottom, Lounge.Space.lg)
    }
}
