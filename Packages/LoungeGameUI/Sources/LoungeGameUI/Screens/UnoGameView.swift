import SwiftUI
import LoungeCore

public struct UnoGameView: View {
    @Bindable var model: LocalTableModel
    @State private var pendingWild: UnoCard?
    @State private var pendingSeven: UnoCard?
    @State private var confirmEndGame = false
    @State private var showPassHost = false

    private let handCardWidth: CGFloat = 64
    private let pileCardWidth: CGFloat = 68

    public init(model: LocalTableModel) {
        self.model = model
    }

    public var body: some View {
        VStack(spacing: 12) {
            if let pub = model.publicView {
                hostBar
                opponents(pub)
                table(pub)
                if let notice = model.tableNotice {
                    Text(notice)
                        .font(.footnote.weight(.semibold))
                }
                Spacer(minLength: 0)
                hand
                if let error = model.errorMessage {
                    Text(error).font(.footnote).foregroundStyle(.red)
                }
            } else {
                ProgressView()
                    .frame(maxHeight: .infinity)
            }
        }
        .padding(.horizontal, 14)
        .padding(.top, 4)
        .padding(.bottom, 12)
        .overlay {
            if pendingWild != nil {
                wildColorPicker
            }
        }
        .confirmationDialog("Swap hands with", isPresented: Binding(
            get: { pendingSeven != nil },
            set: { if !$0 { pendingSeven = nil } }
        ), titleVisibility: .visible) {
            ForEach(model.players.filter { $0.playerId != model.viewingAs }) { player in
                Button(player.displayName) {
                    if let card = pendingSeven {
                        model.applyUnoAction(.play(cardId: card.id, chosenColor: nil, swapWith: player.playerId))
                    }
                    pendingSeven = nil
                }
            }
            Button("Cancel", role: .cancel) { pendingSeven = nil }
        }
        .confirmationDialog("End game?", isPresented: $confirmEndGame, titleVisibility: .visible) {
            Button("End game", role: .destructive) { model.endGame() }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Are you sure? No one gets a win for this match.")
        }
        .passHostDialog(model: model, isPresented: $showPassHost)
    }

    @ViewBuilder
    private var hostBar: some View {
        if let human = model.humanPlayer, model.isHost(human.playerId) {
            HStack(spacing: 8) {
                Button {
                    showPassHost = true
                } label: {
                    Label("Pass host", systemImage: "crown")
                }
                .buttonStyle(.bordered)
                Spacer(minLength: 0)
                Button("End game", role: .destructive) { confirmEndGame = true }
                    .buttonStyle(.bordered)
            }
            .font(.caption.weight(.semibold))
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
                    compact: true,
                    isHost: model.isHost(player.playerId),
                    teamLabel: player.teamIndex.map { ["A", "B", "C"][$0 % 3] }
                )
            }
        }
    }

    private func table(_ pub: UnoPublicView) -> some View {
        HStack(alignment: .top, spacing: 28) {
            VStack(spacing: 6) {
                ZStack {
                    CardView(card: nil, faceDown: true, width: pileCardWidth)
                        .offset(x: 3, y: 3)
                    CardView(card: nil, faceDown: true, width: pileCardWidth)
                }
                Text("\(pub.drawPileCount) left")
                    .font(.caption2.monospacedDigit())
                    .foregroundStyle(.secondary)
            }
            VStack(spacing: 6) {
                CardView(card: pub.discardTop, width: pileCardWidth, wildColor: pub.currentColor)
                if let color = pub.currentColor {
                    HStack(spacing: 4) {
                        Circle().fill(color.swatch).frame(width: 10, height: 10)
                        Text(color.displayTitle)
                    }
                    .font(.caption2.weight(.semibold))
                }
            }
            if pub.pendingDrawCount > 0 {
                Text("+\(pub.pendingDrawCount)")
                    .font(.title.weight(.bold))
                    .padding(.top, 30)
            }
        }
        .padding(.top, 4)
    }

    private var legalPlays: Set<String> {
        guard let state = model.unoState, let viewer = model.viewingAs else { return [] }
        return Set(UnoEngine.legalActions(for: viewer, in: state).compactMap {
            if case .play(let cardId, _, _) = $0 { return cardId }
            return nil
        })
    }

    private var hand: some View {
        let cards = model.activeVisibleHand
        let playable = legalPlays
        return VStack(alignment: .leading, spacing: 6) {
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
            if cards.isEmpty {
                Text("Waiting…")
                    .foregroundStyle(.secondary)
            } else {
                GeometryReader { geo in
                    let layout = FanLayout(count: cards.count, cardWidth: handCardWidth, available: geo.size.width)
                    ZStack {
                        ForEach(Array(cards.enumerated()), id: \.element.id) { index, card in
                            let isPlayable = playable.contains(card.id)
                            Button {
                                play(card)
                            } label: {
                                CardView(card: card, width: handCardWidth)
                                    .brightness(isPlayable ? 0 : -0.12)
                            }
                            .buttonStyle(.plain)
                            .rotationEffect(.degrees(layout.angle(index)), anchor: .bottom)
                            .offset(x: layout.x(index), y: layout.y(index) - (isPlayable ? 12 : 0))
                            .zIndex(Double(index))
                        }
                    }
                    .frame(width: geo.size.width, height: geo.size.height, alignment: .bottom)
                }
                .frame(height: handCardWidth * 1.5 + 28)
            }
        }
    }

    private var wildColorPicker: some View {
        ZStack {
            Color.black.opacity(0.35)
                .ignoresSafeArea()
                .onTapGesture { pendingWild = nil }
            VStack(spacing: 16) {
                Text("Choose a color")
                    .font(.headline)
                HStack(spacing: 16) {
                    ForEach(UnoColor.allCases, id: \.self) { color in
                        Button {
                            if let card = pendingWild {
                                model.applyUnoAction(.play(cardId: card.id, chosenColor: color))
                            }
                            pendingWild = nil
                        } label: {
                            Circle()
                                .fill(color.swatch)
                                .frame(width: 52, height: 52)
                                .overlay(Circle().strokeBorder(.white, lineWidth: 2))
                                .shadow(color: .black.opacity(0.2), radius: 3, y: 1)
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(color.displayTitle)
                    }
                }
                Button("Cancel") { pendingWild = nil }
                    .buttonStyle(.bordered)
            }
            .padding(20)
            .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
            .padding(24)
        }
    }

    private func play(_ card: UnoCard) {
        if card.isWild {
            pendingWild = card
        } else if needsSwapTarget(card) {
            pendingSeven = card
        } else {
            model.applyUnoAction(.play(cardId: card.id, chosenColor: nil))
        }
    }

    private func needsSwapTarget(_ card: UnoCard) -> Bool {
        guard let state = model.unoState,
              let viewer = model.viewingAs,
              let index = state.players.firstIndex(where: { $0.playerId == viewer }) else {
            return false
        }
        return UnoEngine.needsSwapTarget(card, playerIndex: index, in: state)
    }
}

/// Spreads a hand across the available width: wide gaps for small hands, overlap for big ones.
private struct FanLayout {
    var count: Int
    var cardWidth: CGFloat
    var available: CGFloat

    private var mid: Double { Double(count - 1) / 2 }

    private var maxAngle: Double { min(10, Double(count) * 1.5) }

    /// Outer cards lean outward around their bottom edge; keep their top corners on screen.
    private var lean: CGFloat {
        cardWidth * 1.5 * CGFloat(sin(maxAngle * .pi / 180))
    }

    private var step: CGFloat {
        guard count > 1 else { return 0 }
        return min(cardWidth * 0.85, max(0, available - cardWidth - 2 * lean) / CGFloat(count - 1))
    }

    func x(_ index: Int) -> CGFloat {
        CGFloat(Double(index) - mid) * step
    }

    func angle(_ index: Int) -> Double {
        guard count > 1 else { return 0 }
        return (Double(index) - mid) / mid * maxAngle
    }

    func y(_ index: Int) -> CGFloat {
        guard count > 1 else { return 0 }
        let t = (Double(index) - mid) / mid
        return CGFloat(t * t * 10)
    }
}
