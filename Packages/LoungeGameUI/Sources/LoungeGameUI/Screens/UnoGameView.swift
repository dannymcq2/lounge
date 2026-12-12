import SwiftUI
import LoungeCore

public struct UnoGameView: View {
    @Bindable var model: LocalTableModel

    public init(model: LocalTableModel) {
        self.model = model
    }

    public var body: some View {
        if let state = playState {
            UnoTableSurface(
                state: state,
                onAction: { model.applyUnoAction($0) },
                onEndGame: { model.endGame() },
                onFinishLaunch: { model.finishLaunchReveal() }
            )
        } else {
            ProgressView()
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }

    /// Pass-and-play still asks the local engine which moves are legal. Live tables do not use this view.
    private var playState: UnoTablePlayState? {
        guard let pub = model.publicView, let viewer = model.viewingAs, let uno = model.unoState else { return nil }
        var wins: [PlayerID: Int] = [:]
        for player in model.players {
            wins[player.playerId] = player.trophies.totalWins
        }
        let humanIsHost = model.humanPlayer.map { model.isHost($0.playerId) } ?? false
        return UnoTablePlayState(
            publicView: pub,
            hand: model.activeVisibleHand,
            legalActions: UnoEngine.legalActions(for: viewer, in: uno),
            partnerHand: model.activePartnerHand,
            partnerName: model.activePartner?.displayName,
            viewerId: viewer,
            hostId: model.hostId,
            winsByPlayer: wins,
            canEndGame: humanIsHost,
            errorMessage: model.errorMessage,
            tableNotice: model.tableNotice,
            launchReveal: model.launchReveal
        )
    }
}
