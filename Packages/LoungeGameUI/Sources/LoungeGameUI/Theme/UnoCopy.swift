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
        case .custom: return "Custom"
        }
    }

    var displayDescription: String {
        switch self {
        case .classic: return "Standard colors, skips, reverses, and wilds."
        case .flip: return "Light and dark sides with flipped rules mid-game."
        case .noMercy: return "Stacking draws and brutal penalties."
        case .attack: return "Hit the launcher instead of drawing: 0 to 8 cards."
        case .teams: return "Partners sit opposite and see each other’s hands. Give one card per turn; both must go out."
        case .express: return "Small deck, 5-card hands, quick rounds."
        case .sevenO: return "Sevens swap hands; zeros rotate every hand."
        case .allWild: return "Every card is wild; color calls every play."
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
    var displayTitle: String { rawValue.capitalized }
}

public extension UnoCard {
    var spokenName: String {
        let rankName: String
        switch rank {
        case .skip: rankName = "Skip"
        case .reverse: rankName = "Reverse"
        case .drawTwo: rankName = "Draw Two"
        case .wild: return "Wild"
        case .wildDrawFour: return "Wild Draw Four"
        default: rankName = rank.rawValue.capitalized
        }
        return "\(color?.displayTitle ?? "") \(rankName)"
    }
}
