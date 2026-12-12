import SwiftUI
import LoungeCore

/// Shared root for the main app and the Messages extension (compact / expanded).
public struct RootFlowView: View {
    @State private var model: LocalTableModel
    var compact: Bool
    var onRequestExpand: (() -> Void)?

    public init(
        compact: Bool = false,
        model: LocalTableModel? = nil,
        onRequestExpand: (() -> Void)? = nil
    ) {
        self.compact = compact
        self.onRequestExpand = onRequestExpand
        _model = State(initialValue: model ?? LocalTableModel())
    }

    public var body: some View {
        ZStack {
            model.currentBackground.gradient
                .ignoresSafeArea()
            Group {
                if compact {
                    compactStart
                } else {
                    content
                }
            }
            .foregroundStyle(model.currentBackground.prefersLightContent ? Color.white : Color.primary)
        }
    }

    /// The Messages compact panel only offers a way into the expanded view.
    private var compactStart: some View {
        Button {
            onRequestExpand?()
        } label: {
            Text(model.phase == .lobby ? "Start a game" : "Back to game")
                .font(.headline)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
        }
        .buttonStyle(.borderedProminent)
        .padding(.horizontal, 24)
    }

    @ViewBuilder
    private var content: some View {
        switch model.phase {
        case .lobby:
            LobbyView(model: model)
        case .gamePicker:
            GamePickerView(model: model)
        case .voting:
            VoteLobbyView(model: model)
        case .passGate(let playerId):
            PassGateView(model: model, playerId: playerId)
        case .playing:
            UnoGameView(model: model)
        case .results:
            ResultsView(model: model)
        case .settings:
            SettingsView(model: model)
        }
    }
}
