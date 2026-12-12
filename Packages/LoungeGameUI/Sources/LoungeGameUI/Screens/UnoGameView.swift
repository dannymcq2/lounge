import SwiftUI
import LoungeCore

public struct UnoGameView: View {
    @Bindable var model: LocalTableModel
    var compact: Bool
    @State private var pendingWild: UnoCard?

    public init(model: LocalTableModel, compact: Bool = false) {
        self.model = model
        self.compact = compact
    }

    public var body: some View {
        VStack(spacing: compact ? 8 : 14) {
            if let pub = model.publicView {
                opponents(pub)
                table(pub)
                hand
                if let error = model.errorMessage {
                    Text(error).font(.footnote).foregroundStyle(.red)
                }
            } else {
                ProgressView()
            }
        }
        .padding(compact ? 8 : 16)
        .confirmationDialog("Choose a color", isPresented: Binding(
            get: { pendingWild != nil },
            set: { if !$0 { pendingWild = nil } }
        )) {
            ForEach(UnoColor.allCases, id: \.self) { color in
                Button(color.rawValue.capitalized) {
                    if let card = pendingWild {
                        model.applyUnoAction(.play(cardId: card.id, chosenColor: color))
                        pendingWild = nil
                    }
                }
            }
            Button("Cancel", role: .cancel) { pendingWild = nil }
        }
    }

    private func opponents(_ pub: UnoPublicView) -> some View {
        let columns = [
            GridItem(.flexible(), spacing: 8),
            GridItem(.flexible(), spacing: 8),
            GridItem(.flexible(), spacing: 8),
        ]
        return LazyVGrid(columns: columns, spacing: 8) {
            ForEach(pub.players, id: \.playerId) { player in
                let local = model.players.first(where: { $0.playerId == player.playerId })
                SeatChip(
                    name: player.displayName,
                    marker: player.marker,
                    wins: local?.trophies.totalWins ?? 0,
                    isActive: pub.currentPlayerId == player.playerId,
                    handCount: player.handCount,
                    compact: true
                )
            }
        }
    }

    private func table(_ pub: UnoPublicView) -> some View {
        HStack(spacing: 20) {
            VStack {
                Text("Draw")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                CardView(card: nil, faceDown: true, width: compact ? 52 : 64)
                Text("\(pub.drawPileCount)")
                    .font(.caption2.monospacedDigit())
            }
            VStack {
                Text("Discard")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                CardView(card: pub.discardTop, width: compact ? 52 : 64)
                if let color = pub.currentColor {
                    Text(color.rawValue.capitalized)
                        .font(.caption.weight(.semibold))
                }
            }
            if pub.pendingDrawCount > 0 {
                Text("+\(pub.pendingDrawCount)")
                    .font(.title.weight(.bold))
            }
        }
    }

    private var hand: some View {
        let cards = model.activeVisibleHand
        let cardWidth: CGFloat = compact ? 54 : 62
        return VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Your hand")
                    .font(.headline)
                Spacer()
                Button("Draw") { model.applyUnoAction(.draw) }
                    .buttonStyle(.bordered)
                if let state = model.unoState,
                   let viewer = model.viewingAs,
                   UnoEngine.legalActions(for: viewer, in: state).contains(.stopDrawing) {
                    Button("Stop drawing") { model.applyUnoAction(.stopDrawing) }
                        .buttonStyle(.bordered)
                }
            }
            ScrollView(.horizontal, showsIndicators: true) {
                HStack(spacing: 10) {
                    ForEach(cards) { card in
                        Button {
                            play(card)
                        } label: {
                            CardView(card: card, width: cardWidth)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.vertical, 6)
                .padding(.horizontal, 2)
            }
            if cards.isEmpty {
                Text("Waiting…")
                    .foregroundStyle(.secondary)
            }
        }
    }

    private func play(_ card: UnoCard) {
        if card.isWild {
            pendingWild = card
        } else {
            model.applyUnoAction(.play(cardId: card.id, chosenColor: nil))
        }
    }
}
