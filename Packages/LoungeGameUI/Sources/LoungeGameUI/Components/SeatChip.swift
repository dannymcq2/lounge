import SwiftUI
import LoungeCore

public struct SeatChip: View {
    public var name: String
    public var marker: SeatMarker
    public var wins: Int
    public var isActive: Bool
    public var handCount: Int?
    public var knockedOut: Bool
    public var flexReady: Bool
    public var compact: Bool
    public var isHost: Bool
    public var teamLabel: String?

    public init(
        name: String,
        marker: SeatMarker,
        wins: Int,
        isActive: Bool,
        handCount: Int? = nil,
        knockedOut: Bool = false,
        flexReady: Bool = false,
        compact: Bool = false,
        isHost: Bool = false,
        teamLabel: String? = nil
    ) {
        self.name = name
        self.marker = marker
        self.wins = wins
        self.isActive = isActive
        self.handCount = handCount
        self.knockedOut = knockedOut
        self.flexReady = flexReady
        self.compact = compact
        self.isHost = isHost
        self.teamLabel = teamLabel
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: compact ? 4 : 6) {
            HStack(spacing: 6) {
                Circle()
                    .fill(marker.color)
                    .frame(width: compact ? 8 : 10, height: compact ? 8 : 10)
                Text(name)
                    .font(compact ? .caption.weight(.semibold) : .subheadline.weight(.semibold))
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
                if isHost {
                    Image(systemName: "crown.fill")
                        .font(.caption2)
                        .foregroundStyle(SeatMarker.gold.color)
                        .accessibilityLabel("Host")
                }
                if flexReady {
                    Image(systemName: "bolt.fill")
                        .font(.caption2)
                        .foregroundStyle(SeatMarker.gold.color)
                        .accessibilityLabel("Flex ready")
                }
                Spacer(minLength: 0)
                if let teamLabel {
                    Text(teamLabel)
                        .font(.caption2.weight(.bold))
                        .padding(.horizontal, 5)
                        .padding(.vertical, 1)
                        .background(.secondary.opacity(0.25), in: Capsule())
                        .accessibilityLabel("Team \(teamLabel)")
                }
            }
            HStack(spacing: 6) {
                TrophyBadge(wins: wins, compact: true)
                if knockedOut {
                    Text("Knocked out")
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(.red)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                } else if let handCount {
                    Text(handCount == 0 ? "Out" : handCount == 1 ? "1 card" : "\(handCount) cards")
                        .font(.caption2.monospacedDigit())
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                }
            }
        }
        .padding(compact ? 8 : 10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .opacity(knockedOut ? 0.55 : 1)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(.ultraThinMaterial)
                .overlay {
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .strokeBorder(isActive ? marker.color.opacity(0.9) : .clear, lineWidth: 2)
                }
        )
    }
}
