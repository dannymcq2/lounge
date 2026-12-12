# Lounge server (M3a)

Vapor WebSocket server for live multiplayer. It imports **LoungeCore** and keeps match seeds and full game state on the server only.

## Run locally

```bash
cd Server && swift run Run serve
```

- HTTP: `POST /v1/register`, `POST /v1/sessions`, `POST /v1/sessions/:id/join`, `POST /v1/devices`
- WebSocket: `GET /v1/sessions/:id/ws` (Bearer token, session members only)
- Health: `GET /health`

`POST /v1/devices` takes `{ "token": "<hex APNs device token>" }` and a Bearer access token. One token is stored per player.

The socket sends a ping every 15 seconds. If that ping is still unanswered when the next one is due, WebSocketKit closes the connection, so a dead client is dropped without a second timer. Clients reconnect with backoff and apply the newest snapshot whose `seq` is not older than the one they already applied.

Optional env:

- `PORT` — listen port (default Vapor default). Fly sets this.
- `HOST` — bind address (default `0.0.0.0`)
- `LOUNGE_HOST_GRACE_SECONDS` — seconds before auto host transfer when the host disconnects (default `120`)

### Your-turn push

When a match is in progress and the turn changes to a player with no open socket, the server sends a plain alert (`Your turn`). The payload is the alert plus `sessionId`. It does not include cards, seeds, or hands. Tapping the notification opens the Lounge app. There is no universal link and no notification-service extension.

If the APNs settings below are missing or incomplete, the server logs that and skips the push. The game still runs. Do not commit a `.p8` key.

- `APNS_KEY_ID` — Key ID from the Apple Developer portal
- `APNS_TEAM_ID` — team id (`9XST5WS2DV`)
- `APNS_BUNDLE_ID` — `com.dannymchugh.Lounge`
- `APNS_KEY` — the `.p8` PEM contents (newlines may be `\n`), or `APNS_KEY_PATH` — a path to that file on the server
- `APNS_ENVIRONMENT` — `sandbox` (default, Xcode device installs) or `production` (TestFlight and App Store)

## Test

```bash
cd Server && swift test
```

## Fly.io

Docker and the Fly CLI are not required to work on the code. Deploy is manual.

Files at the repo root:

- `Dockerfile` — Swift 6 Linux image. It builds `Run` and starts `Run serve`. `PORT` and `HOST` come from the environment.
- `fly.toml` — app name placeholder `lounge-change-me`, `min_machines_running = 1`, HTTP on port 8080, health check `GET /health`. `auto_stop_machines` is off so the machine does not sleep.

Do these yourself:

1. Create a [Fly.io](https://fly.io) account and install the `fly` CLI (`fly auth login`).
2. Edit `app` in `fly.toml` to a name your account owns.
3. From the **repo root** (the Dockerfile needs `Server/` and `Packages/LoungeCore`):

   ```bash
   fly launch
   fly deploy
   ```

   `fly launch` may offer to overwrite `fly.toml`. Keep `min_machines_running = 1` and the `/health` check. Do not turn on scale-to-zero.
4. Put the APNs secrets on the app, not in git:

   ```bash
   fly secrets set \
     APNS_KEY_ID="…" \
     APNS_TEAM_ID="9XST5WS2DV" \
     APNS_BUNDLE_ID="com.dannymchugh.Lounge" \
     APNS_ENVIRONMENT="production" \
     APNS_KEY="$(cat AuthKey_XXXX.p8)"
   ```

   Use `APNS_ENVIRONMENT=sandbox` only for tokens from Xcode-installed builds.

## Apple push capability (manual)

The app entitlement `aps-environment` is `development`, which matches an Xcode device install. The simulator will not receive a real device token; that is expected.

In the Apple Developer portal (team `9XST5WS2DV`):

1. Identifiers → App ID `com.dannymchugh.Lounge` → enable **Push Notifications** → save. The Messages extension App ID does not need push.
2. Keys → create an **Apple Push Notifications service (APNs)** key, download the `.p8` once, and note the Key ID. The key stays on the server only.
3. If a device build fails because the provisioning profile has no Push capability, enable the capability on the App ID (step 1), then in Xcode use Signing & Capabilities → try again so Automatic Signing refreshes the profile. Agents cannot finish that portal step.
4. Before a TestFlight or App Store archive, set `aps-environment` in `Lounge/Lounge/Lounge.entitlements` to `production` (or let the distribution profile require that value). Sandbox tokens and production tokens are not interchangeable; set `APNS_ENVIRONMENT` to match.
