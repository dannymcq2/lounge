import SwiftUI
import LoungeCore

/// Per-player table themes. Raw values are persisted: rename titles freely, never cases.
public enum BackgroundTheme: String, Codable, Sendable, CaseIterable, Identifiable {
    case mist
    case sand
    case dusk
    case grove
    case ember
    case ink

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .mist: return "Mist"
        case .sand: return "Sand"
        case .dusk: return "Dusk"
        case .grove: return "Grove"
        case .ember: return "Ember"
        case .ink: return "Ink"
        }
    }

    /// Canvas wash, top to bottom.
    private var stops: (Color, Color) {
        switch self {
        case .mist: return (Color(hex: 0xEEF6F3), Color(hex: 0xDDEAF1))
        case .sand: return (Color(hex: 0xF8F3EC), Color(hex: 0xEFE4D6))
        case .dusk: return (Color(hex: 0x2B3050), Color(hex: 0x3A3352))
        case .grove: return (Color(hex: 0x1F3B35), Color(hex: 0x152B26))
        case .ember: return (Color(hex: 0x3B2925), Color(hex: 0x271B1D))
        case .ink: return (Color(hex: 0x141922), Color(hex: 0x1B212B))
        }
    }

    /// Two soft glows that float behind content.
    var glows: (Color, Color) {
        switch self {
        case .mist: return (Color(hex: 0xBDE7D9, opacity: 0.85), Color(hex: 0xD8D4F3, opacity: 0.8))
        case .sand: return (Color(hex: 0xF7D6C1, opacity: 0.75), Color(hex: 0xD9E7CF, opacity: 0.8))
        case .dusk: return (Color(hex: 0x6466A6, opacity: 0.55), Color(hex: 0x8A6290, opacity: 0.45))
        case .grove: return (Color(hex: 0x3A7462, opacity: 0.55), Color(hex: 0x4E7A55, opacity: 0.4))
        case .ember: return (Color(hex: 0x8A4A3A, opacity: 0.5), Color(hex: 0x6A3F55, opacity: 0.45))
        case .ink: return (Color(hex: 0x23455A, opacity: 0.55), Color(hex: 0x342D58, opacity: 0.45))
        }
    }

    public var gradient: LinearGradient {
        LinearGradient(colors: [stops.0, stops.1], startPoint: .top, endPoint: .bottom)
    }

    /// The one interactive color per theme: buttons, selection, focus rings.
    public var accent: Color {
        switch self {
        case .mist: return Color(hex: 0x2E9C89)
        case .sand: return Color(hex: 0xC97A5A)
        case .dusk: return Color(hex: 0xB2A6F5)
        case .grove: return Color(hex: 0x84D6B4)
        case .ember: return Color(hex: 0xF3A884)
        case .ink: return Color(hex: 0x8DCBEB)
        }
    }

    /// Text and icons placed on `accent`.
    public var onAccent: Color {
        prefersLightContent ? Lounge.Palette.ink : .white
    }

    var shadow: Color {
        prefersLightContent ? .black.opacity(0.25) : Color(hex: 0x2B4A52, opacity: 0.10)
    }

    public var prefersLightContent: Bool {
        switch self {
        case .mist, .sand: return false
        case .dusk, .grove, .ember, .ink: return true
        }
    }
}

public extension SeatMarker {
    var color: Color {
        switch self {
        case .coral: return Color(hex: 0xF08B7E)
        case .teal: return Color(hex: 0x4DB8AA)
        case .gold: return Color(hex: 0xE9BA4C)
        case .violet: return Color(hex: 0x9D8DE8)
        case .sky: return Color(hex: 0x69AEE8)
        case .lime: return Color(hex: 0x97CB72)
        case .rose: return Color(hex: 0xEA8BB0)
        case .slate: return Color(hex: 0x8D9AAB)
        }
    }
}
