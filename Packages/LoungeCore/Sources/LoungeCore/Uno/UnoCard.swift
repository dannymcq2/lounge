import Foundation

public enum UnoColor: String, Codable, Sendable, CaseIterable, Equatable {
    case red, yellow, green, blue
}

public enum UnoRank: String, Codable, Sendable, Equatable {
    case zero, one, two, three, four, five, six, seven, eight, nine
    case skip, reverse, drawTwo
    case wild, wildDrawFour

    public var isWild: Bool {
        self == .wild || self == .wildDrawFour
    }

    public var isAction: Bool {
        switch self {
        case .skip, .reverse, .drawTwo, .wild, .wildDrawFour: return true
        default: return false
        }
    }
}

public struct UnoCard: Codable, Sendable, Hashable, Equatable, Identifiable {
    public var id: String
    public var color: UnoColor?
    public var rank: UnoRank

    public init(id: String, color: UnoColor?, rank: UnoRank) {
        self.id = id
        self.color = color
        self.rank = rank
    }

    public var isWild: Bool { rank.isWild }

    public func matches(top: UnoCard, currentColor: UnoColor) -> Bool {
        if isWild { return true }
        if let color, color == currentColor { return true }
        return rank == top.rank
    }
}

public enum UnoDeckFactory {
    /// Standard 108-card Uno deck with stable IDs for tests.
    public static func standardDeck() -> [UnoCard] {
        var cards: [UnoCard] = []
        var serial = 0
        func nextID(_ label: String) -> String {
            serial += 1
            return "\(label)-\(serial)"
        }

        for color in UnoColor.allCases {
            cards.append(UnoCard(id: nextID("\(color.rawValue)-0"), color: color, rank: .zero))
            for rank in [UnoRank.one, .two, .three, .four, .five, .six, .seven, .eight, .nine] {
                for copy in 1...2 {
                    cards.append(UnoCard(id: nextID("\(color.rawValue)-\(rank.rawValue)-\(copy)"), color: color, rank: rank))
                }
            }
            for rank in [UnoRank.skip, .reverse, .drawTwo] {
                for copy in 1...2 {
                    cards.append(UnoCard(id: nextID("\(color.rawValue)-\(rank.rawValue)-\(copy)"), color: color, rank: rank))
                }
            }
        }
        for copy in 1...4 {
            cards.append(UnoCard(id: nextID("wild-\(copy)"), color: nil, rank: .wild))
            cards.append(UnoCard(id: nextID("wild4-\(copy)"), color: nil, rank: .wildDrawFour))
        }
        return cards
    }
}
