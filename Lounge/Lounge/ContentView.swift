import SwiftUI
import LoungeClient
import LoungeGameUI

struct ContentView: View {
    private enum Destination {
        case local
        case online
    }

    @State private var destination: Destination?
    @State private var online = OnlineTableModel()
    @State private var openedInvite = false

    var body: some View {
        NavigationStack {
            Group {
                switch destination {
                case nil:
                    home
                case .local:
                    RootFlowView(compact: false)
                case .online:
                    OnlinePlayView(model: online)
                }
            }
            .toolbar {
                if destination != nil {
                    ToolbarItem(placement: .topBarLeading) {
                        Button("Home") { destination = nil }
                    }
                }
            }
        }
        .onOpenURL { url in
            openedInvite = true
            destination = .online
            online.open(url)
        }
        .task {
            guard online.savedSessionId != nil else { return }
            try? await Task.sleep(for: .milliseconds(300))
            guard !openedInvite, destination == nil, online.session == nil else { return }
            destination = .online
            await online.resumeSavedSession()
        }
    }

    private var home: some View {
        VStack(spacing: 16) {
            Text(LoungeConfig.displayName)
                .font(.largeTitle.weight(.bold))
            Text("Pass a phone around, or play a live table.")
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
            Button {
                destination = .local
            } label: {
                Text("Pass and play")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            Button {
                destination = .online
            } label: {
                Text("Play online")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.bordered)
        }
        .padding(24)
    }
}

#Preview {
    ContentView()
}
