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
            LoungeBackdrop(theme: model.currentBackground)
            Group {
                if compact {
                    compactStart
                } else {
                    content
                        .transition(.opacity.combined(with: .scale(scale: 0.985)))
                }
            }
        }
        .animation(Lounge.Motion.gentle, value: model.phase)
        .animation(Lounge.Motion.gentle, value: model.currentBackground)
        .loungeTheme(model.currentBackground)
        .fontDesign(.rounded)
    }

    /// The Messages compact panel only offers a way into the expanded view.
    private var compactStart: some View {
        Button {
            onRequestExpand?()
        } label: {
            Text(model.phase == .lobby ? "Start a game" : "Back to game")
        }
        .buttonStyle(.loungePrimary)
        .padding(.horizontal, Lounge.Space.lg)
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
