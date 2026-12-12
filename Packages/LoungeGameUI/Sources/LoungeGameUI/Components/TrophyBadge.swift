import SwiftUI
import LoungeCore

public struct TrophyBadge: View {
    public var wins: Int
    public var compact: Bool

    public init(wins: Int, compact: Bool = false) {
        self.wins = wins
        self.compact = compact
    }

    public var body: some View {
        HStack(spacing: 4) {
            Image(systemName: "trophy.fill")
                .font(.system(size: compact ? 9 : 11, weight: .semibold))
                .foregroundStyle(SeatMarker.gold.color)
            Text("\(wins)")
                .font(.system(size: compact ? 11 : 13, weight: .semibold, design: .rounded))
                .monospacedDigit()
        }
        .padding(.horizontal, compact ? 7 : 10)
        .padding(.vertical, compact ? 3 : 5)
        .background(Color.primary.opacity(0.06), in: Capsule())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(wins) wins")
    }
}
