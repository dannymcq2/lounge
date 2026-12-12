import SwiftUI
import LoungeCore

public struct LobbyView: View {
    @Bindable var model: LocalTableModel
    @State private var showNameSheet = false

    public init(model: LocalTableModel) {
        self.model = model
    }

    public var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Lounge.Space.xl) {
                header
                playersSection
                actions
            }
            .padding(.horizontal, Lounge.Space.lg)
            .padding(.top, Lounge.Space.xl)
            .padding(.bottom, Lounge.Space.lg)
        }
        .scrollIndicators(.hidden)
        .sheet(isPresented: $showNameSheet) {
            if let human = model.humanPlayer {
                ChangeNameSheet(model: model, playerId: human.playerId)
            }
        }
    }

    private var header: some View {
        HStack(alignment: .top) {
            ScreenHeader(
                LoungeConfigProxy.displayName,
                subtitle: "Local table. Pass the phone between turns; hands stay hidden.",
                large: true
            )
            Button {
                model.openSettings()
            } label: {
                Image(systemName: "slider.horizontal.3")
                    .font(.system(size: 16, weight: .semibold))
                    .frame(width: 44, height: 44)
                    .loungeSurface(radius: 22, padding: 0)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Settings")
        }
    }

    private var playersSection: some View {
        VStack(alignment: .leading, spacing: Lounge.Space.sm) {
            HStack {
                SectionLabel("Players · \(model.players.count)")
                Spacer()
                Button {
                    showNameSheet = true
                } label: {
                    Label("Edit name", systemImage: "pencil")
                        .labelStyle(.titleAndIcon)
                }
                .buttonStyle(.loungeGhost)
            }
            VStack(spacing: Lounge.Space.xs) {
                ForEach(model.players) { player in
                    SeatChip(
                        name: player.displayName,
                        marker: player.marker,
                        wins: player.trophies.totalWins,
                        isActive: player.isHuman,
                        handCount: nil,
                        isHost: model.isHost(player.playerId)
                    )
                }
            }
        }
    }

    private var actions: some View {
        VStack(spacing: Lounge.Space.sm) {
            Button("Choose a game") { model.openGamePicker() }
                .buttonStyle(.loungePrimary)
            Button("Vote on a game") { model.startVote() }
                .buttonStyle(.loungeSecondary)
        }
    }
}

/// Avoid importing app target; mirror LoungeConfig.displayName.
enum LoungeConfigProxy {
    static let displayName = "Lounge"
}
