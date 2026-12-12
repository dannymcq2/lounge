import SwiftUI
import LoungeCore

public struct SeatChip: View {
    public var name: String
    public var marker: SeatMarker
    public var wins: Int
    public var isActive: Bool
    public var handCount: Int?
    public var compact: Bool
    public var isHost: Bool
    public var teamLabel: String?

    public init(
        name: String,
        marker: SeatMarker,
        wins: Int,
        isActive: Bool,
        handCount: Int? = nil,
        compact: Bool = false,
        isHost: Bool = false,
        teamLabel: String? = nil
    ) {
        self.name = name
        self.marker = marker
        self.wins = wins
        self.isActive = isActive
        self.handCount = handCount
        self.compact = compact
        self.isHost = isHost
        self.teamLabel = teamLabel
    }

    public var body: some View {
        Group {
            if compact {
                compactBody
            } else {
                fullBody
            }
        }
        .animation(Lounge.Motion.gentle, value: isActive)
    }

    /// Table seat: name on top, counts below. Active seat gets an accent ring.
    private var compactBody: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 6) {
                MarkerDot(marker.color, size: 8)
                Text(name)
                    .font(Lounge.Typeface.caption.weight(.semibold))
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
                if isHost { hostMark }
                Spacer(minLength: 0)
                if let teamLabel { team(teamLabel) }
            }
            HStack(spacing: 6) {
                TrophyBadge(wins: wins, compact: true)
                if let handCount {
                    HStack(spacing: 3) {
                        Image(systemName: "rectangle.portrait.fill")
                            .font(.system(size: 8))
                        Text("\(handCount)")
                            .monospacedDigit()
                    }
                    .font(.system(size: 11, weight: .semibold, design: .rounded))
                    .foregroundStyle(.secondary)
                    .accessibilityLabel("\(handCount) cards")
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .loungeSurface(radius: Lounge.Radius.sm, padding: 10, highlighted: isActive)
        .scaleEffect(isActive ? 1.02 : 1)
    }

    /// Lobby row: generous, single line.
    private var fullBody: some View {
        HStack(spacing: Lounge.Space.sm) {
            ZStack {
                Circle().fill(marker.color.opacity(0.2))
                Text(String(name.prefix(1)).uppercased())
                    .font(.system(size: 15, weight: .bold, design: .rounded))
                    .foregroundStyle(marker.color)
            }
            .frame(width: 36, height: 36)
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 6) {
                    Text(name)
                        .font(Lounge.Typeface.headline)
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)
                    if isHost { hostMark }
                }
                if isActive {
                    Text("You")
                        .font(Lounge.Typeface.caption)
                        .foregroundStyle(.secondary)
                }
            }
            Spacer(minLength: 0)
            if let teamLabel { team(teamLabel) }
            TrophyBadge(wins: wins, compact: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .loungeSurface(padding: Lounge.Space.sm)
    }

    private var hostMark: some View {
        Image(systemName: "crown.fill")
            .font(.system(size: 9, weight: .semibold))
            .foregroundStyle(SeatMarker.gold.color)
            .accessibilityLabel("Host")
    }

    private func team(_ label: String) -> some View {
        Text(label)
            .font(.system(size: 10, weight: .bold, design: .rounded))
            .padding(.horizontal, 6)
            .padding(.vertical, 2)
            .background(Color.primary.opacity(0.08), in: Capsule())
            .accessibilityLabel("Team \(label)")
    }
}
