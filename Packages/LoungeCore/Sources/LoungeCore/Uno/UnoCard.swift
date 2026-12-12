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

    /// 56 cards: per color 1–7, two skips, one reverse, two draw twos; plus four wilds and four wild draw fours.
    /// Half the deck is action cards (vs. about 30% in the standard deck).
    public static func expressDeck() -> [UnoCard] {
        var cards: [UnoCard] = []
        for color in UnoColor.allCases {
            for rank in [UnoRank.one, .two, .three, .four, .five, .six, .seven] {
                cards.append(UnoCard(id: "x-\(color.rawValue)-\(rank.rawValue)", color: color, rank: rank))
            }
            for (rank, copies) in [(UnoRank.skip, 2), (.reverse, 1), (.drawTwo, 2)] {
                for copy in 1...copies {
                    cards.append(UnoCard(id: "x-\(color.rawValue)-\(rank.rawValue)-\(copy)", color: color, rank: rank))
                }
            }
        }
        for copy in 1...4 {
            cards.append(UnoCard(id: "x-wild-\(copy)", color: nil, rank: .wild))
            cards.append(UnoCard(id: "x-wild4-\(copy)", color: nil, rank: .wildDrawFour))
        }
        return cards
    }

    public static func deck(_ kind: UnoDeckKind) -> [UnoCard] {
        switch kind {
        case .standard: return standardDeck()
        case .express: return expressDeck()
        case .allWild: return (1...80).map { UnoCard(id: "aw-\($0)", color: nil, rank: .wild) }
        }
    }
}
