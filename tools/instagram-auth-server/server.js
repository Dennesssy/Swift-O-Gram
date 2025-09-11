import express from 'express';
import fetch from 'node-fetch';
import { randomUUID } from 'uuid';

const app = express();
const PORT = process.env.PORT || 3000;
const APP_ID = process.env.APP_ID;
const APP_SECRET = process.env.APP_SECRET;
const REDIRECT_URI = process.env.REDIRECT_URI || `http://localhost:${PORT}/auth/callback`;
const SCOPES = process.env.SCOPES || 'instagram_basic,instagram_content_publish,pages_show_list,pages_read_engagement';
const GRAPH_VERSION = process.env.GRAPH_VERSION || 'v20.0';

if (!APP_ID || !APP_SECRET) {
  console.warn('[WARN] APP_ID or APP_SECRET not set. OAuth flow will fail.');
}

// In-memory ephemeral stores (replace with Redis in prod)
const otpStore = new Map(); // otp -> { access_token, business_id, expires }
const stateStore = new Set(); // track issued states for CSRF (clear lazily)

// Utility cleanup
setInterval(() => {
  const now = Date.now();
  for (const [otp, rec] of otpStore.entries()) {
    if (rec.expires < now) otpStore.delete(otp);
  }
}, 60_000).unref();

function issueState() {
  const s = randomUUID().replace(/-/g, '').slice(0, 32);
  stateStore.add(s);
  return s;
}

app.get('/auth/start', (req, res) => {
  const state = req.query.state && typeof req.query.state === 'string' ? req.query.state : issueState();
  if (!req.query.state) {
    // If client didn't supply, we generated; send back for debug
    console.log('[INFO] Generated state', state);
  } else {
    stateStore.add(state);
  }
  const dialog = new URL(`https://www.facebook.com/${GRAPH_VERSION}/dialog/oauth`);
  dialog.searchParams.set('client_id', APP_ID || '');
  dialog.searchParams.set('redirect_uri', REDIRECT_URI);
  dialog.searchParams.set('state', state);
  dialog.searchParams.set('scope', SCOPES);
  res.redirect(dialog.toString());
});

app.get('/auth/callback', async (req, res) => {
  const { code, state } = req.query;
  if (!code || !state || typeof code !== 'string' || typeof state !== 'string') {
    return res.status(400).send('Missing code/state');
  }
  if (!stateStore.has(state)) {
    return res.status(400).send('Invalid state');
  }
  // Exchange code -> short token
  try {
    const shortURL = new URL(`https://graph.facebook.com/${GRAPH_VERSION}/oauth/access_token`);
    shortURL.searchParams.set('client_id', APP_ID || '');
    shortURL.searchParams.set('redirect_uri', REDIRECT_URI);
    shortURL.searchParams.set('client_secret', APP_SECRET || '');
    shortURL.searchParams.set('code', code);
    const shortResp = await fetch(shortURL);
    const shortData = await shortResp.json();
    if (!shortResp.ok) {
      console.error('[ERROR] short exchange', shortData);
      return res.status(500).send('Code exchange failed');
    }
    const shortToken = shortData.access_token;

    // Exchange short -> long token
    const longURL = new URL(`https://graph.facebook.com/${GRAPH_VERSION}/oauth/access_token`);
    longURL.searchParams.set('grant_type', 'fb_exchange_token');
    longURL.searchParams.set('client_id', APP_ID || '');
    longURL.searchParams.set('client_secret', APP_SECRET || '');
    longURL.searchParams.set('fb_exchange_token', shortToken);
    const longResp = await fetch(longURL);
    const longData = await longResp.json();
    if (!longResp.ok) {
      console.error('[ERROR] long exchange', longData);
      return res.status(500).send('Long-lived exchange failed');
    }
    const longToken = longData.access_token;

    // Fetch IG business id (simplest path: /me?fields=instagram_business_account)
    const meURL = new URL(`https://graph.facebook.com/${GRAPH_VERSION}/me`);
    meURL.searchParams.set('fields', 'instagram_business_account');
    meURL.searchParams.set('access_token', longToken);
    const meResp = await fetch(meURL);
    const meData = await meResp.json();
    if (!meResp.ok) {
      console.error('[ERROR] me fetch', meData);
      return res.status(500).send('Failed to fetch IG business account');
    }
    const businessId = meData.instagram_business_account && meData.instagram_business_account.id ? meData.instagram_business_account.id : '';

    const otp = randomUUID().replace(/-/g, '').slice(0, 32);
    otpStore.set(otp, { access_token: longToken, business_id: businessId, expires: Date.now() + 5 * 60_000 });

    const redirect = `swiftogram://auth-complete?ot=${otp}&state=${state}`;
    res.redirect(redirect);
  } catch (e) {
    console.error('[ERROR] callback flow', e);
    res.status(500).send('Internal error');
  }
});

app.get('/auth/token', (req, res) => {
  const { ot } = req.query;
  if (!ot || typeof ot !== 'string') return res.status(400).json({ error: 'Missing OTP' });
  const rec = otpStore.get(ot);
  if (!rec) return res.status(404).json({ error: 'Invalid or expired OTP' });
  otpStore.delete(ot);
  res.json({ access_token: rec.access_token, business_id: rec.business_id });
});

app.get('/', (_req, res) => res.send('Instagram Auth Server OK'));

app.listen(PORT, () => {
  console.log(`[INFO] Auth server listening on :${PORT}`);
});
