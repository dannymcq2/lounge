import Foundation

public enum UnoDrawMode: String, Codable, Sendable, CaseIterable {
    /// Draw one card; turn ends.
    case drawOne
    /// Draw until a match, then must play it.
    case drawUntilMatchPlay
    /// Draw until a match; may keep drawing; player decides when to stop (and may play a match).
    case drawUntilMatchOptional
}

public enum UnoPreset: String, Codable, Sendable, CaseIterable {
    case classic
    case flip
    case noMercy
    case attack
    case teams
    case sevenO
    /// Not selectable until wild action cards (skip, draw 2, reverse, forced swap) exist.
    case allWild
    case custom

    /// Presets offered in the game picker.
    public static var selectable: [UnoPreset] {
        [.classic, .flip, .noMercy, .attack, .teams, .sevenO, .custom]
    }
}

public struct UnoRuleSet: Codable, Sendable, Equatable {
    public var preset: UnoPreset
    public var drawMode: UnoDrawMode
    public var startingHandSize: Int
    public var allowStackDrawTwo: Bool
    public var allowStackWildDrawFour: Bool
    public var forcePlayAfterDraw: Bool
    public var allWildDeck: Bool
    /// Playing a 7 swaps hands with a chosen player; playing a 0 passes every hand along the direction of play.
    public var sevenO: Bool
    /// A player holding a card identical (color and rank) to the top discard may play it out of turn.
    public var jumpIn: Bool
    /// Partners sit opposite each other (4 or 6 players); a partner going out wins for the team.
    public var teamPlay: Bool

    public init(
        preset: UnoPreset = .classic,
        drawMode: UnoDrawMode = .drawOne,
        startingHandSize: Int = 7,
        allowStackDrawTwo: Bool = false,
        allowStackWildDrawFour: Bool = false,
        forcePlayAfterDraw: Bool = false,
        allWildDeck: Bool = false,
        sevenO: Bool = false,
        jumpIn: Bool = false,
        teamPlay: Bool = false
    ) {
        self.preset = preset
        self.drawMode = drawMode
        self.startingHandSize = startingHandSize
        self.allowStackDrawTwo = allowStackDrawTwo
        self.allowStackWildDrawFour = allowStackWildDrawFour
        self.forcePlayAfterDraw = forcePlayAfterDraw
        self.allWildDeck = allWildDeck
        self.sevenO = sevenO
        self.jumpIn = jumpIn
        self.teamPlay = teamPlay
    }

    public var allowsStacking: Bool {
        allowStackDrawTwo || allowStackWildDrawFour
    }

    public static func preset(_ kind: UnoPreset, drawMode: UnoDrawMode = .drawOne) -> UnoRuleSet {
        switch kind {
        case .classic:
            return UnoRuleSet(preset: .classic, drawMode: drawMode)
        case .flip:
            return UnoRuleSet(preset: .flip, drawMode: drawMode)
        case .noMercy:
            return UnoRuleSet(
                preset: .noMercy,
                drawMode: drawMode,
                allowStackDrawTwo: true,
                allowStackWildDrawFour: true
            )
        case .attack:
            return UnoRuleSet(preset: .attack, drawMode: .drawUntilMatchOptional)
        case .teams:
            return UnoRuleSet(preset: .teams, drawMode: drawMode, teamPlay: true)
        case .sevenO:
            return UnoRuleSet(preset: .sevenO, drawMode: drawMode, sevenO: true)
        case .allWild:
            return UnoRuleSet(preset: .allWild, drawMode: drawMode, allWildDeck: true)
        case .custom:
            return UnoRuleSet(preset: .custom, drawMode: drawMode)
        }
    }

    public static func custom(
        drawMode: UnoDrawMode,
        stacking: Bool,
        sevenO: Bool,
        jumpIn: Bool
    ) -> UnoRuleSet {
        UnoRuleSet(
            preset: .custom,
            drawMode: drawMode,
            allowStackDrawTwo: stacking,
            allowStackWildDrawFour: stacking,
            sevenO: sevenO,
            jumpIn: jumpIn
        )
    }
}
