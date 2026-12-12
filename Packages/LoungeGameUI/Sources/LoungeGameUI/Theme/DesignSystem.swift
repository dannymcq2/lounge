import SwiftUI

// MARK: - Lounge design system ("Calm")
//
// Soft, airy and clean: rounded type, generous spacing, translucent surfaces,
// pill buttons and a single theme-driven accent. See DESIGN_SYSTEM.md.

public enum Lounge {}

// MARK: Spacing (4-pt grid)

public extension Lounge {
    enum Space {
        public static let xxs: CGFloat = 4
        public static let xs: CGFloat = 8
        public static let sm: CGFloat = 12
        public static let md: CGFloat = 16
        public static let lg: CGFloat = 24
        public static let xl: CGFloat = 32
        public static let xxl: CGFloat = 48
    }
}

// MARK: Radius

public extension Lounge {
    enum Radius {
        public static let sm: CGFloat = 12
        public static let md: CGFloat = 18
        public static let lg: CGFloat = 24
        public static let xl: CGFloat = 32
    }
}

// MARK: Typography (SF Rounded throughout)

public extension Lounge {
    enum Typeface {
        public static let display = Font.system(size: 40, weight: .bold, design: .rounded)
        public static let title = Font.system(.title2, design: .rounded).weight(.bold)
        public static let headline = Font.system(.headline, design: .rounded).weight(.semibold)
        public static let body = Font.system(.body, design: .rounded)
        public static let callout = Font.system(.callout, design: .rounded)
        public static let caption = Font.system(.caption, design: .rounded).weight(.medium)
        /// Small uppercase section labels; pair with `.tracking(1.2)`.
        public static let eyebrow = Font.system(.caption2, design: .rounded).weight(.bold)
        public static let number = Font.system(.title, design: .rounded).weight(.semibold)
    }
}

// MARK: Motion

public extension Lounge {
    enum Motion {
        public static let gentle = Animation.spring(response: 0.45, dampingFraction: 0.85)
        public static let quick = Animation.snappy(duration: 0.18)
    }
}

// MARK: Palette

public extension Color {
    /// `Color(hex: 0x2F9C8A)`
    init(hex: UInt32, opacity: Double = 1) {
        self.init(
            .sRGB,
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255,
            opacity: opacity
        )
    }
}

public extension Lounge {
    enum Palette {
        public static let ink = Color(hex: 0x1D2A2E)
        public static let cloud = Color(hex: 0xFBFCFB)
        public static let danger = Color(hex: 0xE0675F)
    }
}

// MARK: Theme environment

private struct LoungeThemeKey: EnvironmentKey {
    static let defaultValue: BackgroundTheme = .mist
}

public extension EnvironmentValues {
    var loungeTheme: BackgroundTheme {
        get { self[LoungeThemeKey.self] }
        set { self[LoungeThemeKey.self] = newValue }
    }
}

public extension View {
    /// Applies a theme to a subtree: accent tint, color scheme and environment value.
    func loungeTheme(_ theme: BackgroundTheme) -> some View {
        self
            .environment(\.loungeTheme, theme)
            .environment(\.colorScheme, theme.prefersLightContent ? .dark : .light)
            .tint(theme.accent)
    }
}

// MARK: Backdrop

/// The theme's canvas: a soft vertical wash with two blurred color glows.
public struct LoungeBackdrop: View {
    public var theme: BackgroundTheme

    public init(theme: BackgroundTheme) {
        self.theme = theme
    }

    public var body: some View {
        GeometryReader { geo in
            let size = max(geo.size.width, geo.size.height)
            ZStack {
                theme.gradient
                Circle()
                    .fill(theme.glows.0)
                    .frame(width: size * 0.9, height: size * 0.9)
                    .blur(radius: size * 0.18)
                    .offset(x: -geo.size.width * 0.45, y: -geo.size.height * 0.35)
                Circle()
                    .fill(theme.glows.1)
                    .frame(width: size * 0.8, height: size * 0.8)
                    .blur(radius: size * 0.2)
                    .offset(x: geo.size.width * 0.5, y: geo.size.height * 0.4)
            }
            .frame(width: geo.size.width, height: geo.size.height)
            .clipped()
        }
        .ignoresSafeArea()
        .accessibilityHidden(true)
    }
}

// MARK: Surface

private struct LoungeSurface: ViewModifier {
    @Environment(\.loungeTheme) private var theme
    var radius: CGFloat
    var padding: CGFloat?
    var highlighted: Bool

    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)
        let dark = theme.prefersLightContent
        content
            .padding(padding ?? 0)
            .background {
                shape
                    .fill(.ultraThinMaterial)
                    .overlay(shape.fill(Color.white.opacity(dark ? 0.04 : 0.45)))
            }
            .overlay {
                shape.strokeBorder(
                    highlighted ? theme.accent : Color.white.opacity(dark ? 0.10 : 0.7),
                    lineWidth: highlighted ? 1.5 : 1
                )
            }
            .shadow(color: theme.shadow, radius: 18, y: 8)
    }
}

public extension View {
    /// Frosted, hairline-bordered card. The building block for every grouped element.
    func loungeSurface(radius: CGFloat = Lounge.Radius.md, padding: CGFloat? = Lounge.Space.md, highlighted: Bool = false) -> some View {
        modifier(LoungeSurface(radius: radius, padding: padding, highlighted: highlighted))
    }
}

// MARK: Buttons

public struct LoungePrimaryButtonStyle: ButtonStyle {
    @Environment(\.loungeTheme) private var theme
    @Environment(\.isEnabled) private var isEnabled

    public init() {}

    public func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(Lounge.Typeface.headline)
            .foregroundStyle(theme.onAccent)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)
            .padding(.horizontal, Lounge.Space.lg)
            .background(theme.accent, in: Capsule())
            .shadow(color: theme.accent.opacity(0.35), radius: 14, y: 6)
            .opacity(isEnabled ? 1 : 0.45)
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(Lounge.Motion.quick, value: configuration.isPressed)
    }
}

public struct LoungeSecondaryButtonStyle: ButtonStyle {
    @Environment(\.loungeTheme) private var theme
    var fullWidth: Bool
    var role: ButtonRole?

    public init(fullWidth: Bool = true, role: ButtonRole? = nil) {
        self.fullWidth = fullWidth
        self.role = role
    }

    public func makeBody(configuration: Configuration) -> some View {
        let dark = theme.prefersLightContent
        configuration.label
            .font(fullWidth ? Lounge.Typeface.headline : Lounge.Typeface.callout.weight(.semibold))
            .foregroundStyle(role == .destructive ? Lounge.Palette.danger : Color.primary)
            .frame(maxWidth: fullWidth ? .infinity : nil)
            .padding(.vertical, fullWidth ? 15 : 9)
            .padding(.horizontal, fullWidth ? Lounge.Space.lg : Lounge.Space.md)
            .background {
                Capsule()
                    .fill(.ultraThinMaterial)
                    .overlay(Capsule().fill(Color.white.opacity(dark ? 0.06 : 0.5)))
            }
            .overlay(Capsule().strokeBorder(Color.white.opacity(dark ? 0.12 : 0.8), lineWidth: 1))
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .opacity(configuration.isPressed ? 0.85 : 1)
            .animation(Lounge.Motion.quick, value: configuration.isPressed)
    }
}

public struct LoungeGhostButtonStyle: ButtonStyle {
    public init() {}

    public func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(Lounge.Typeface.callout.weight(.semibold))
            .foregroundStyle(.secondary)
            .padding(.vertical, 10)
            .padding(.horizontal, Lounge.Space.md)
            .contentShape(Capsule())
            .opacity(configuration.isPressed ? 0.5 : 1)
    }
}

public extension ButtonStyle where Self == LoungePrimaryButtonStyle {
    static var loungePrimary: LoungePrimaryButtonStyle { .init() }
}

public extension ButtonStyle where Self == LoungeSecondaryButtonStyle {
    static var loungeSecondary: LoungeSecondaryButtonStyle { .init() }
    static var loungeChip: LoungeSecondaryButtonStyle { .init(fullWidth: false) }
    static var loungeChipDestructive: LoungeSecondaryButtonStyle { .init(fullWidth: false, role: .destructive) }
}

public extension ButtonStyle where Self == LoungeGhostButtonStyle {
    static var loungeGhost: LoungeGhostButtonStyle { .init() }
}

// MARK: Text helpers

/// Small, tracked, uppercase label that sits above a group.
public struct SectionLabel: View {
    var text: String

    public init(_ text: String) {
        self.text = text
    }

    public var body: some View {
        Text(text.uppercased())
            .font(Lounge.Typeface.eyebrow)
            .tracking(1.2)
            .foregroundStyle(.secondary)
            .padding(.leading, Lounge.Space.xxs)
    }
}

/// Screen title with an optional soft subtitle.
public struct ScreenHeader: View {
    var title: String
    var subtitle: String?
    var large: Bool

    public init(_ title: String, subtitle: String? = nil, large: Bool = false) {
        self.title = title
        self.subtitle = subtitle
        self.large = large
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: Lounge.Space.xs) {
            Text(title)
                .font(large ? Lounge.Typeface.display : Lounge.Typeface.title)
            if let subtitle {
                Text(subtitle)
                    .font(Lounge.Typeface.callout)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// A seat-colored dot with a soft halo.
public struct MarkerDot: View {
    var color: Color
    var size: CGFloat

    public init(_ color: Color, size: CGFloat = 10) {
        self.color = color
        self.size = size
    }

    public var body: some View {
        Circle()
            .fill(color)
            .frame(width: size, height: size)
            .background(Circle().fill(color.opacity(0.25)).padding(-size * 0.3))
    }
}

/// Selection indicator for rows: filled accent check, or a quiet ring.
public struct SelectionMark: View {
    @Environment(\.loungeTheme) private var theme
    var selected: Bool

    public init(selected: Bool) {
        self.selected = selected
    }

    public var body: some View {
        ZStack {
            Circle()
                .strokeBorder(Color.secondary.opacity(0.4), lineWidth: 1.5)
                .opacity(selected ? 0 : 1)
            Circle()
                .fill(theme.accent)
                .opacity(selected ? 1 : 0)
            Image(systemName: "checkmark")
                .font(.system(size: 10, weight: .bold))
                .foregroundStyle(theme.onAccent)
                .opacity(selected ? 1 : 0)
        }
        .frame(width: 22, height: 22)
        .animation(Lounge.Motion.quick, value: selected)
    }
}
