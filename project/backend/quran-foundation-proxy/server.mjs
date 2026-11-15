import http from 'node:http';
import { URL } from 'node:url';

const port = Number(process.env.PORT ?? 8787);
const environment = process.env.QF_ENV ?? 'production';
const authHosts = {
  prelive: 'https://prelive-oauth2.quran.foundation',
  production: 'https://oauth2.quran.foundation',
};
const apiHosts = {
  prelive: 'https://apis-prelive.quran.foundation/content/api/v4',
  production: 'https://apis.quran.foundation/content/api/v4',
};
if (!authHosts[environment]) throw new Error('QF_ENV must be prelive or production.');
for (const name of ['QF_CLIENT_ID', 'QF_CLIENT_SECRET']) {
  if (!process.env[name]) throw new Error(`${name} is required; configure it on the server only.`);
}

// Set QF_SCOPES to the scopes approved for this app in Quran Foundation's
// Developer Console. New server apps commonly use granular scopes.
const scopes = (process.env.QF_SCOPES ?? 'content.quran.read content.metadata.read content.sync.read')
  .trim().split(/\s+/).filter(Boolean);
const clientId = process.env.QF_CLIENT_ID;
const clientSecret = process.env.QF_CLIENT_SECRET;
let token = null;
let tokenExpiresAt = 0;
let tokenRequest = null;

async function getToken(force = false) {
  if (!force && token && Date.now() < tokenExpiresAt - 90_000) return token;
  if (tokenRequest) return tokenRequest;
  tokenRequest = (async () => {
    const basic = Buffer.from(`${clientId}:${clientSecret}`).toString('base64');
    const response = await fetch(`${authHosts[environment]}/oauth2/token`, {
      method: 'POST',
      headers: {
        authorization: `Basic ${basic}`,
        'content-type': 'application/x-www-form-urlencoded',
        'user-agent': 'Thakkirni/1.0',
      },
      body: new URLSearchParams({ grant_type: 'client_credentials', scope: scopes.join(' ') }),
    });
    if (!response.ok) throw new Error(`Quran Foundation token request failed (${response.status}).`);
    const data = await response.json();
    if (typeof data.access_token !== 'string' || !Number.isFinite(data.expires_in)) {
      throw new Error('Quran Foundation returned an invalid OAuth token response.');
    }
    token = data.access_token;
    tokenExpiresAt = Date.now() + data.expires_in * 1000;
    return token;
  })();
  try { return await tokenRequest; } finally { tokenRequest = null; }
}

async function qfGet(path, query = {}) {
  const url = new URL(`${apiHosts[environment]}${path}`);
  for (const [key, value] of Object.entries(query)) {
    if (value !== undefined && value !== null) url.searchParams.set(key, String(value));
  }
  for (let attempt = 0; attempt < 2; attempt++) {
    const accessToken = await getToken(attempt === 1);
    const response = await fetch(url, {
      headers: {
        accept: 'application/json',
        'x-auth-token': accessToken,
        'x-client-id': clientId,
        'user-agent': 'Thakkirni/1.0',
      },
    });
    if (response.status === 401 && attempt === 0) continue;
    const body = await response.text();
    if (!response.ok) {
      const error = new Error(`Quran Foundation API failed (${response.status}).`);
      error.status = response.status;
      error.details = body.slice(0, 1000);
      throw error;
    }
    return body ? JSON.parse(body) : {};
  }
  throw new Error('Quran Foundation authentication retry failed.');
}

function send(res, status, payload, { noStore = false } = {}) {
  res.writeHead(status, {
    'content-type': 'application/json; charset=utf-8',
    'cache-control': noStore ? 'no-store' : 'private, max-age=60',
    'x-content-type-options': 'nosniff',
  });
  res.end(JSON.stringify(payload));
}
function number(value, min, max, label) {
  const parsed = Number(value);
  if (!Number.isInteger(parsed) || parsed < min || parsed > max) throw new Error(`Invalid ${label}.`);
  return parsed;
}

const server = http.createServer(async (req, res) => {
  if (req.method !== 'GET') return send(res, 405, { error: 'method_not_allowed' });
  const url = new URL(req.url, `http://${req.headers.host ?? 'localhost'}`);
  try {
    let data;
    if (url.pathname === '/health') {
      return send(res, 200, {
        status: 'ok',
        provider: 'Quran Foundation',
        environment,
        credentialsConfigured: Boolean(clientId && clientSecret),
        requiredScopes: ['content.quran.read', 'content.metadata.read', 'content.sync.read'],
      });
    } else if (url.pathname === '/ready') {
      try {
        await getToken();
        return send(res, 200, {
          status: 'ready',
          provider: 'Quran Foundation',
          environment,
          oauth: 'authenticated',
          requestedScopes: scopes,
        }, { noStore: true });
      } catch (error) {
        return send(res, 503, {
          status: 'not_ready',
          provider: 'Quran Foundation',
          environment,
          oauth: 'unavailable',
          reason: error.message,
        }, { noStore: true });
      }
    } else if (url.pathname === '/quran/chapters') {
      data = await qfGet('/chapters', { language: url.searchParams.get('language') ?? 'ar' });
    } else if (url.pathname === '/quran/pages/lookup') {
      data = await qfGet('/pages/lookup', {
        chapter_number: number(url.searchParams.get('chapter_number'), 1, 114, 'chapter_number'),
        mushaf: 1,
      });
    } else if ((url.pathname.match(/^\/quran\/pages\/(\d+)\/verses$/))) {
      const [, page] = url.pathname.match(/^\/quran\/pages\/(\d+)\/verses$/);
      data = await qfGet(`/verses/by_page/${number(page, 1, 604, 'page')}`, {
        mushaf: 1,
        words: 'true',
        word_fields: 'code_v2,text_qpc_hafs',
      });
    } else if ((url.pathname.match(/^\\/quran\\/ayahs\\/(\\d+):(\\d+)\\/hadith-references$/))) {
      const [, chapter, verse] = url.pathname.match(/^\\/quran\\/ayahs\\/(\\d+):(\\d+)\\/hadith-references$/);
      data = await qfGet(`/verses/by_ayah/${number(chapter, 1, 114, 'chapter')}/hadith_references`, {
        language: url.searchParams.get('language') ?? 'ar',
      });
    } else if ((url.pathname.match(/^\\/quran\\/ayahs\\/(\\d+):(\\d+)\\/hadiths$/))) {
      const [, chapter, verse] = url.pathname.match(/^\\/quran\\/ayahs\\/(\\d+):(\\d+)\\/hadiths$/);
      data = await qfGet(`/verses/by_ayah/${number(chapter, 1, 114, 'chapter')}/hadiths`, {
        language: url.searchParams.get('language') ?? 'ar',
        page: number(url.searchParams.get('page') ?? '1', 1, 100000, 'page'),
        limit: number(url.searchParams.get('limit') ?? '4', 1, 5, 'limit'),
      });
    } else if (url.pathname === '/quran/tafsir-resources') {
      data = await qfGet('/resources/tafsirs', { language: url.searchParams.get('language') ?? 'ar' });
    } else if ((url.pathname.match(/^\/quran\/tafsirs\/(\d+)\/by_chapter\/(\d+)$/))) {
      const [, resourceId, chapter] = url.pathname.match(/^\/quran\/tafsirs\/(\d+)\/by_chapter\/(\d+)$/);
      data = await qfGet(`/tafsirs/${number(resourceId, 1, 100000, 'resource id')}/by_chapter/${number(chapter, 1, 114, 'chapter')}`, {
        page: number(url.searchParams.get('page') ?? '1', 1, 10000, 'page'),
        per_page: number(url.searchParams.get('per_page') ?? '50', 1, 50, 'per_page'),
      });
    } else if (url.pathname === '/quran/content-sync') {
      const nextPageUrl = url.searchParams.get('next_page_url');
      let query;
      if (nextPageUrl) {
        const parsed = new URL(nextPageUrl, 'https://qf-relative.invalid');
        if (parsed.origin !== 'https://qf-relative.invalid' || parsed.pathname !== '/api/v4/resources/sync') {
          throw Object.assign(new Error('Invalid Content Sync next_page_url path.'), { status: 400 });
        }
        query = Object.fromEntries(parsed.searchParams.entries());
        if (!query.cursor) throw Object.assign(new Error('Content Sync next_page_url has no cursor.'), { status: 400 });
        if (!query.per_page) {
          query.per_page = number(url.searchParams.get('per_page') ?? '100', 1, 100, 'per_page');
        }
      } else {
        query = {
          resources: url.searchParams.get('resources'),
          bootstrap: url.searchParams.get('bootstrap') === 'true' ? 'true' : undefined,
          sync_token: url.searchParams.get('sync_token'),
          per_page: number(url.searchParams.get('per_page') ?? '100', 1, 100, 'per_page'),
        };
      }
      data = await qfGet('/resources/sync', query);
    } else if (url.pathname === '/quran/content-snapshot') {
      const snapshotUrl = url.searchParams.get('snapshot_url') ?? '';
      const parsed = new URL(snapshotUrl, 'https://qf-relative.invalid');
      const match = parsed.pathname.match(/^\/api\/v4\/resources\/snapshots\/(quran_core|mushafs|translations|word_by_word_translations|word_by_word_transliterations|tafsirs|recitations|chapter_recitations|articles)\/(\d+)$/);
      if (parsed.origin !== 'https://qf-relative.invalid' || !match) {
        throw Object.assign(new Error('Invalid Content Sync snapshot_url path.'), { status: 400 });
      }
      const [, group, id] = match;
      data = await qfGet(`/resources/snapshots/${group}/${number(id, 1, 100000, 'snapshot resource id')}`);
    } else if (url.pathname === '/quran/chapter-reciters') {
      data = await qfGet('/resources/chapter_reciters', { language: url.searchParams.get('language') ?? 'ar' });
    } else if ((url.pathname.match(/^\/quran\/chapter-recitations\/(\d+)\/(\d+)$/))) {
      const [, reciter, chapter] = url.pathname.match(/^\/quran\/chapter-recitations\/(\d+)\/(\d+)$/);
      data = await qfGet(`/chapter_recitations/${number(reciter, 1, 100000, 'reciter id')}/${number(chapter, 1, 114, 'chapter')}`, {
        segments: url.searchParams.get('segments') === 'true',
      });
    } else if ((url.pathname.match(/^\/quran\/chapters\/(\d+)\/verses$/))) {
      const [, chapter] = url.pathname.match(/^\/quran\/chapters\/(\d+)\/verses$/);
      data = await qfGet(`/verses/by_chapter/${number(chapter, 1, 114, 'chapter')}`, {
        page: number(url.searchParams.get('page') ?? '1', 1, 10000, 'page'),
        per_page: number(url.searchParams.get('per_page') ?? '50', 1, 50, 'per_page'),
        fields: 'text_uthmani,verse_key,verse_number,page_number,juz_number',
      });
    } else {
      return send(res, 404, { error: 'not_found' });
    }
    return send(res, 200, data, { noStore: url.pathname === '/quran/content-sync' });
  } catch (error) {
    const status = error.status ?? (error.message.startsWith('Invalid ') ? 400 : 502);
    // Never log access tokens or client secrets.
    console.error(`[quran-proxy] ${status}: ${error.message}`);
    let upstream = null;
    try { upstream = error.details ? JSON.parse(error.details) : null; } catch { /* non-JSON upstream error */ }
    if (upstream?.error?.code) {
      return send(res, status, { error: upstream.error }, { noStore: url.pathname === '/quran/content-sync' });
    }
    return send(res, status, { error: 'upstream_error', message: error.message }, { noStore: url.pathname === '/quran/content-sync' });
  }
});
server.listen(port, '0.0.0.0', () => console.log(`Thakkirni Quran proxy listening on ${port}`));
