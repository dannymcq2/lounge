import Foundation

public enum UnoColor: String, Codable, Sendable, CaseIterable, Equatable {
    case red, yellow, green, blue
}

public enum UnoRank: String, Codable, Sendable, Equatable {
    case zero, one, two, three, four, five, six, seven, eight, nine
    case skip, reverse, drawTwo
    case wild, wildDrawFour
    // No Mercy
    case drawFour, skipEveryone, discardAll
    case wildReverseDrawFour, wildDrawSix, wildDrawTen, wildColorRoulette
    // All Wild
    case wildSkip, wildReverse, wildDrawTwo, wildSwap
    // Flip
    case drawOne, drawFive, flip, wildDrawColor

    public var isWild: Bool {
        switch self {
        case .wild, .wildDrawFour, .wildReverseDrawFour, .wildDrawSix, .wildDrawTen, .wildColorRoulette,
             .wildSkip, .wildReverse, .wildDrawTwo, .wildSwap, .wildDrawColor:
            return true
        default:
            return false
        }
    }

    public var isAction: Bool {
        switch self {
        case .zero, .one, .two, .three, .four, .five, .six, .seven, .eight, .nine: return false
        default: return true
        }
    }

    /// Cards the next player must take (and that can be stacked); 0 for everything else.
    public var drawValue: Int {
        switch self {
        case .drawOne: return 1
        case .drawFive: return 5
        case .drawTwo, .wildDrawTwo: return 2
        case .drawFour, .wildDrawFour, .wildReverseDrawFour: return 4
        case .wildDrawSix: return 6
        case .wildDrawTen: return 10
        default: return 0
        }
    }
}

/// One printed side of a two-sided (Flip) card.
public struct UnoFace: Codable, Sendable, Hashable {
    public var color: UnoColor?
    public var rank: UnoRank

    public init(color: UnoColor?, rank: UnoRank) {
        self.color = color
        self.rank = rank
    }
}

public struct UnoCard: Codable, Sendable, Hashable, Equatable, Identifiable {
    public var id: String
    public var color: UnoColor?
    public var rank: UnoRank
    /// Flip only: the face currently turned away. `color` and `rank` always describe the side in play.
    public var otherSide: UnoFace?

    public init(id: String, color: UnoColor?, rank: UnoRank, otherSide: UnoFace? = nil) {
        self.id = id
        self.color = color
        self.rank = rank
        self.otherSide = otherSide
    }

    public var isWild: Bool { rank.isWild }

    /// The same card turned over; cards without a second side stay as they are.
    public func flipped() -> UnoCard {
        guard let otherSide else { return self }
        return UnoCard(id: id, color: otherSide.color, rank: otherSide.rank, otherSide: UnoFace(color: color, rank: rank))
    }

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

    /// 168 cards. Per color: two each of 0–9, 2 draw twos, 2 draw fours, 3 skips, 2 skip everyones,
    /// 4 reverses, 3 discard alls. Plus 8 wild reverse draw fours, 4 wild draw sixes, 4 wild draw tens,
    /// and 8 color roulettes.
    public static func noMercyDeck() -> [UnoCard] {
        var cards: [UnoCard] = []
        let numbers: [UnoRank] = [.zero, .one, .two, .three, .four, .five, .six, .seven, .eight, .nine]
        let actions: [(UnoRank, Int)] = [
            (.drawTwo, 2), (.drawFour, 2), (.skip, 3), (.skipEveryone, 2), (.reverse, 4), (.discardAll, 3),
        ]
        for color in UnoColor.allCases {
            for rank in numbers {
                for copy in 1...2 {
                    cards.append(UnoCard(id: "nm-\(color.rawValue)-\(rank.rawValue)-\(copy)", color: color, rank: rank))
                }
            }
            for (rank, copies) in actions {
                for copy in 1...copies {
                    cards.append(UnoCard(id: "nm-\(color.rawValue)-\(rank.rawValue)-\(copy)", color: color, rank: rank))
                }
            }
        }
        let wilds: [(UnoRank, Int)] = [
            (.wildReverseDrawFour, 8), (.wildDrawSix, 4), (.wildDrawTen, 4), (.wildColorRoulette, 8),
        ]
        for (rank, copies) in wilds {
            for copy in 1...copies {
                cards.append(UnoCard(id: "nm-\(rank.rawValue)-\(copy)", color: nil, rank: rank))
            }
        }
        return cards
    }

    /// 80 colorless cards; every card plays on anything.
    public static func allWildDeck() -> [UnoCard] {
        let mix: [(UnoRank, Int)] = [
            (.wild, 20), (.wildSkip, 16), (.wildReverse, 12), (.wildDrawTwo, 16), (.wildDrawFour, 8), (.wildSwap, 8),
        ]
        return mix.flatMap { rank, copies in
            (1...copies).map { UnoCard(id: "aw-\(rank.rawValue)-\($0)", color: nil, rank: rank) }
        }
    }

    /// 112 two-sided cards, light side up. Each side per color: two each of 1–9, two flips, two reverses,
    /// plus two draw ones and two skips (light) or two draw fives and two skip everyones (dark).
    /// Each side also has 4 wilds, plus 4 wild draw twos (light) or 4 wild draw colors (dark).
    /// Which dark face backs which light face depends on `pairingSeed`.
    public static func flipDeck(pairingSeed: UInt64) -> [UnoCard] {
        func side(_ actions: [(UnoRank, Int)], _ wildAction: UnoRank) -> [UnoFace] {
            var faces: [UnoFace] = []
            for color in UnoColor.allCases {
                for rank in [UnoRank.one, .two, .three, .four, .five, .six, .seven, .eight, .nine] {
                    faces += [UnoFace(color: color, rank: rank), UnoFace(color: color, rank: rank)]
                }
                for (rank, copies) in actions {
                    faces += Array(repeating: UnoFace(color: color, rank: rank), count: copies)
                }
            }
            faces += Array(repeating: UnoFace(color: nil, rank: .wild), count: 4)
            faces += Array(repeating: UnoFace(color: nil, rank: wildAction), count: 4)
            return faces
        }
        let light = side([(.drawOne, 2), (.reverse, 2), (.skip, 2), (.flip, 2)], .wildDrawTwo)
        var dark = side([(.drawFive, 2), (.reverse, 2), (.skipEveryone, 2), (.flip, 2)], .wildDrawColor)
        SeededShuffle.shuffle(&dark, seed: pairingSeed)
        return zip(light, dark).enumerated().map { index, faces in
            UnoCard(id: "fl-\(index + 1)", color: faces.0.color, rank: faces.0.rank, otherSide: faces.1)
        }
    }

    public static func deck(_ kind: UnoDeckKind, seed: UInt64 = 0) -> [UnoCard] {
        switch kind {
        case .standard: return standardDeck()
        case .express: return expressDeck()
        case .noMercy: return noMercyDeck()
        case .allWild: return allWildDeck()
        case .flip: return flipDeck(pairingSeed: seed ^ 0xF11F_F11F_F11F_F11F)
        }
    }
}
