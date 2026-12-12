import LoungeCore

public extension UnoPreset {
    var displayTitle: String {
        switch self {
        case .classic: return "Classic"
        case .flip: return "Flip"
        case .noMercy: return "No Mercy"
        case .attack: return "Attack"
        case .teams: return "Teams"
        case .sevenO: return "Seven-O"
        case .allWild: return "All Wild"
        case .express: return "Express"
        case .flex: return "Flex"
        case .custom: return "Custom"
        }
    }

    var displayDescription: String {
        switch self {
        case .classic: return "Standard colors, skips, reverses, and wilds."
        case .flip: return "Two-sided cards. A Flip card turns everything to the dark side: Draw 5, Skip Everyone, Wild Draw Color."
        case .noMercy: return "+6 and +10 cards, stack any draw, 7s and 0s swap. Reach 25 cards and you’re out."
        case .attack: return "Hit the launcher instead of drawing: 0 to 8 cards."
        case .teams: return "Partners sit opposite and see each other’s hands. Give one card per turn; both must go out."
        case .express: return "Small deck, 5-card hands, quick rounds."
        case .sevenO: return "Sevens swap hands; zeros rotate every hand."
        case .allWild: return "Every card is wild: skips, reverses, draws, and hand swaps."
        case .flex: return "Every card you play charges your meter. When it’s full, power up an action card: Skip skips everyone, Draw 2 hits everyone."
        case .custom: return "Host toggles stacking, Seven-O, and Jump-In."
        }
    }
}

public extension UnoDrawMode {
    var displayTitle: String {
        switch self {
        case .drawOne: return "Draw 1"
        case .drawUntilMatchPlay: return "Draw until match, play"
        case .drawUntilMatchOptional: return "Draw until match, keep drawing if you want"
        }
    }
}

public extension UnoColor {
    var displayTitle: String { displayTitle(dark: false) }

    func displayTitle(dark: Bool) -> String {
        guard dark else { return rawValue.capitalized }
        switch self {
        case .red: return "Pink"
        case .yellow: return "Teal"
        case .green: return "Orange"
        case .blue: return "Purple"
        }
    }
}

public extension UnoCard {
    var spokenName: String { spokenName(dark: false) }

    func spokenName(dark: Bool) -> String {
        let rankName: String
        switch rank {
        case .skip: rankName = "Skip"
        case .reverse: rankName = "Reverse"
        case .drawTwo: rankName = "Draw Two"
        case .drawFour: rankName = "Draw Four"
        case .skipEveryone: rankName = "Skip Everyone"
        case .discardAll: rankName = "Discard All"
        case .wild: return "Wild"
        case .wildDrawFour: return "Wild Draw Four"
        case .wildReverseDrawFour: return "Wild Reverse Draw Four"
        case .wildDrawSix: return "Wild Draw Six"
        case .wildDrawTen: return "Wild Draw Ten"
        case .wildColorRoulette: return "Wild Color Roulette"
        case .wildSkip: return "Wild Skip"
        case .wildReverse: return "Wild Reverse"
        case .wildDrawTwo: return "Wild Draw Two"
        case .wildSwap: return "Wild Swap Hands"
        case .drawOne: rankName = "Draw One"
        case .drawFive: rankName = "Draw Five"
        case .flip: rankName = "Flip"
        case .wildDrawColor: return "Wild Draw Color"
        default: rankName = rank.rawValue.capitalized
        }
        return "\(color?.displayTitle(dark: dark) ?? "") \(rankName)"
    }
}
