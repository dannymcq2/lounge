import Foundation

public enum UnoAction: Codable, Sendable, Equatable {
    case play(cardId: String, chosenColor: UnoColor?)
    case draw
    case stopDrawing
    case pass
    case callUno

    private enum CodingKeys: String, CodingKey {
        case type, cardId, chosenColor
    }

    private enum Kind: String, Codable {
        case play, draw, stopDrawing, pass, callUno
    }

    public func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        switch self {
        case .play(let cardId, let chosenColor):
            try c.encode(Kind.play, forKey: .type)
            try c.encode(cardId, forKey: .cardId)
            try c.encodeIfPresent(chosenColor, forKey: .chosenColor)
        case .draw:
            try c.encode(Kind.draw, forKey: .type)
        case .stopDrawing:
            try c.encode(Kind.stopDrawing, forKey: .type)
        case .pass:
            try c.encode(Kind.pass, forKey: .type)
        case .callUno:
            try c.encode(Kind.callUno, forKey: .type)
        }
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        switch try c.decode(Kind.self, forKey: .type) {
        case .play:
            self = .play(
                cardId: try c.decode(String.self, forKey: .cardId),
                chosenColor: try c.decodeIfPresent(UnoColor.self, forKey: .chosenColor)
            )
        case .draw:
            self = .draw
        case .stopDrawing:
            self = .stopDrawing
        case .pass:
            self = .pass
        case .callUno:
            self = .callUno
        }
    }
}
