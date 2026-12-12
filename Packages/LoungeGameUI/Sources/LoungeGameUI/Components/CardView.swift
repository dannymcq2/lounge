import SwiftUI
import LoungeCore

public extension UnoColor {
    var swatch: Color {
        switch self {
        case .red: return Color(red: 0.85, green: 0.22, blue: 0.20)
        case .yellow: return Color(red: 0.90, green: 0.72, blue: 0.15)
        case .green: return Color(red: 0.20, green: 0.62, blue: 0.35)
        case .blue: return Color(red: 0.20, green: 0.42, blue: 0.85)
        }
    }
}

public struct CardView: View {
    public var card: UnoCard?
    public var faceDown: Bool
    public var width: CGFloat
    /// Paints a wild in the color its player called.
    public var wildColor: UnoColor?

    public init(card: UnoCard?, faceDown: Bool = false, width: CGFloat = 64, wildColor: UnoColor? = nil) {
        self.card = card
        self.faceDown = faceDown
        self.width = width
        self.wildColor = wildColor
    }

    private var height: CGFloat { width * 1.5 }
    private var cornerRadius: CGFloat { width * 0.16 }

    private var shownColor: UnoColor? {
        guard let card else { return nil }
        return card.isWild ? wildColor : card.color
    }

    public var body: some View {
        Group {
            if faceDown || card == nil {
                CardBack(width: width, cornerRadius: cornerRadius)
            } else if let card {
                face(card)
            }
        }
        .frame(width: width, height: height)
        .shadow(color: .black.opacity(0.18), radius: 4, y: 2)
    }

    private func face(_ card: UnoCard) -> some View {
        ZStack {
            RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                .fill(shownColor?.swatch ?? Color(red: 0.15, green: 0.15, blue: 0.18))
            VStack(spacing: 2) {
                Text(label(for: card.rank))
                    .font(.system(size: width * 0.28, weight: .bold, design: .rounded))
                    .minimumScaleFactor(0.7)
                    .lineLimit(1)
                Text(shownColor?.displayTitle ?? wildName(for: card.rank))
                    .font(.system(size: max(8, width * 0.14), weight: .semibold, design: .rounded))
                    .minimumScaleFactor(0.5)
                    .lineLimit(1)
                    .allowsTightening(true)
            }
            .padding(.horizontal, 4)
            .padding(.vertical, 6)
            Text(label(for: card.rank))
                .font(.system(size: width * 0.16, weight: .bold, design: .rounded))
                .padding(.leading, width * 0.08)
                .padding(.top, width * 0.06)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        }
        .foregroundStyle(shownColor == .yellow ? Color(red: 0.18, green: 0.14, blue: 0.05) : .white)
        .overlay {
            RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                .strokeBorder(.white.opacity(0.25), lineWidth: 1)
        }
    }

    private func label(for rank: UnoRank) -> String {
        switch rank {
        case .zero: return "0"
        case .one: return "1"
        case .two: return "2"
        case .three: return "3"
        case .four: return "4"
        case .five: return "5"
        case .six: return "6"
        case .seven: return "7"
        case .eight: return "8"
        case .nine: return "9"
        case .skip, .wildSkip: return "⊘"
        case .reverse, .wildReverse: return "⇄"
        case .drawTwo, .wildDrawTwo: return "+2"
        case .wild: return "W"
        case .wildDrawFour, .drawFour: return "+4"
        case .skipEveryone: return "⊘⊘"
        case .discardAll: return "ALL"
        case .wildReverseDrawFour: return "⇄+4"
        case .wildDrawSix: return "+6"
        case .wildDrawTen: return "+10"
        case .wildColorRoulette: return "?"
        case .wildSwap: return "⇆"
        }
    }

    private func wildName(for rank: UnoRank) -> String {
        switch rank {
        case .wildColorRoulette: return "Roulette"
        case .wildSwap: return "Swap"
        case .wildSkip: return "Skip"
        case .wildReverse: return "Reverse"
        case .wildDrawTwo: return "Draw 2"
        default: return "Wild"
        }
    }
}

/// Classic back: white rim, black field, tilted red oval with the four suit colors.
struct CardBack: View {
    var width: CGFloat
    var cornerRadius: CGFloat

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                .fill(.white)
            RoundedRectangle(cornerRadius: cornerRadius * 0.75, style: .continuous)
                .fill(Color(red: 0.08, green: 0.08, blue: 0.10))
                .padding(width * 0.06)
            Ellipse()
                .fill(UnoColor.red.swatch)
                .frame(width: width * 0.62, height: width * 1.05)
                .rotationEffect(.degrees(28))
            HStack(spacing: width * 0.03) {
                ForEach(UnoColor.allCases, id: \.self) { color in
                    Circle()
                        .fill(color == .red ? .white : color.swatch)
                        .frame(width: width * 0.1, height: width * 0.1)
                }
            }
            .rotationEffect(.degrees(-28))
        }
        .accessibilityLabel("Draw pile")
    }
}
