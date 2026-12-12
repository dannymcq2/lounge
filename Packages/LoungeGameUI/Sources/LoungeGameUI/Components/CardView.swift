import SwiftUI
import LoungeCore

public struct CardView: View {
    public var card: UnoCard?
    public var faceDown: Bool
    public var width: CGFloat

    public init(card: UnoCard?, faceDown: Bool = false, width: CGFloat = 64) {
        self.card = card
        self.faceDown = faceDown
        self.width = width
    }

    private var height: CGFloat { width * 1.45 }

    public var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(faceDown || card == nil ? Color(red: 0.12, green: 0.18, blue: 0.28) : color(for: card))
            if faceDown || card == nil {
                Text(LoungeBrand.shortMark)
                    .font(.caption.weight(.bold))
                    .foregroundStyle(.white.opacity(0.85))
            } else if let card {
                VStack(spacing: 4) {
                    Text(label(for: card.rank))
                        .font(.headline.weight(.bold))
                    if let c = card.color {
                        Text(c.rawValue.capitalized)
                            .font(.caption2)
                    } else {
                        Text("Wild")
                            .font(.caption2)
                    }
                }
                .foregroundStyle(.white)
                .padding(6)
            }
        }
        .frame(width: width, height: height)
        .overlay {
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .strokeBorder(.white.opacity(0.25), lineWidth: 1)
        }
        .shadow(color: .black.opacity(0.18), radius: 4, y: 2)
    }

    private func color(for card: UnoCard?) -> Color {
        guard let card else { return .gray }
        switch card.color {
        case .red: return Color(red: 0.85, green: 0.22, blue: 0.20)
        case .yellow: return Color(red: 0.90, green: 0.72, blue: 0.15)
        case .green: return Color(red: 0.20, green: 0.62, blue: 0.35)
        case .blue: return Color(red: 0.20, green: 0.42, blue: 0.85)
        case nil: return Color(red: 0.15, green: 0.15, blue: 0.18)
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

enum LoungeBrand {
    static let shortMark = "L"
}
