# Lounge — Distribution (TestFlight)

Bundle IDs (do not change without reason):

- App: `com.dannymchugh.Lounge`
- Messages extension: `com.dannymchugh.Lounge.LoungeMessages`
- Team: `9XST5WS2DV`
- On-device display name: **Lounge** (`LoungeConfig.displayName` + Info plist keys) — unchanged in code
- App Store Connect listing name: **Lounge Party Games** (“Lounge” alone was taken). Bundle IDs and in-app display name stay **Lounge**.
- Deployment target: iOS **17.0**

Versioning:

- `MARKETING_VERSION` = user-facing version (e.g. `1.0`)
- `CURRENT_PROJECT_VERSION` = integer build number; **must increase** on every App Store Connect upload

## Placeholder icons

Solid teal placeholders are in:

- `Lounge/Lounge/Assets.xcassets/AppIcon.appiconset/`
- `Lounge/LoungeMessages/Assets.xcassets/iMessage App Icon.stickersiconset/`

Replace with final artwork before public TestFlight / App Store.

## Archive in Xcode

1. Open `Lounge/Lounge.xcodeproj`.
2. Select scheme **Lounge**, destination **Any iOS Device (arm64)**.
3. Product → Archive.
4. In Organizer → Distribute App → App Store Connect → Upload.

If Archive is disabled: set a physical device / “Any iOS Device”, confirm signing is Automatic with team `9XST5WS2DV`, and that both App Groups + Keychain Sharing entitlements resolve.

## Manual steps (Apple Developer / App Store Connect)

You must do these in the portal (agents cannot finish them for you):

1. Confirm **Apple Developer Program** membership is active for team `9XST5WS2DV`.
2. In **Certificates, Identifiers & Profiles**:
   - Ensure App IDs exist for `com.dannymchugh.Lounge` and `com.dannymchugh.Lounge.LoungeMessages`.
   - Enable **App Groups** (`group.com.dannymchugh.Lounge`) on both.
   - Enable **Keychain Sharing** on both.
   - Enable **Push Notifications** on the app App ID `com.dannymchugh.Lounge` and create an APNs Auth Key (`.p8`). The Messages extension does not need push. See `Server/README.md` for the `.p8` on the server, `aps-environment` (`development` now; `production` for TestFlight), and what to do if the provisioning profile does not include push yet.
3. In **App Store Connect**:
   - Create / use the app listing **Lounge Party Games** with bundle ID `com.dannymchugh.Lounge` (listing name ≠ on-device display name).
   - Answer export compliance / encryption questions.
   - After the first uploaded build appears: add yourself (and friends) to **Internal Testing**, or create an **External Testing** group (external needs Beta App Review before a public link).
4. Install via TestFlight on a real device and confirm the Messages extension appears under the App Store / iMessage apps drawer.

## Smoke TestFlight goal (end of M2)

Catch signing, extension embed, and entitlement issues early. A **public** link is not required until M3c.

## Server / push

Not required for M2 local UI. See architecture plan for M3a (Vapor + APNs plain-tap opens the main app).
