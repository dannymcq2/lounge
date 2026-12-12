import SwiftUI
import LoungeCore

public struct GamePickerView: View {
    @Bindable var model: LocalTableModel

    public init(model: LocalTableModel) {
        self.model = model
    }

    public var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Lounge.Space.xl) {
                BackLink("Lobby") { model.backToLobby() }

                ScreenHeader("Choose a game", subtitle: "Uno is ready now. More games are on the way.")

                gameCard(
                    id: .uno,
                    title: "Uno-style cards",
                    blurb: "Classic colors, skips, reverses and wilds, with house rules you pick."
                )

                VStack(alignment: .leading, spacing: Lounge.Space.sm) {
                    SectionLabel("Preset")
                    VStack(spacing: Lounge.Space.xs) {
                        ForEach(UnoPreset.selectable, id: \.self) { preset in
                            presetRow(preset)
                        }
                    }

                    if model.selectedPreset == .custom {
                        VStack(alignment: .leading, spacing: Lounge.Space.sm) {
                            Toggle("Stacking", isOn: $model.customStacking)
                            Divider().opacity(0.5)
                            Toggle("Seven-O", isOn: $model.customSevenO)
                            Divider().opacity(0.5)
                            Toggle("Jump-In", isOn: $model.customJumpIn)
                        }
                        .font(Lounge.Typeface.callout)
                        .loungeSurface()
                        .transition(.opacity.combined(with: .move(edge: .top)))
                    }
                }
                .animation(Lounge.Motion.gentle, value: model.selectedPreset)

                VStack(alignment: .leading, spacing: Lounge.Space.sm) {
                    SectionLabel("Draw mode")
                    HStack {
                        Text("When you can't play")
                            .font(Lounge.Typeface.callout)
                            .foregroundStyle(.secondary)
                        Spacer()
                        Picker("Draw mode", selection: $model.selectedDrawMode) {
                            ForEach(UnoDrawMode.allCases, id: \.self) { mode in
                                Text(mode.displayTitle).tag(mode)
                            }
                        }
                        .pickerStyle(.menu)
                        .labelsHidden()
                    }
                    .loungeSurface(padding: Lounge.Space.sm)
                }

                Button("Start match") { model.beginMatch(game: .uno) }
                    .buttonStyle(.loungePrimary)
            }
            .padding(.horizontal, Lounge.Space.lg)
            .padding(.vertical, Lounge.Space.md)
        }
        .scrollIndicators(.hidden)
    }

    private func presetRow(_ preset: UnoPreset) -> some View {
        let selected = model.selectedPreset == preset
        return Button {
            model.selectedPreset = preset
        } label: {
            HStack(alignment: .center, spacing: Lounge.Space.sm) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(preset.displayTitle)
                        .font(Lounge.Typeface.headline)
                        .foregroundStyle(.primary)
                    Text(preset.displayDescription)
                        .font(Lounge.Typeface.caption)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.leading)
                }
                Spacer(minLength: 0)
                SelectionMark(selected: selected)
            }
            .contentShape(Rectangle())
            .loungeSurface(padding: Lounge.Space.md, highlighted: selected)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    private func gameCard(id: GameID, title: String, blurb: String) -> some View {
        let selected = model.selectedGame == id
        return Button {
            model.selectedGame = id
        } label: {
            HStack(spacing: Lounge.Space.md) {
                HStack(spacing: -14) {
                    CardView(card: UnoCard(id: "pk-r", color: .green, rank: .seven), width: 34)
                        .rotationEffect(.degrees(-10))
                    CardView(card: UnoCard(id: "pk-w", color: nil, rank: .wild), width: 34)
                        .rotationEffect(.degrees(8))
                }
                .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 4) {
                    Text(title).font(Lounge.Typeface.headline)
                    Text(blurb)
                        .font(Lounge.Typeface.caption)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.leading)
                }
                Spacer(minLength: 0)
                SelectionMark(selected: selected)
            }
            .contentShape(Rectangle())
            .loungeSurface(radius: Lounge.Radius.lg, padding: Lounge.Space.md, highlighted: selected)
        }
        .buttonStyle(.plain)
    }
}

/// Quiet top-left back affordance used on pushed-style screens.
struct BackLink: View {
    var title: String
    var action: () -> Void

    init(_ title: String, action: @escaping () -> Void) {
        self.title = title
        self.action = action
    }

    var body: some View {
        Button(action: action) {
            HStack(spacing: 4) {
                Image(systemName: "chevron.left")
                    .font(.system(size: 13, weight: .bold))
                Text(title)
            }
        }
        .buttonStyle(.loungeGhost)
        .padding(.leading, -Lounge.Space.md)
    }
}
