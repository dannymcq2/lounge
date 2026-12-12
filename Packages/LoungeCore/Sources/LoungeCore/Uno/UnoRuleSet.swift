import Foundation

public enum UnoDrawMode: String, Codable, Sendable, CaseIterable {
    /// Draw one card; turn ends.
    case drawOne
    /// Draw until a match, then must play it.
    case drawUntilMatchPlay
    /// Draw until a match; may keep drawing; player decides when to stop (and may play a match).
    case drawUntilMatchOptional
}

public enum UnoDeckKind: String, Codable, Sendable {
    /// 108 cards.
    case standard
    /// 56 cards with a higher share of action cards.
    case express
    /// 168 cards with heavy draws, skip everyone, discard all, and color roulette.
    case noMercy
    /// Every card is wild (plain, skip, reverse, draw 2, draw 4, swap); colors don't matter.
    case allWild
    /// 112 two-sided cards; a flip card turns everything to the other side.
    case flip
}

public enum UnoPreset: String, Codable, Sendable, CaseIterable {
    case classic
    case flip
    case noMercy
    case attack
    case teams
    case sevenO
    case express
    case allWild
    case flex
    case custom

    /// Presets offered in the game picker.
    public static var selectable: [UnoPreset] {
        [.classic, .flip, .noMercy, .attack, .teams, .sevenO, .express, .allWild, .flex, .custom]
    }
}

public struct UnoRuleSet: Codable, Sendable, Equatable {
    public var preset: UnoPreset
    public var drawMode: UnoDrawMode
    public var startingHandSize: Int
    public var allowStackDrawTwo: Bool
    public var allowStackWildDrawFour: Bool
    public var forcePlayAfterDraw: Bool
    public var deck: UnoDeckKind
    /// Playing a 7 swaps hands with a chosen player; playing a 0 passes every hand along the direction of play.
    public var sevenO: Bool
    /// A player holding a card identical (color and rank) to the top discard may play it out of turn.
    public var jumpIn: Bool
    /// Partners sit opposite each other (4 or 6 players). Both partners must go out to win,
    /// and each turn a player may pass one card to their partner.
    public var teamPlay: Bool
    /// Drawing fires the launcher instead: a random 0–8 cards, then the turn ends. Overrides `drawMode`.
    public var launcher: Bool
    /// Any draw card stacks on a pending draw if it draws at least as many as the card on top.
    public var allowStackAnyDraw: Bool
    /// A player reaching this many cards is knocked out (their hand goes under the draw pile).
    public var mercyLimit: Int?
    /// Each card played charges a meter; when full, an action card can be played powered up.
    public var flex: Bool

    /// Plays needed to fill the Flex meter.
    public static let flexCharge = 3

    public init(
        preset: UnoPreset = .classic,
        drawMode: UnoDrawMode = .drawOne,
        startingHandSize: Int = 7,
        allowStackDrawTwo: Bool = false,
        allowStackWildDrawFour: Bool = false,
        forcePlayAfterDraw: Bool = false,
        deck: UnoDeckKind = .standard,
        sevenO: Bool = false,
        jumpIn: Bool = false,
        teamPlay: Bool = false,
        launcher: Bool = false,
        allowStackAnyDraw: Bool = false,
        mercyLimit: Int? = nil,
        flex: Bool = false
    ) {
        self.preset = preset
        self.drawMode = drawMode
        self.startingHandSize = startingHandSize
        self.allowStackDrawTwo = allowStackDrawTwo
        self.allowStackWildDrawFour = allowStackWildDrawFour
        self.forcePlayAfterDraw = forcePlayAfterDraw
        self.deck = deck
        self.sevenO = sevenO
        self.jumpIn = jumpIn
        self.teamPlay = teamPlay
        self.launcher = launcher
        self.allowStackAnyDraw = allowStackAnyDraw
        self.mercyLimit = mercyLimit
        self.flex = flex
    }

    public var allowsStacking: Bool {
        allowStackDrawTwo || allowStackWildDrawFour || allowStackAnyDraw
    }

    /// All Wild has no colors, so wilds never ask for one.
    public var usesColors: Bool { deck != .allWild }

    public static func preset(_ kind: UnoPreset, drawMode: UnoDrawMode = .drawOne) -> UnoRuleSet {
        switch kind {
        case .classic:
            return UnoRuleSet(preset: .classic, drawMode: drawMode)
        case .flip:
            return UnoRuleSet(preset: .flip, drawMode: drawMode, deck: .flip)
        case .flex:
            return UnoRuleSet(preset: .flex, drawMode: drawMode, flex: true)
        case .noMercy:
            return UnoRuleSet(
                preset: .noMercy,
                drawMode: .drawUntilMatchPlay,
                deck: .noMercy,
                sevenO: true,
                allowStackAnyDraw: true,
                mercyLimit: 25
            )
        case .attack:
            return UnoRuleSet(preset: .attack, drawMode: drawMode, launcher: true)
        case .teams:
            return UnoRuleSet(preset: .teams, drawMode: drawMode, teamPlay: true)
        case .sevenO:
            return UnoRuleSet(preset: .sevenO, drawMode: drawMode, sevenO: true)
        case .express:
            return UnoRuleSet(preset: .express, drawMode: drawMode, startingHandSize: 5, deck: .express)
        case .allWild:
            return UnoRuleSet(preset: .allWild, drawMode: drawMode, deck: .allWild)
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
