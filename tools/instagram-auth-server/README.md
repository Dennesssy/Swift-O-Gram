# Instagram Auth Server (Demo)

Production-oriented, server-assisted Instagram OAuth code exchange for Swift-O-Gram.

## Overview
Client (macOS app) launches ASWebAuthenticationSession against `/auth/start`. Server:
1. Redirects user to Facebook OAuth dialog.
2. Handles callback (`/auth/callback`): exchanges code -> short-lived token -> long-lived token.
3. Fetches Instagram Business Account ID.
4. Generates one-time OTP, stores mapping `{otp -> {access_token, business_id}}` (TTL 5 min).
5. Redirects to custom scheme `swiftogram://auth-complete?ot=OTP&state=STATE`.
6. Client calls `/auth/token?ot=OTP` to retrieve credentials; server deletes OTP.

## Endpoints
- `GET /auth/start?state=STATE` → Redirect to FB dialog.
- `GET /auth/callback` (Facebook redirect URI) → Exchange + OTP issuance.
- `GET /auth/token?ot=OTP` → JSON: `{ access_token, business_id }`.

## Environment Variables
```
PORT=3000
APP_ID=123456789012345
APP_SECRET=your_facebook_app_secret
REDIRECT_URI=http://localhost:3000/auth/callback
SCOPES=instagram_basic,instagram_content_publish,pages_show_list,pages_read_engagement
GRAPH_VERSION=v20.0
```

## Run (local)
```bash
cd tools/instagram-auth-server
npm install
npm start
```

Ensure your Facebook App settings > OAuth redirect URIs includes `http://localhost:3000/auth/callback`.

## Security Notes
- This demo uses in-memory OTP store; replace with Redis or another secure store for scaling.
- Do not log access tokens in production.
- Use HTTPS in production; set secure headers (Helmet) and rate limiting.
- Refresh long-lived tokens periodically: call the exchange endpoint again with `fb_exchange_token`.

## Token Refresh
Long-lived tokens (~60 days). Refresh endpoint:
```
GET https://graph.facebook.com/v20.0/oauth/access_token?grant_type=fb_exchange_token&client_id=APP_ID&client_secret=APP_SECRET&fb_exchange_token=LONG_TOKEN
```
Replace stored token if response is 200.

## App Review
Request required permissions (instagram_content_publish, etc.). Provide screencast showing:
1. Sign in via desktop app.
2. Post creation.
3. Publishing using Graph API.

## Custom Scheme
macOS app registers `swiftogram://auth-complete` (callbackScheme = `swiftogram`).

## Future Hardening
- Add CSRF `state` persistence server-side.
- Add per-user session & account linking.
- Encrypt tokens at rest.
- Add structured logging & monitoring.
