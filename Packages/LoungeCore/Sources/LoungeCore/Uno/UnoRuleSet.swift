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
    case allWild
    case minimalista
    case custom
}

public struct UnoRuleSet: Codable, Sendable, Equatable {
    public var preset: UnoPreset
    public var drawMode: UnoDrawMode
    public var startingHandSize: Int
    public var allowStackDrawTwo: Bool
    public var allowStackWildDrawFour: Bool
    public var forcePlayAfterDraw: Bool
    public var allWildDeck: Bool

    public init(
        preset: UnoPreset = .classic,
        drawMode: UnoDrawMode = .drawOne,
        startingHandSize: Int = 7,
        allowStackDrawTwo: Bool = false,
        allowStackWildDrawFour: Bool = false,
        forcePlayAfterDraw: Bool = false,
        allWildDeck: Bool = false
    ) {
        self.preset = preset
        self.drawMode = drawMode
        self.startingHandSize = startingHandSize
        self.allowStackDrawTwo = allowStackDrawTwo
        self.allowStackWildDrawFour = allowStackWildDrawFour
        self.forcePlayAfterDraw = forcePlayAfterDraw
        self.allWildDeck = allWildDeck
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
        case .allWild:
            return UnoRuleSet(preset: .allWild, drawMode: drawMode, allWildDeck: true)
        case .minimalista:
            return UnoRuleSet(preset: .minimalista, drawMode: .drawOne, startingHandSize: 5)
        case .custom:
            return UnoRuleSet(preset: .custom, drawMode: drawMode)
        }
    }
}
