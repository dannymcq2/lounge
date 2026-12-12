import SwiftUI
import LoungeCore

public struct ChangeNameSheet: View {
    @Bindable var model: LocalTableModel
    var playerId: PlayerID
    @Environment(\.dismiss) private var dismiss
    @FocusState private var nameFocused: Bool

    public init(model: LocalTableModel, playerId: PlayerID) {
        self.model = model
        self.playerId = playerId
    }

    public var body: some View {
        NavigationStack {
            Form {
                Section {
                    HStack(spacing: 8) {
                        TextField("Display name", text: $model.nameDraft)
                            .textInputAutocapitalization(.words)
                            .autocorrectionDisabled()
                            .focused($nameFocused)
                        if !model.nameDraft.isEmpty {
                            Button {
                                model.nameDraft = ""
                            } label: {
                                Image(systemName: "xmark.circle.fill")
                                    .foregroundStyle(.secondary)
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel("Clear name")
                        }
                    }
                    if let nameError = model.nameError {
                        Text(nameError)
                            .font(.footnote)
                            .foregroundStyle(Lounge.Palette.danger)
                    }
                }
            }
            .font(Lounge.Typeface.body)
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
                nameFocused = true
            }
        }
        .fontDesign(.rounded)
        .presentationDetents([.medium])
        .presentationCornerRadius(Lounge.Radius.xl)
    }
}
