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
                Text("Uno is available now. More games unlock in later milestones.")
                    .foregroundStyle(.secondary)

                gameCard(
                    id: .uno,
                    title: "Uno-style cards",
                    blurb: "Classic colors, skips, reverses, and wilds with customizable draw rules."
                )

                Group {
                    Text("Preset")
                        .font(.headline)
                    Picker("Preset", selection: $model.selectedPreset) {
                        ForEach(UnoPreset.allCases, id: \.self) { preset in
                            Text(preset.rawValue.capitalized).tag(preset)
                        }
                    }
                    .pickerStyle(.menu)

                    Text("Draw mode")
                        .font(.headline)
                    Picker("Draw mode", selection: $model.selectedDrawMode) {
                        Text("Draw 1").tag(UnoDrawMode.drawOne)
                        Text("Draw until match, play").tag(UnoDrawMode.drawUntilMatchPlay)
                        Text("Draw until match, optional").tag(UnoDrawMode.drawUntilMatchOptional)
                    }
                    .pickerStyle(.menu)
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
