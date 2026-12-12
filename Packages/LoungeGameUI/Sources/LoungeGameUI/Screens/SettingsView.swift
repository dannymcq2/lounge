import SwiftUI
import LoungeCore

public struct SettingsView: View {
    @Bindable var model: LocalTableModel
    @State private var showNameSheet = false

    public init(model: LocalTableModel) {
        self.model = model
    }

    public var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Lounge.Space.xl) {
                HStack {
                    ScreenHeader("Settings")
                    Button("Done") { model.backToLobby() }
                        .buttonStyle(.loungeChip)
                }

                if let human = model.humanPlayer {
                    group("Profile") {
                        HStack(spacing: Lounge.Space.sm) {
                            MarkerDot(human.marker.color, size: 12)
                            Text(human.displayName)
                                .font(Lounge.Typeface.headline)
                            Spacer()
                            TrophyBadge(wins: human.trophies.totalWins, compact: true)
                        }
                        .padding(.vertical, Lounge.Space.sm)
                        Divider().opacity(0.5)
                        Button {
                            showNameSheet = true
                        } label: {
                            HStack {
                                Text("Change name")
                                Spacer()
                                Image(systemName: "chevron.right")
                                    .font(.system(size: 12, weight: .semibold))
                                    .foregroundStyle(.tertiary)
                            }
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .padding(.vertical, Lounge.Space.sm)
                    }

                    VStack(alignment: .leading, spacing: Lounge.Space.sm) {
                        SectionLabel("Table theme")
                        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: Lounge.Space.sm), count: 3), spacing: Lounge.Space.sm) {
                            ForEach(BackgroundTheme.allCases) { theme in
                                themeTile(theme, selected: human.background == theme) {
                                    model.setBackground(theme, for: human.playerId)
                                }
                            }
                        }
                    }
                }

                group("Table") {
                    Stepper(value: $model.voteCountdownSeconds, in: 5...60) {
                        row("Vote countdown", value: "\(model.voteCountdownSeconds)s")
                    }
                    .padding(.vertical, Lounge.Space.xs)
                    Divider().opacity(0.5)
                    Stepper(value: $model.seatShuffleInterval, in: 1...6) {
                        row("Shuffle seats every", value: "\(model.seatShuffleInterval) matches")
                    }
                    .padding(.vertical, Lounge.Space.xs)
                    if BuildChannel.isTesting {
                        Divider().opacity(0.5)
                        Toggle("Mock opponents", isOn: $model.useMockOpponents)
                            .padding(.vertical, Lounge.Space.xs)
                    }
                }

                if BuildChannel.isTesting {
                    VStack(alignment: .leading, spacing: Lounge.Space.xs) {
                        group("Developer") {
                            Toggle("Always host when I join", isOn: $model.alwaysHostOnJoin)
                                .padding(.vertical, Lounge.Space.xs)
                        }
                        Text("Testing builds only. You take host back whenever you return to the lobby. Online joins ask for host once M3a ships.")
                            .font(Lounge.Typeface.caption)
                            .foregroundStyle(.secondary)
                            .padding(.horizontal, Lounge.Space.xxs)
                    }
                }
            }
            .font(Lounge.Typeface.callout)
            .padding(.horizontal, Lounge.Space.lg)
            .padding(.vertical, Lounge.Space.md)
        }
        .scrollIndicators(.hidden)
        .sheet(isPresented: $showNameSheet) {
            if let human = model.humanPlayer {
                ChangeNameSheet(model: model, playerId: human.playerId)
            }
        }
    }

    private func group<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: Lounge.Space.sm) {
            SectionLabel(title)
            VStack(alignment: .leading, spacing: 0) {
                content()
            }
            .padding(.horizontal, Lounge.Space.md)
            .padding(.vertical, Lounge.Space.xxs)
            .loungeSurface(padding: 0)
        }
    }

    private func row(_ title: String, value: String) -> some View {
        HStack {
            Text(title)
            Spacer()
            Text(value)
                .foregroundStyle(.secondary)
                .monospacedDigit()
        }
    }

    private func themeTile(_ theme: BackgroundTheme, selected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: Lounge.Space.xs) {
                ZStack(alignment: .bottomTrailing) {
                    LoungeBackdrop(theme: theme)
                        .ignoresSafeArea(edges: [])
                    Circle()
                        .fill(theme.accent)
                        .frame(width: 14, height: 14)
                        .padding(Lounge.Space.xs)
                }
                .frame(height: 64)
                .clipShape(RoundedRectangle(cornerRadius: Lounge.Radius.sm, style: .continuous))
                .overlay {
                    RoundedRectangle(cornerRadius: Lounge.Radius.sm, style: .continuous)
                        .strokeBorder(selected ? Color.accentColor : Color.primary.opacity(0.08), lineWidth: selected ? 2 : 1)
                }
                Text(theme.title)
                    .font(Lounge.Typeface.caption)
                    .foregroundStyle(selected ? .primary : .secondary)
            }
        }
        .buttonStyle(.plain)
        .accessibilityLabel(theme.title)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}
