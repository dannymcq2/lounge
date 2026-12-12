import LoungeCore

public extension UnoPreset {
    var displayTitle: String {
        switch self {
        case .classic: return "Classic"
        case .flip: return "Flip"
        case .noMercy: return "No Mercy"
        case .attack: return "Attack"
        case .allWild: return "All Wild"
        case .minimalista: return "Minimalista"
        case .custom: return "Custom"
        }
    }

    var displayDescription: String {
        switch self {
        case .classic: return "Standard colors, skips, reverses, and wilds."
        case .flip: return "Light and dark sides with flipped rules mid-game."
        case .noMercy: return "Stacking draws and brutal penalties."
        case .attack: return "Keep drawing until you find a play — party chaos."
        case .allWild: return "Every card is wild; color calls every play."
        case .minimalista: return "Smaller hands and a simpler table."
        case .custom: return "Host toggles individual rules."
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
