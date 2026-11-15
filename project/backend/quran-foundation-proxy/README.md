# Thakkirni Quran Foundation proxy

This tiny Node 18+ HTTP proxy keeps Quran Foundation OAuth credentials on the server. The Flutter app must call this proxy, never the OAuth token endpoint directly.

## Run

```bash
cp .env.example .env
# Set the values in your hosting provider's secret/environment settings.
node server.mjs
```

Required server environment variables:

- `QF_CLIENT_ID`
- `QF_CLIENT_SECRET`
- `QF_ENV=prelive|production`
- `QF_SCOPES` — must match scopes actually approved in Developer Console. The template requests only Quran, metadata, and Content Sync scopes; add other scopes only after approval.

Check process health with `GET /health` and OAuth readiness with `GET /ready`. The readiness route requests a token and returns HTTP 503 if authentication or scope approval fails; it never returns the token or client secret.

Set the Flutter build URL:

```bash
flutter run --dart-define=QURAN_BACKEND_URL=https://your-proxy.example.com
```

## Routes exposed to the app

- `GET /quran/chapters?language=ar`
- `GET /quran/pages/lookup?chapter_number=1` — fixed to Mushaf ID 1 (QCF V2)
- `GET /quran/pages/:page/verses` — fixed to Mushaf ID 1 and requests `words=true&word_fields=code_v2,text_qpc_hafs`
- `GET /quran/chapters/:chapter/verses?page=1&per_page=50`
- `GET /quran/tafsir-resources?language=ar`
- `GET /quran/tafsirs/:resourceId/by_chapter/:chapter?page=1&per_page=50`
- `GET /quran/chapter-reciters?language=ar`
- `GET /quran/chapter-recitations/:reciterId/:chapter?segments=false`
- `GET /quran/content-sync?bootstrap=true&resources=tafsirs:ID&per_page=100`
- `GET /quran/content-snapshots/:resourceGroup/:resourceId`

The proxy caches the OAuth token in memory until shortly before expiry and retries an upstream `401` once. It does not log secrets or tokens.

## Environment warning

Quran Foundation's pre-live dataset is for testing and contains only Al-Fatihah and Al-Baqarah. A complete Quran requires production API access approved by Quran Foundation. Do not point a release app at pre-live and claim it has full online content.

## Production hardening before public deployment

Add TLS termination, request rate limiting, abuse controls, monitoring, a restrictive CORS policy if browser clients are ever added, and a deployment secret manager. Do not commit `.env` or real credentials.
