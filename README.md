# Lounge

iMessage party-game platform. App target `Lounge`, Messages extension `LoungeMessages`, shared engine package `Packages/LoungeCore`.

## Requirements

- Xcode 26.6+ (or any toolchain that can build iOS 17)
- iOS 17.0+ deployment target
- Swift 5.9+

## Display name

User-facing name is **Lounge**, defined once in `Lounge/Lounge/LoungeConfig.swift` (`LoungeConfig.displayName`) and mirrored in both targets’ `INFOPLIST_KEY_CFBundleDisplayName`.

## Run unit tests (LoungeCore)

```bash
cd Packages/LoungeCore
swift test
```

On Linux (server CI), the same command should pass — engines use a seedable SplitMix64 PRNG, not `SystemRandomNumberGenerator`, for dealing.

## Open in Xcode

Open `Lounge/Lounge.xcodeproj`. The local package `Packages/LoungeCore` is already linked to both targets.

## Architecture

See the project plan (agent store): `docs/lounge-architecture-plan.md`.
