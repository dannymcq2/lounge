import SwiftUI
import LoungeCore

/// Shared root for the main app and the Messages extension (compact / expanded).
public struct RootFlowView: View {
    @State private var model: LocalTableModel
    var compact: Bool

    public init(compact: Bool = false, model: LocalTableModel? = nil) {
        self.compact = compact
        _model = State(initialValue: model ?? LocalTableModel())
    }

    public var body: some View {
        ZStack {
            model.currentBackground.gradient
                .ignoresSafeArea()
            content
                .foregroundStyle(model.currentBackground.prefersLightContent ? Color.white : Color.primary)
        }
    }

    @ViewBuilder
    private var content: some View {
        switch model.phase {
        case .lobby:
            LobbyView(model: model, compact: compact)
        case .gamePicker:
            GamePickerView(model: model)
        case .voting:
            VoteLobbyView(model: model)
        case .passGate(let playerId):
            PassGateView(model: model, playerId: playerId)
        case .playing:
            UnoGameView(model: model, compact: compact)
        case .results:
            ResultsView(model: model)
        case .settings:
            SettingsView(model: model)
        }
    }
}
