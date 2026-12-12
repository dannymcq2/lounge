# Lounge

iMessage party-game platform. Targets: `Lounge` (app), `LoungeMessages` (extension). Shared packages: `Packages/LoungeCore` (engines), `Packages/LoungeGameUI` (SwiftUI).

## Requirements

- Xcode 26.6+ (iOS 17 SDK)
- iOS 17.0+ deployment target

## Run locally (Milestone 2)

1. Open `Lounge/Lounge.xcodeproj` in Xcode.
2. Select scheme **Lounge** → iOS Simulator.
3. Run. You get a local lobby with mock opponents (toggle in Settings; Debug and TestFlight builds only).
4. **Choose a game** or **Vote on a game**, then play Uno.
5. Between human turns, a **pass gate** hides all hands until the next player taps Ready.
6. Change your name from the lobby or Settings (validated by `LoungeCore.DisplayName`).
7. Messages: run the **LoungeMessages** scheme (or the app and open the extension in Messages) to exercise compact vs expanded layouts (`RootFlowView(compact:)`). Compact shows only "Start a game"; the lobby lives in expanded.

### Unit tests

```bash
cd Packages/LoungeCore
swift test
```

Linux CI: `.github/workflows/loungecore-linux.yml` runs the same tests in `swift:6.0`.

## Display name

`Lounge/Lounge/LoungeConfig.swift` → `LoungeConfig.displayName` (also Info plist keys). Keep these in sync.

## Distribution / TestFlight

See [`DISTRIBUTION.md`](DISTRIBUTION.md) for archive steps and **manual** App Store Connect / Developer portal work.

## Architecture

Project plan lives in the agent store: `docs/lounge-architecture-plan.md`.
