# Lounge server (M3a)

Vapor WebSocket server for live multiplayer. It imports **LoungeCore** and keeps match seeds and full game state on the server only.

## Run locally

```bash
cd Server && swift run Run serve
```

- HTTP: `POST /v1/register`, `POST /v1/sessions`, `POST /v1/sessions/:id/join`
- WebSocket: `GET /v1/sessions/:id/ws` (Bearer token, session members only)
- Health: `GET /health`

Optional env:

- `PORT` — listen port (default Vapor default)
- `HOST` — bind address (default `0.0.0.0`)
- `LOUNGE_HOST_GRACE_SECONDS` — seconds before auto host transfer when the host disconnects (default `120`)

## Test

```bash
cd Server && swift test
```