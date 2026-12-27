# phone-otp-auth (Appwrite Function + Twilio Verify)

Lightweight auth bridge for Appwrite Cloud Free tier using **Twilio Verify**.

## Setup in Appwrite Console

1. **Create an API Key** (*API Keys → Create API Key*)
   - Scopes required: `users.read`, `users.write`
2. **Create a Function** (*Functions → Create Function*)
   - **Function ID:** `phone-otp-auth`
   - **Runtime:** Node.js (`node-22` or `node-18`)
   - **Entrypoint:** `src/main.js`
   - **Build command:** `npm install`
   - **Execute access:** Add **`any`** (so unauthenticated users can log in)
3. **Add Environment Variables** (*Function → Settings → Variables*)
   - `TWILIO_ACCOUNT_SID` — from Twilio Console (`AC...`)
   - `TWILIO_AUTH_TOKEN` — from Twilio Console
   - `TWILIO_VERIFY_SERVICE_SID` — from *Twilio → Verify → Services* (`VA...`)
   - `APPWRITE_API_KEY` — the API key created in step 1
   - `TEST_PHONE` — *(optional)* e.g. `+919999999999` (skips Twilio)
   - `TEST_OTP` — *(optional)* e.g. `123456`
4. **Deploy**
   - Upload `functions/phone-otp-auth/` (or connect this GitHub repo with root directory `functions/phone-otp-auth`).

## Request / Response

- **Send OTP:**
  - Request: `{ "action": "send", "phone": "+919876543210" }`
  - Response: `{ "ok": true, "phone": "+919876543210", "mock": false }`
- **Verify OTP:**
  - Request: `{ "action": "verify", "phone": "+919876543210", "otp": "123456" }`
  - Response: `{ "ok": true, "tokenId": "...", "secret": "...", "userId": "...", "phone": "+919876543210" }`

The Flutter app exchanges `tokenId` and `secret` via `account.createSession(tokenId: tokenId, secret: secret)`.
