import SwiftUI
import LoungeCore

public enum BackgroundTheme: String, Codable, Sendable, CaseIterable, Identifiable {
    case mist
    case dusk
    case grove
    case ember
    case ink
    case sand

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .mist: return "Mist"
        case .dusk: return "Dusk"
        case .grove: return "Grove"
        case .ember: return "Ember"
        case .ink: return "Ink"
        case .sand: return "Sand"
        }
    }

    public var gradient: LinearGradient {
        switch self {
        case .mist:
            return LinearGradient(colors: [Color(red: 0.85, green: 0.90, blue: 0.95), Color(red: 0.70, green: 0.78, blue: 0.88)], startPoint: .topLeading, endPoint: .bottomTrailing)
        case .dusk:
            return LinearGradient(colors: [Color(red: 0.25, green: 0.28, blue: 0.45), Color(red: 0.45, green: 0.30, blue: 0.40)], startPoint: .top, endPoint: .bottom)
        case .grove:
            return LinearGradient(colors: [Color(red: 0.20, green: 0.40, blue: 0.32), Color(red: 0.12, green: 0.28, blue: 0.22)], startPoint: .topLeading, endPoint: .bottomTrailing)
        case .ember:
            return LinearGradient(colors: [Color(red: 0.55, green: 0.28, blue: 0.18), Color(red: 0.25, green: 0.12, blue: 0.10)], startPoint: .top, endPoint: .bottom)
        case .ink:
            return LinearGradient(colors: [Color(red: 0.08, green: 0.10, blue: 0.14), Color(red: 0.16, green: 0.18, blue: 0.24)], startPoint: .topLeading, endPoint: .bottomTrailing)
        case .sand:
            return LinearGradient(colors: [Color(red: 0.93, green: 0.88, blue: 0.78), Color(red: 0.82, green: 0.74, blue: 0.60)], startPoint: .top, endPoint: .bottom)
        }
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
        case .coral: return Color(red: 0.95, green: 0.45, blue: 0.40)
        case .teal: return Color(red: 0.20, green: 0.70, blue: 0.68)
        case .gold: return Color(red: 0.90, green: 0.72, blue: 0.25)
        case .violet: return Color(red: 0.62, green: 0.45, blue: 0.90)
        case .sky: return Color(red: 0.35, green: 0.65, blue: 0.95)
        case .lime: return Color(red: 0.55, green: 0.82, blue: 0.30)
        case .rose: return Color(red: 0.90, green: 0.40, blue: 0.60)
        case .slate: return Color(red: 0.45, green: 0.50, blue: 0.58)
        }
    }
}
