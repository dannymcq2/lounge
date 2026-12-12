import SwiftUI
import LoungeCore

public struct UnoGameView: View {
    @Bindable var model: LocalTableModel
    @State private var pendingWild: UnoCard?
    @State private var pendingSeven: UnoCard?
    @State private var confirmEndGame = false
    @State private var isGivingCard = false
    @State private var isFlexing = false
    @State private var pendingWildIsFlex = false
    @Environment(\.colorScheme) private var colorScheme

    private let handCardWidth: CGFloat = 64

    private var darkSide: Bool { model.publicView?.darkSide == true }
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
                partnerHand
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
        .background {
            if darkSide {
                LinearGradient(
                    colors: [Color(red: 0.10, green: 0.06, blue: 0.16), Color(red: 0.02, green: 0.02, blue: 0.05)],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .ignoresSafeArea()
                .transition(.opacity)
            }
        }
        .environment(\.unoDarkSide, darkSide)
        .environment(\.colorScheme, darkSide ? .dark : colorScheme)
        .animation(.easeInOut(duration: 0.45), value: darkSide)
        .sensoryFeedback(.impact(weight: .heavy), trigger: darkSide)
        .overlay {
            if pendingWild != nil {
                wildColorPicker
            } else if let launch = model.launchReveal {
                LauncherReveal(count: launch.count) { model.finishLaunchReveal() }
                    .id(launch.sequence)
            }
        }
        .onChange(of: model.viewingAs) {
            isGivingCard = false
            isFlexing = false
        }
        .confirmationDialog("Swap hands with", isPresented: Binding(
            get: { pendingSeven != nil },
            set: { if !$0 { pendingSeven = nil } }
        ), titleVisibility: .visible) {
            ForEach(swapTargets) { player in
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
    }

    @ViewBuilder
    private var hostBar: some View {
        if let human = model.humanPlayer, model.isHost(human.playerId) {
            HStack(spacing: 8) {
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
                    knockedOut: player.knockedOut,
                    flexReady: pub.usesFlex && player.flexCharge >= UnoRuleSet.flexCharge,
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
                CardView(card: pub.discardTop, width: pileCardWidth, wildColor: pub.usesColors ? pub.currentColor : nil)
                if pub.usesColors, let color = pub.currentColor {
                    HStack(spacing: 4) {
                        Circle().fill(color.swatch(dark: pub.darkSide)).frame(width: 10, height: 10)
                        Text(color.displayTitle(dark: pub.darkSide))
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

    private var swapTargets: [LocalPlayer] {
        let seated = Set(model.publicView?.players.filter { $0.handCount > 0 }.map(\.playerId) ?? [])
        return model.players.filter { $0.playerId != model.viewingAs && seated.contains($0.playerId) }
    }

    private var legalActions: [UnoAction] {
        guard let state = model.unoState, let viewer = model.viewingAs else { return [] }
        return UnoEngine.legalActions(for: viewer, in: state)
    }

    private var legalPlays: Set<String> {
        Set(legalActions.compactMap {
            if case .play(let cardId, _, _) = $0 { return cardId }
            return nil
        })
    }

    private var passableCards: Set<String> {
        Set(legalActions.compactMap {
            if case .passCard(let cardId) = $0 { return cardId }
            return nil
        })
    }

    private var flexableCards: Set<String> {
        Set(legalActions.compactMap {
            if case .flexPlay(let cardId, _) = $0 { return cardId }
            return nil
        })
    }

    @ViewBuilder
    private var flexMeter: some View {
        if let pub = model.publicView, pub.usesFlex,
           let me = pub.players.first(where: { $0.playerId == model.viewingAs }) {
            HStack(spacing: 3) {
                ForEach(0..<UnoRuleSet.flexCharge, id: \.self) { slot in
                    Image(systemName: slot < me.flexCharge ? "bolt.fill" : "bolt")
                        .foregroundStyle(slot < me.flexCharge ? SeatMarker.gold.color : .secondary)
                }
            }
            .font(.caption.weight(.bold))
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Flex meter \(me.flexCharge) of \(UnoRuleSet.flexCharge)")
        }
    }

    @ViewBuilder
    private var partnerHand: some View {
        if let cards = model.activePartnerHand, let partner = model.activePartner {
            VStack(alignment: .leading, spacing: 4) {
                Text(cards.isEmpty ? "\(partner.displayName) is out" : "\(partner.displayName)’s hand")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: -14) {
                        ForEach(cards) { card in
                            CardView(card: card, width: 34)
                        }
                    }
                    .padding(.vertical, 2)
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("\(partner.displayName)’s hand: \(cards.map { $0.spokenName(dark: darkSide) }.joined(separator: ", "))")
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private var hand: some View {
        let cards = model.activeVisibleHand
        let passable = passableCards
        let flexable = flexableCards
        let playable = isGivingCard ? passable : isFlexing ? flexable : legalPlays
        let picking = isGivingCard || isFlexing
        let usesLauncher = model.publicView?.usesLauncher == true && model.publicView?.pendingDrawCount == 0
        return VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(isGivingCard ? "Pick a card to give" : isFlexing ? "Pick a card to power up" : "Your hand")
                    .font(.headline)
                if !picking { flexMeter }
                Spacer()
                if picking {
                    Button("Cancel") {
                        isGivingCard = false
                        isFlexing = false
                    }
                    .buttonStyle(.bordered)
                } else {
                    if !passable.isEmpty {
                        Button("Give a card") { isGivingCard = true }
                            .buttonStyle(.bordered)
                    }
                    if !flexable.isEmpty {
                        Button {
                            isFlexing = true
                        } label: {
                            Label("Flex", systemImage: "bolt.fill")
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(SeatMarker.gold.color)
                    }
                    Button(usesLauncher ? "Launcher" : "Draw") { model.applyUnoAction(.draw) }
                        .buttonStyle(.bordered)
                }
                if !picking, let state = model.unoState,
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
                HandFan(cards: cards, playable: playable, cardWidth: handCardWidth, onPlay: play)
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
                                model.applyUnoAction(pendingWildIsFlex
                                    ? .flexPlay(cardId: card.id, chosenColor: color)
                                    : .play(cardId: card.id, chosenColor: color))
                            }
                            pendingWild = nil
                        } label: {
                            Circle()
                                .fill(color.swatch(dark: darkSide))
                                .frame(width: 52, height: 52)
                                .overlay(Circle().strokeBorder(.white, lineWidth: 2))
                                .shadow(color: .black.opacity(0.2), radius: 3, y: 1)
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(color.displayTitle(dark: darkSide))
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
        let flexing = isFlexing
        isFlexing = false
        pendingWildIsFlex = flexing
        if isGivingCard {
            isGivingCard = false
            model.applyUnoAction(.passCard(cardId: card.id))
        } else if let state = model.unoState, UnoEngine.needsColor(card, in: state) {
            pendingWild = card
        } else if flexing {
            model.applyUnoAction(.flexPlay(cardId: card.id, chosenColor: nil))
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

/// Attack: spins through counts, lands on the real one, then hands the turn on.
private struct LauncherReveal: View {
    let count: Int
    let onFinish: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var shown = 0
    @State private var landed = false
    @State private var finished = false

    var body: some View {
        ZStack {
            Color.black.opacity(0.45)
                .ignoresSafeArea()
                .onTapGesture { if landed { finish() } }
            VStack(spacing: 14) {
                Text("Launcher")
                    .font(.headline)
                ZStack {
                    CardView(card: nil, faceDown: true, width: 96)
                        .rotationEffect(.degrees(landed || reduceMotion ? 0 : Double(shown % 2 == 0 ? -6 : 6)))
                    Text("\(shown)")
                        .font(.system(size: 44, weight: .heavy, design: .rounded).monospacedDigit())
                        .foregroundStyle(.white)
                        .contentTransition(.numericText())
                        .frame(width: 70, height: 70)
                        .background(Circle().fill(.black.opacity(0.85)))
                        .overlay(Circle().strokeBorder(.white, lineWidth: 3))
                }
                Text(landed ? resultText : " ")
                    .font(.title3.weight(.bold))
            }
            .padding(24)
            .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
            .scaleEffect(landed && count >= 5 && !reduceMotion ? 1.06 : 1)
            .animation(.spring(duration: 0.3), value: landed)
        }
        .sensoryFeedback(count == 0 ? .success : .impact(weight: .heavy), trigger: landed) { _, new in new }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(landed ? "Launcher: \(resultText)" : "Launcher firing")
        .accessibilityAddTraits(.isButton)
        .accessibilityAction { finish() }
        .task {
            if !reduceMotion {
                for step in 0..<14 {
                    withAnimation(.snappy(duration: 0.08)) { shown = (count + step * 5 + 3) % 9 }
                    try? await Task.sleep(for: .milliseconds(60 + step * 9))
                }
            }
            withAnimation(.snappy) { shown = count }
            landed = true
            try? await Task.sleep(for: .milliseconds(1400))
            finish()
        }
    }

    private var resultText: String {
        switch count {
        case 0: return "Safe! No cards"
        case 1: return "1 card"
        default: return "\(count) cards"
        }
    }

    private func finish() {
        guard !finished else { return }
        finished = true
        onFinish()
    }
}

/// Press and slide across the fan to lift the card under your finger; release to play it,
/// or slide well off the hand to cancel. A quick tap plays the card directly.
private struct HandFan: View {
    var cards: [UnoCard]
    var playable: Set<String>
    var cardWidth: CGFloat
    var onPlay: (UnoCard) -> Void
    @State private var focused: Int?
    @Environment(\.unoDarkSide) private var dark

    var body: some View {
        GeometryReader { geo in
            let layout = FanLayout(count: cards.count, cardWidth: cardWidth, available: geo.size.width)
            ZStack {
                ForEach(Array(cards.enumerated()), id: \.element.id) { index, card in
                    let isPlayable = playable.contains(card.id)
                    let isFocused = focused == index
                    CardView(card: card, width: cardWidth)
                        .brightness(isPlayable || isFocused ? 0 : -0.12)
                        .scaleEffect(isFocused ? 1.3 : 1, anchor: .bottom)
                        .rotationEffect(.degrees(isFocused ? 0 : layout.angle(index)), anchor: .bottom)
                        .offset(x: layout.x(index), y: isFocused ? -28 : layout.y(index) - (isPlayable ? 12 : 0))
                        .zIndex(isFocused ? Double(cards.count) : Double(index))
                }
            }
            .frame(width: geo.size.width, height: geo.size.height, alignment: .bottom)
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { value in
                        let index = isOnHand(value.location, in: geo.size)
                            ? layout.index(at: value.location.x - geo.size.width / 2)
                            : nil
                        if focused != index {
                            withAnimation(.snappy(duration: 0.15)) { focused = index }
                        }
                    }
                    .onEnded { _ in
                        let index = focused
                        withAnimation(.snappy(duration: 0.15)) { focused = nil }
                        if let index, cards.indices.contains(index) {
                            onPlay(cards[index])
                        }
                    }
            )
            .sensoryFeedback(.selection, trigger: focused) { _, new in new != nil }
        }
        .accessibilityRepresentation {
            HStack {
                ForEach(cards) { card in
                    Button(card.spokenName(dark: dark)) { onPlay(card) }
                }
            }
        }
    }

    private func isOnHand(_ point: CGPoint, in size: CGSize) -> Bool {
        point.x >= 0 && point.x <= size.width && point.y >= -80 && point.y <= size.height + 40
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

    /// Topmost card under an x offset from the fan's center (later cards sit on top).
    func index(at offset: CGFloat) -> Int {
        guard count > 1, step > 0 else { return 0 }
        let raw = Double((offset + cardWidth / 2) / step) + mid
        return min(count - 1, max(0, Int(raw.rounded(.down))))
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
