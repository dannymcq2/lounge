import SwiftUI
import LoungeCore

public struct ChangeNameSheet: View {
    @Bindable var model: LocalTableModel
    var playerId: PlayerID
    @Environment(\.dismiss) private var dismiss

    public init(model: LocalTableModel, playerId: PlayerID) {
        self.model = model
        self.playerId = playerId
    }

    public var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("Display name", text: $model.nameDraft)
                        .textInputAutocapitalization(.words)
                        .autocorrectionDisabled()
                    Text("Max \(DisplayName.maxLength) characters. Wins stay on your seat, not your name.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                    if let nameError = model.nameError {
                        Text(nameError)
                            .font(.footnote)
                            .foregroundStyle(.red)
                    }
                }
            }
            .navigationTitle("Change name")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        model.applyNameChange(for: playerId, raw: model.nameDraft)
                        if model.nameError == nil { dismiss() }
                    }
                }
            }
            .onAppear {
                model.nameDraft = model.players.first(where: { $0.playerId == playerId })?.displayName ?? ""
                model.nameError = nil
            }
        }
    }
}
