import Foundation

public enum UnoAction: Codable, Sendable, Equatable {
    /// `swapWith` is the hand-swap target when playing a 7 under Seven-O.
    case play(cardId: String, chosenColor: UnoColor?, swapWith: PlayerID? = nil)
    case draw
    case stopDrawing
    case pass
    case callUno
    /// Teams: give one card to your partner, once per turn. Your turn continues.
    case passCard(cardId: String)
    /// Flex: play an action card powered up, spending a full meter.
    case flexPlay(cardId: String, chosenColor: UnoColor?)

    private enum CodingKeys: String, CodingKey {
        case type, cardId, chosenColor, swapWith
    }

    private enum Kind: String, Codable {
        case play, draw, stopDrawing, pass, callUno, passCard, flexPlay
    }

    public func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        switch self {
        case .play(let cardId, let chosenColor, let swapWith):
            try c.encode(Kind.play, forKey: .type)
            try c.encode(cardId, forKey: .cardId)
            try c.encodeIfPresent(chosenColor, forKey: .chosenColor)
            try c.encodeIfPresent(swapWith, forKey: .swapWith)
        case .draw:
            try c.encode(Kind.draw, forKey: .type)
        case .stopDrawing:
            try c.encode(Kind.stopDrawing, forKey: .type)
        case .pass:
            try c.encode(Kind.pass, forKey: .type)
        case .callUno:
            try c.encode(Kind.callUno, forKey: .type)
        case .passCard(let cardId):
            try c.encode(Kind.passCard, forKey: .type)
            try c.encode(cardId, forKey: .cardId)
        case .flexPlay(let cardId, let chosenColor):
            try c.encode(Kind.flexPlay, forKey: .type)
            try c.encode(cardId, forKey: .cardId)
            try c.encodeIfPresent(chosenColor, forKey: .chosenColor)
        }
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        switch try c.decode(Kind.self, forKey: .type) {
        case .play:
            self = .play(
                cardId: try c.decode(String.self, forKey: .cardId),
                chosenColor: try c.decodeIfPresent(UnoColor.self, forKey: .chosenColor),
                swapWith: try c.decodeIfPresent(PlayerID.self, forKey: .swapWith)
            )
        case .draw:
            self = .draw
        case .stopDrawing:
            self = .stopDrawing
        case .pass:
            self = .pass
        case .callUno:
            self = .callUno
        case .passCard:
            self = .passCard(cardId: try c.decode(String.self, forKey: .cardId))
        case .flexPlay:
            self = .flexPlay(
                cardId: try c.decode(String.self, forKey: .cardId),
                chosenColor: try c.decodeIfPresent(UnoColor.self, forKey: .chosenColor)
            )
        }
    }
}
