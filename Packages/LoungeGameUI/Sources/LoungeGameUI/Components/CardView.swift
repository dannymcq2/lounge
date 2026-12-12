import SwiftUI
import LoungeCore

public extension UnoColor {
    var swatch: Color {
        switch self {
        case .red: return Color(hex: 0xE8605A)
        case .yellow: return Color(hex: 0xF2C04A)
        case .green: return Color(hex: 0x45B183)
        case .blue: return Color(hex: 0x4D7FDB)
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
        .shadow(color: .black.opacity(0.12), radius: 8, y: 4)
    }

    private func face(_ card: UnoCard) -> some View {
        ZStack {
            RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                .fill(shownColor?.swatch ?? Color(hex: 0x262B33))
            // Soft top-light so faces read as objects, not flat tiles.
            RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                .fill(LinearGradient(colors: [.white.opacity(0.22), .clear], startPoint: .top, endPoint: .center))
            if shownColor == nil {
                WildRing(width: width)
            }
            VStack(spacing: 2) {
                Text(label(for: card.rank))
                    .font(.system(size: width * 0.28, weight: .bold, design: .rounded))
                    .minimumScaleFactor(0.7)
                    .lineLimit(1)
                Text(shownColor?.displayTitle ?? "Wild")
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
        .foregroundStyle(shownColor == .yellow ? Color(hex: 0x3A2E0C) : .white)
        .overlay {
            RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                .strokeBorder(.white.opacity(0.35), lineWidth: 1)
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
        case .skip: return "⊘"
        case .reverse: return "⇄"
        case .drawTwo: return "+2"
        case .wild: return "W"
        case .wildDrawFour: return "+4"
        }
    }
}

/// Unchosen wild: a faint ring of the four colors behind the label.
private struct WildRing: View {
    var width: CGFloat

    var body: some View {
        Circle()
            .strokeBorder(
                AngularGradient(colors: UnoColor.allCases.map(\.swatch) + [UnoColor.red.swatch], center: .center),
                lineWidth: width * 0.06
            )
            .frame(width: width * 0.7, height: width * 0.7)
            .opacity(0.9)
    }
}

/// Calm back: deep ink field, hairline inset, four soft color dots in a rounded square.
struct CardBack: View {
    var width: CGFloat
    var cornerRadius: CGFloat

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                .fill(LinearGradient(colors: [Color(hex: 0x2E3742), Color(hex: 0x1C222A)], startPoint: .top, endPoint: .bottom))
            RoundedRectangle(cornerRadius: cornerRadius * 0.7, style: .continuous)
                .strokeBorder(.white.opacity(0.12), lineWidth: 1)
                .padding(width * 0.07)
            RoundedRectangle(cornerRadius: width * 0.1, style: .continuous)
                .fill(.white.opacity(0.06))
                .frame(width: width * 0.42, height: width * 0.42)
            let dot = width * 0.1
            VStack(spacing: dot * 0.5) {
                HStack(spacing: dot * 0.5) {
                    Circle().fill(UnoColor.red.swatch).frame(width: dot, height: dot)
                    Circle().fill(UnoColor.yellow.swatch).frame(width: dot, height: dot)
                }
                HStack(spacing: dot * 0.5) {
                    Circle().fill(UnoColor.blue.swatch).frame(width: dot, height: dot)
                    Circle().fill(UnoColor.green.swatch).frame(width: dot, height: dot)
                }
            }
        }
        .overlay {
            RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                .strokeBorder(.white.opacity(0.18), lineWidth: 1)
        }
        .accessibilityLabel("Draw pile")
    }
}
