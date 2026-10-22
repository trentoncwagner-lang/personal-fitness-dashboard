# Private AI proxy

Node 20+ (validated on Node 24), no runtime npm dependencies. This is a personal authenticated service, not a public multi-user API. It has no application database and does not save meals or health records. Automated tests mock the external providers and exercise real HTTP endpoints.

## Install and test

```sh
cd backend
npm ci
npm test
```

## Configure secrets securely

Use your host's secret manager or an ignored local `.env` file with restrictive permissions. The `.env.example` contains **names only**:

- `FITNESS_AI_API_KEY`: an actual OpenAI API key, stored on the backend only.
- `FITNESS_BACKEND_TOKEN`: a private random access token of at least 32 characters. Generate a unique value using a password manager or a cryptographic token generator; share it only with your own app's Keychain setting. It is not the OpenAI key. Local authentication needs a real token, not an outbound-proxy placeholder.
- `FITNESS_AI_MODEL`: default `gpt-4.1-mini`; choose an available vision/Structured Outputs/function-calling compatible model for your account. No live model request was validated here.
- `PORT`: default 8787.
- `HOST`: default 127.0.0.1. Use 0.0.0.0 only in your secured hosting environment behind HTTPS.

No values belong in source, chat, screenshots or Git. Avoid shell tracing and request-body logging. If using a local file with Node 20.6+:

```sh
node --env-file=.env server.js
```

If variables are already securely injected, `npm start` works. This server validates required configuration at startup. Configure reverse-proxy request-size/time limits and end-to-end HTTPS with valid certificates. Never disable TLS checks or put the OpenAI key on the phone. Restrict this service to your own use, rotate leaked tokens and set OpenAI usage/spending limits. Add a stronger identity layer if expanding beyond one person.

The iPhone cannot reach a service using the Mac/cloud machine's `localhost`. Use your private hosted HTTPS URL. No hosting provider, public URL or deployment has been created in this session. Pick a host that can protect secrets and expose a persistent Node HTTP service behind HTTPS; configure its start command as `node backend/server.js`, with variables above and its assigned port. Hosting controls and DNS differ by provider.

After deployment, make an authenticated GET `/health` using the configured bearer token; expect `{"status":"ok"}`. This confirms routing/authentication, not OpenAI access. In the iPhone app, enable AI, enter the base HTTPS URL and **private proxy token**, then analyze a simple text description and review the result before testing photos. If a route prefix is used, configure the reverse proxy to remove it before routing to this server.

Required outbound HTTPS destinations: `api.openai.com` and `world.openfoodfacts.org`. The Open Food Facts live check in the cloud environment failed at DNS resolution (`EAI_AGAIN`); barcode behavior has been verified with provider fixtures only.

## API

All routes require `Authorization: Bearer <private token>`. POST bodies use JSON. There is intentionally no browser CORS support.

| Route | Input | Behavior |
|---|---|---|
| `GET /health` | — | Authenticated service check |
| `POST /analyze` | `description`, optional base64 JPEG/PNG data URL `image` | Vision/text Structured Output; validated per-item values and uncertainty, not saved |
| `POST /barcode` | `barcode` (8–14 digits) | Crowdsourced Open Food Facts values per 100 g; missing/incomplete data returns fallback error |
| `POST /assistant` | `message`, explicit read-tool `context` scopes | Bounded function-tool loop, answer and proposal-only writes |

Assistant read functions include daily/range nutrition, meals, latest weight, weight trend, workouts, steps, goals and report scope. For range functions, the response explicitly labels the shared range rather than pretending arbitrary requested history is available. Proposals include create/edit/delete meals and goal updates. IDs for updates/deletions must exist in explicitly shared meals. No tool can save a meal: `saveConfirmedMeal` returns `saved:false` and directs confirmation to the native app.

Request size is limited to 9 MiB, images to 8 MiB encoded; native capture reduces dimensions to 1536 px. Per-address requests are limited to 20/minute with four active requests overall. Provider requests time out; the loop is bounded to six rounds. There is no durable rate-limit state across server restarts. Reverse-proxy/header/body logs are the deployer's responsibility. OpenAI requests use `store:false`, which is not a zero-retention guarantee.
