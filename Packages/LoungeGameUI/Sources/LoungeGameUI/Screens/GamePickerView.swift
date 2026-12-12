import SwiftUI
import LoungeCore

public struct GamePickerView: View {
    @Bindable var model: LocalTableModel

    public init(model: LocalTableModel) {
        self.model = model
    }

    public var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text("Choose a game")
                    .font(.title2.weight(.bold))
                Text("Uno is available now. More games coming soon.")
                    .foregroundStyle(.secondary)

                gameCard(
                    id: .uno,
                    title: "Uno-style cards",
                    blurb: "Classic colors, skips, reverses, and wilds with customizable draw rules."
                )

                VStack(alignment: .leading, spacing: 10) {
                    Text("Preset")
                        .font(.headline)
                    ForEach(UnoPreset.selectable, id: \.self) { preset in
                        Button {
                            model.selectedPreset = preset
                        } label: {
                            HStack(alignment: .top, spacing: 10) {
                                Image(systemName: model.selectedPreset == preset ? "checkmark.circle.fill" : "circle")
                                    .foregroundStyle(model.selectedPreset == preset ? SeatMarker.teal.color : .secondary)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(preset.displayTitle)
                                        .font(.subheadline.weight(.semibold))
                                        .foregroundStyle(.primary)
                                    Text(preset.displayDescription)
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                        .multilineTextAlignment(.leading)
                                }
                                Spacer(minLength: 0)
                            }
                            .padding(10)
                            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                        }
                        .buttonStyle(.plain)
                    }

                    if model.selectedPreset == .custom {
                        VStack(alignment: .leading, spacing: 8) {
                            Toggle("Stacking", isOn: $model.customStacking)
                            Toggle("Seven-O", isOn: $model.customSevenO)
                            Toggle("Jump-In", isOn: $model.customJumpIn)
                        }
                        .padding(.top, 4)
                    }

                    if ![.attack, .noMercy].contains(model.selectedPreset) {
                        Text("Draw mode")
                            .font(.headline)
                            .padding(.top, 6)
                        Picker("Draw mode", selection: $model.selectedDrawMode) {
                            ForEach(UnoDrawMode.allCases, id: \.self) { mode in
                                Text(mode.displayTitle).tag(mode)
                            }
                        }
                        .pickerStyle(.menu)
                    }
                }

                Button {
                    model.beginMatch(game: .uno)
                } label: {
                    Text("Start match")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)

                Button("Back") { model.backToLobby() }
            }
            .padding(20)
        }
    }

    private func gameCard(id: GameID, title: String, blurb: String) -> some View {
        Button {
            model.selectedGame = id
        } label: {
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text(title).font(.headline)
                    Spacer()
                    if model.selectedGame == id {
                        Image(systemName: "checkmark.circle.fill")
                    }
                }
                Text(blurb)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.leading)
            }
            .padding()
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        }
        .buttonStyle(.plain)
    }
}
