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
                .font(compact ? .caption2 : .caption)
            Text("\(wins)")
                .font(compact ? .caption2.weight(.semibold) : .caption.weight(.semibold))
                .monospacedDigit()
        }
        .padding(.horizontal, compact ? 6 : 8)
        .padding(.vertical, compact ? 3 : 4)
        .background(.ultraThinMaterial, in: Capsule())
        .accessibilityLabel("\(wins) wins")
    }
}
