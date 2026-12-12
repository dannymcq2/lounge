import SwiftUI
import LoungeCore

public struct SeatChip: View {
    public var name: String
    public var marker: SeatMarker
    public var wins: Int
    public var isActive: Bool
    public var handCount: Int?

    public init(name: String, marker: SeatMarker, wins: Int, isActive: Bool, handCount: Int? = nil) {
        self.name = name
        self.marker = marker
        self.wins = wins
        self.isActive = isActive
        self.handCount = handCount
    }

    public var body: some View {
        HStack(spacing: 8) {
            Circle()
                .fill(marker.color)
                .frame(width: 10, height: 10)
            VStack(alignment: .leading, spacing: 2) {
                Text(name)
                    .font(.subheadline.weight(.semibold))
                    .lineLimit(1)
                HStack(spacing: 6) {
                    TrophyBadge(wins: wins, compact: true)
                    if let handCount {
                        Text("\(handCount) cards")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                }
            }
            Spacer(minLength: 0)
        }
        .padding(10)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(.ultraThinMaterial)
                .overlay {
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .strokeBorder(isActive ? marker.color.opacity(0.9) : .clear, lineWidth: 2)
                }
        )
    }
}
