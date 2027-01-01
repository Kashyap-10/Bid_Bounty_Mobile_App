# Friends Auction Game — Complete API Reference

Complete REST and WebSocket API reference for both the **User App** and the **Admin Panel**, generated directly from the backend controllers and DTOs.

---

## 1. Base URLs & Global Conventions

| Environment | HTTP Base URL | WebSocket Base URL |
|---|---|---|
| Local / Dev | `http://localhost:8090` | `ws://localhost:8090` |
| Staging / Prod | `https://<your-domain>` | `wss://<your-domain>` |

Interactive Swagger UI (enabled in `dev` and `staging`, disabled in `prod`):
- Swagger UI: `GET /swagger-ui.html`
- OpenAPI JSON: `GET /v3/api-docs`

### Headers
- **Content-Type:** `application/json` (except CSV import which uses `multipart/form-data`)
- **Authorization:** `Bearer <accessToken>` on all authenticated endpoints
- **X-Request-Id** *(optional)*: Client-supplied correlation ID (echoed back in the response header; generated server-side if omitted)

### JSON & Timestamp Rules
- **Null fields are omitted** in JSON responses (`spring.jackson.default-property-inclusion: non_null`). Treat absent optional fields as `null`.
- All timestamps are **ISO-8601 UTC strings** (e.g. `"2026-12-27T12:00:00Z"`).
- All auction money values (`wallet`, `basePrice`, `increment`, `balance`, `price`, `currentBid`, `amount`) are **whole integers** (`long`).
- All auction money values (`wallet`, `basePrice`, `increment`, `balance`, `price`, `currentBid`, `amount`, `players.basePrice`) are **whole integers** (`long`, in Rupees on rupee-scale tournaments).

### CORS & Origin Rules
- REST CORS applies to `/api/**` with origins configured via `ADMIN_ORIGIN` (comma-separated).
- Allowed methods: `GET, POST, PUT, PATCH, DELETE, OPTIONS`
- Allowed headers: `Authorization, Content-Type, X-Request-Id`
- Exposed headers: `X-Request-Id`
- WebSocket browser connections must match an origin in `ADMIN_ORIGIN` (non-browser/mobile clients without an `Origin` header are allowed and still authenticate via `AUTH`).

### Standard Error Format (RFC 7807 Problem Details)
All REST errors return `Content-Type: application/problem+json`:

```json
{
  "type": "about:blank",
  "title": "Conflict",
  "status": 409,
  "detail": "Room is full",
  "instance": "/api/v1/rooms/join",
  "code": "ROOM_FULL"
}
```

Extra fields appear on specific errors:
- `VALIDATION_ERROR` (`400`): includes `errors: [{ "field": "...", "message": "..." }]`
- `OTP_RESEND_TOO_SOON` (`429`): includes `retryAfterSeconds`
- `IMPORT_VALIDATION_FAILED` (`422`): includes `errors: [{ "row": 3, "message": "..." }]` (`row: 0` = file/header error)

### Access Control Summary
- **Public:** `/api/v1/auth/**`, `/actuator/health`, `/actuator/health/**`, `/v3/api-docs/**`, `/swagger-ui/**`
- **Authenticated User (`USER` or `ADMIN`):** `/api/v1/me/**`, `/api/v1/tournaments`, `/api/v1/rooms/**`
- **Admin Only (`ROLE_ADMIN`):** `/api/v1/admin/**`
- **WebSocket:** `/ws/rooms/{roomId}` — handshake is open, but first frame **must** be `AUTH` with a valid access token and membership in the room.

---

## 2. Health Check

### `GET /actuator/health`
Public liveness/readiness check (also exposes `/actuator/health/liveness` and `/actuator/health/readiness`).

- **Auth:** None
- **Response `200 OK`:**
```json
{
  "status": "UP"
}
```
*(Detailed component health is only shown when authorized.)*

---

## 3. Authentication API (Public — User & Admin)

Base path: `/api/v1/auth`

Phone OTP login works identically for both users and admins. Any phone listed in `ADMIN_PHONES` automatically receives the `ADMIN` role on login. In `dev`, the 6-digit OTP is printed to the backend console.

- Access token TTL: **15 minutes** (JWT HS256)
- Refresh token TTL: **30 days** (rotated on every `/refresh`; reusing a revoked refresh token revokes all tokens for that user)

### 3.1 Request OTP
`POST /api/v1/auth/otp/request`

Requests a 6-digit OTP code. Rate-limited by resend wait (`60s`), daily phone limit (`10`), and daily IP limit (`20`).

- **Auth:** None
- **Request Body:**
```json
{
  "phone": "9876543210"
}
```
  - `phone` *(string, required)*: `8–15` digits with optional leading `+` (`^\+?[1-9]\d{7,14}$`).
- **Response `200 OK`:**
```json
{
  "expiresInSeconds": 300,
  "resendAfterSeconds": 60
}
```
- **Common Errors:** `VALIDATION_ERROR` (400), `PHONE_NOT_ALLOWED` (403, staging only), `OTP_RESEND_TOO_SOON` (429), `OTP_DAILY_LIMIT` (429), `OTP_SEND_FAILED` (503), `OTP_SERVICE_UNAVAILABLE` (503).

### 3.2 Verify OTP
`POST /api/v1/auth/otp/verify`

Verifies the OTP, creates the user account on first login (or fetches existing), and returns an access + refresh token pair.

- **Auth:** None
- **Request Body:**
```json
{
  "phone": "9876543210",
  "code": "123456"
}
```
  - `phone` *(string, required)*: `^\+?[1-9]\d{7,14}$`
  - `code` *(string, required)*: exactly 6 digits (`^\d{6}$`)
- **Response `200 OK`:**
```json
{
  "accessToken": "<jwt>",
  "refreshToken": "<opaque-token>",
  "tokenType": "Bearer",
  "expiresIn": 900,
  "user": {
    "id": 1,
    "phone": "9876543210",
    "name": "Krishna",
    "role": "USER",
    "createdAt": "2026-12-27T11:30:00Z"
  }
}
```
  - `user.role`: `"USER"` or `"ADMIN"`
  - `user.name`: omitted if not set yet (prompt user to complete profile via `PATCH /api/v1/me`)
- **Common Errors:** `OTP_EXPIRED` (401), `OTP_INVALID` (401), `OTP_TOO_MANY_ATTEMPTS` (401, max 5 attempts), `OTP_SERVICE_UNAVAILABLE` (503).

### 3.3 Refresh Tokens
`POST /api/v1/auth/refresh`

Rotates the refresh token and returns a fresh access + refresh token pair. Always replace the stored refresh token with the new one returned.

- **Auth:** None
- **Request Body:**
```json
{
  "refreshToken": "<opaque-token>"
}
```
  - `refreshToken` *(string, required, max 200 chars)*
- **Response `200 OK`:** Same `TokenResponse` as `/otp/verify`.
- **Common Errors:** `REFRESH_TOKEN_INVALID` (401), `UNAUTHENTICATED` (401, deleted account).

### 3.4 Logout
`POST /api/v1/auth/logout`

Revokes the supplied refresh token.

- **Auth:** None
- **Request Body:**
```json
{
  "refreshToken": "<opaque-token>"
}
```
- **Response `204 No Content`**

---

## 4. Profile & Device API (User App & Admin)

Base path: `/api/v1/me` — **Auth:** Bearer token required.

### 4.1 Get Current Profile
`GET /api/v1/me`

Returns the signed-in user's profile.

- **Response `200 OK`:**
```json
{
  "id": 1,
  "phone": "9876543210",
  "name": "Krishna",
  "role": "USER",
  "createdAt": "2026-12-27T11:30:00Z"
}
```

### 4.2 Update Profile
`PATCH /api/v1/me`

Updates the user's display name (shown in rooms and lobbies).

- **Request Body:**
```json
{
  "name": "Krishna"
}
```
  - `name` *(string, required, max 80 chars)*
- **Response `200 OK`:** Updated `UserResponse`.

### 4.3 Delete Account
`DELETE /api/v1/me`

Revokes all refresh tokens, deletes device tokens, clears `phone` and `name`, marks the account deleted, and keeps an anonymized user row so past room histories remain intact (displayed as `"Player"`).

- **Response `204 No Content`**

### 4.4 Register Push Device Token
`POST /api/v1/me/devices`

Registers (or reassigns) a device push token (e.g. FCM token) for the current user.

- **Request Body:**
```json
{
  "token": "<fcm-device-token>",
  "platform": "android"
}
```
  - `token` *(string, required, max 512 chars)*
  - `platform` *(string, optional, max 20 chars)*: e.g. `"android"`, `"ios"`, `"web"`
- **Response `204 No Content`**

### 4.5 Remove Push Device Token
`DELETE /api/v1/me/devices?token=<fcm-device-token>`

Removes a device token for the current user (call on logout if applicable).

- **Query Param:** `token` *(string, required)*
- **Response `204 No Content`**

---

## 5. Tournaments API (User App)

Base path: `/api/v1/tournaments` — **Auth:** Bearer token required.

### 5.1 List Active Tournaments
`GET /api/v1/tournaments`

Returns all `ACTIVE` tournaments with their ordered auction categories and total player count. Use this when building the "Create Room" screen.

- **Response `200 OK`:**
```json
[
  {
    "id": 1,
    "name": "IPL 2026",
    "format": "IPL",
    "status": "ACTIVE",
    "categories": [
      {
        "id": 1,
        "tournamentId": 1,
        "code": "S",
        "sortOrder": 0,
        "basePrice": 100,
        "increment": 10
      }
    ],
    "playerCount": 35,
    "createdAt": "2026-12-27T11:00:00Z",
    "updatedAt": "2026-12-27T11:00:00Z"
  }
]
```

---

## 6. Rooms API (User App)

Base path: `/api/v1/rooms` — **Auth:** Bearer token required.

Room status lifecycle: `LOBBY` → `LIVE` ↔️ `PAUSED` → `COMPLETED` → `ARCHIVED`.

`RoomRules` are **frozen at room creation** so later admin changes to category prices or scoring never affect existing rooms.

### 6.1 Create Room
`POST /api/v1/rooms`

Creates a new room in `LOBBY` status and joins the current user as creator.

- **Request Body:**
```json
{
  "tournamentId": 1,
  "name": "Office League",
  "maxMembers": 8,
  "wallet": 1000,
  "squadSize": 6,
  "teamName": "Mumbai Strikers"
}
```
  - `tournamentId` *(long, required)*: must be an `ACTIVE` tournament with categories
  - `name` *(string, required, max 100 chars)*
  - `maxMembers` *(int, required, `2..20`)*
  - `wallet` *(long, required, positive)*: must be `>= squadSize × lowestBasePrice`
  - `squadSize` *(int, required, `1..6`)*
  - `teamName` *(string, optional, max 60 chars)*: creator's team name
- **Response `201 Created`:**
```json
{
  "id": 10,
  "tournamentId": 1,
  "tournamentName": "IPL 2026",
  "creatorId": 1,
  "name": "Office League",
  "inviteCode": "AB12CD34",
  "maxMembers": 8,
  "wallet": 1000,
  "squadSize": 6,
  "status": "LOBBY",
  "rules": {
    "bidSeconds": 10,
    "lastRoundEnabled": true,
    "lowestBasePrice": 20,
    "incrementTiers": [
      { "minAmount": 0, "increment": 500000 },
      { "minAmount": 10000000, "increment": 1000000 },
      { "minAmount": 20000000, "increment": 2500000 }
    ],
    "scoring": {
      "run": 1,
      "fourBonus": 1,
      "sixBonus": 2,
      "wicket": 25,
      "maiden": 12,
      "catchPoints": 8,
      "stumping": 8,
      "runOut": 6
    }
  },
  "version": 0,
  "createdAt": "2026-12-27T12:00:00Z",
  "updatedAt": "2026-12-27T12:00:00Z",
  "members": [
    {
      "id": 100,
      "userId": 1,
      "displayName": "Krishna",
      "teamName": "Mumbai Strikers",
      "balance": 1000,
      "squadCount": 0,
      "creator": true
    }
  ]
}
```
  - `auctionEndedAt` is omitted until status becomes `COMPLETED`.
- **Common Errors:** `TOURNAMENT_NOT_FOUND` (404), `TOURNAMENT_NOT_ACTIVE` (409), `NO_CATEGORIES` (409), `INVALID_ROOM_RULES` (400).

### 6.2 Join Room
`POST /api/v1/rooms/join`

Joins a `LOBBY` room using its invite code. Rate-limited (`30` requests per 10 minutes per user).

- **Request Body:**
```json
{
  "inviteCode": "AB12CD34",
  "teamName": "Chennai Titans"
}
```
  - `inviteCode` *(string, required, max 16 chars)*
  - `teamName` *(string, required, max 60 chars)*: unique per room
- **Response `200 OK`:** `RoomDetailResponse` (same shape as `POST /api/v1/rooms`).
- **Common Errors:** `ROOM_NOT_FOUND` (404), `ROOM_NOT_JOINABLE` (409), `ALREADY_MEMBER` (409), `ROOM_FULL` (409), `TEAM_NAME_TAKEN` (409), `RATE_LIMITED` (429).

### 6.3 List My Rooms
`GET /api/v1/rooms`

Lists all rooms the current user is a member of.

- **Response `200 OK`:**
```json
[
  {
    "id": 10,
    "tournamentId": 1,
    "tournamentName": "IPL 2026",
    "name": "Office League",
    "inviteCode": "AB12CD34",
    "status": "LOBBY",
    "maxMembers": 8,
    "wallet": 1000,
    "squadSize": 6,
    "memberCount": 3,
    "myTeamName": "Mumbai Strikers",
    "myBalance": 1000,
    "createdAt": "2026-12-27T12:00:00Z"
  }
]
```
  - `auctionEndedAt` is included once completed.

### 6.4 Get Room Details
`GET /api/v1/rooms/{id}`

Returns full room details and member list (members only).

- **Path Param:** `id` *(long)* — room ID
- **Response `200 OK`:** `RoomDetailResponse`.
- **Common Errors:** `ROOM_NOT_FOUND` (404), `NOT_ROOM_MEMBER` (403).

### 6.5 Archive Room
`POST /api/v1/rooms/{id}/archive`

Archives a room (creator only). Cannot archive a `LIVE` or `PAUSED` room.

- **Path Param:** `id` *(long)* — room ID
- **Response `200 OK`:** Updated `RoomDetailResponse` with `status: "ARCHIVED"`.
- **Common Errors:** `NOT_ROOM_CREATOR` (403), `ROOM_ACTIVE` (409).

### 6.6 Remove Member / Leave Lobby
`DELETE /api/v1/rooms/{id}/members/{memberId}`

In `LOBBY` status only: the creator can remove another member, or a non-creator member can remove themselves (leave). The creator cannot leave (delete the room instead).

- **Path Params:**
  - `id` *(long)* — room ID
  - `memberId` *(long)* — `room_members.id` (from `members[].id`, **not** `userId`)
- **Response `204 No Content`**
- **Common Errors:** `ROOM_NOT_IN_LOBBY` (409), `MEMBER_NOT_FOUND` (404), `NOT_ROOM_CREATOR` (403), `CREATOR_CANNOT_LEAVE` (400).

### 6.7 Delete Room
`DELETE /api/v1/rooms/{id}`

Deletes a room that is not `LIVE` or `PAUSED` (creator only).

- **Path Param:** `id` *(long)* — room ID
- **Response `204 No Content`**
- **Common Errors:** `NOT_ROOM_CREATOR` (403), `ROOM_ACTIVE` (409).

---

## 7. Results, Pool, Squads & Standings API (User App)

Base path: `/api/v1/rooms/{roomId}` — **Auth:** Bearer token required (room members only).

### 7.0 Get Current Pool
`GET /api/v1/rooms/{roomId}/pool`

Returns the currently running pool (all lots in the active lot's `round` and `categoryCode`) and every player in that pool with live status, bid/price, leader team, dynamic increment, and `photoUrl`. In `LOBBY` status (before auction starts), returns `players: []` and zero counts.

- **Path Param:** `roomId` *(long)*
- **Query Params *(optional)*:**
  - `round` *(int)* — inspect a specific round (e.g. `1` or `2`)
  - `categoryCode` *(string)* — inspect a specific pool/category (e.g. `S`, `A`, `B`, `C`)
- **Response `200 OK`:**
```json
{
  "roomId": 10,
  "roomStatus": "LIVE",
  "round": 1,
  "categoryCode": "S",
  "currentLotId": 3,
  "totalPlayers": 5,
  "soldCount": 2,
  "unsoldCount": 0,
  "remainingCount": 3,
  "players": [
    {
      "lotId": 1,
      "playerId": 11,
      "position": 1,
      "name": "Jasprit Bumrah",
      "realTeam": "Mumbai Indians",
      "role": "BOWL",
      "categoryCode": "S",
      "photoUrl": "https://cdn.example.com/players/bumrah.png",
      "basePrice": 20000000,
      "increment": 2500000,
      "status": "SOLD",
      "currentBid": 32500000,
      "price": 32500000,
      "leaderId": 100,
      "leaderTeamName": "Mumbai Strikers"
    },
    {
      "lotId": 3,
      "playerId": 14,
      "position": 3,
      "name": "Virat Kohli",
      "realTeam": "RCB",
      "role": "BAT",
      "categoryCode": "S",
      "basePrice": 20000000,
      "increment": 2500000,
      "status": "OPEN",
      "currentBid": 25000000,
      "leaderId": 101,
      "leaderTeamName": "Chennai Titans"
    }
  ]
}
```
- **Common Errors:** `ROOM_NOT_FOUND` (404), `NOT_ROOM_MEMBER` (403).

### 7.1 Get All Squads
`GET /api/v1/rooms/{roomId}/squads`

Returns every member's bought squad, remaining balance, and total spent.

- **Path Param:** `roomId` *(long)*
- **Response `200 OK`:**
```json
[
  {
    "memberId": 100,
    "userId": 1,
    "displayName": "Krishna",
    "teamName": "Mumbai Strikers",
    "balance": 760,
    "spent": 240,
    "squadCount": 2,
    "squadSize": 6,
    "players": [
      {
        "lotId": 5,
        "playerId": 3,
        "name": "Kabir Shah",
        "realTeam": "Bengaluru Royals",
        "role": "AR",
        "categoryCode": "S",
        "price": 140,
        "round": 1
      }
    ]
  }
]
```

### 7.2 Get Standings
`GET /api/v1/rooms/{roomId}/standings`

Returns ranked standings computed from published matches that started **after** `auctionEndedAt`, scored using the room's frozen `rules.scoring`. Tie-breakers: `total` desc → `highestPlayerTotal` desc → `balance` desc → `memberId` asc.

- **Path Param:** `roomId` *(long)*
- **Response `200 OK`:**
```json
[
  {
    "rank": 1,
    "memberId": 100,
    "userId": 1,
    "teamName": "Mumbai Strikers",
    "displayName": "Mumbai Strikers",
    "total": 182,
    "highestPlayerTotal": 94,
    "balance": 760
  }
]
```
  *(Note: currently `displayName` in `StandingView` returns `member.getTeamName()`.)*

### 7.3 Get Match Detail for Room
`GET /api/v1/rooms/{roomId}/matches/{matchId}`

Returns match details and per-player fantasy points computed under this room's frozen scoring rules. If the match is not `PUBLISHED` or started before `auctionEndedAt`, `counts` is `false` and all `points` are `0`.

- **Path Params:** `roomId` *(long)*, `matchId` *(long)*
- **Response `200 OK`:**
```json
{
  "match": {
    "id": 1,
    "tournamentId": 1,
    "homeTeam": "Mumbai Indians",
    "awayTeam": "Chennai Kings",
    "teams": ["Mumbai Indians", "Chennai Kings"],
    "startsAt": "2026-12-30T14:00:00Z",
    "status": "PUBLISHED",
    "publishedAt": "2026-12-30T18:30:00Z"
  },
  "counts": true,
  "auctionEndedAt": "2026-12-27T13:00:00Z",
  "stats": [
    {
      "playerId": 3,
      "playerName": "Kabir Shah",
      "categoryCode": "S",
      "points": 94,
      "stats": {
        "runs": 52,
        "fours": 4,
        "sixes": 2,
        "wickets": 1,
        "maidens": 0,
        "catches": 1,
        "stumpings": 0,
        "runOuts": 0
      }
    }
  ]
}
```
- **Common Errors:** `ROOM_NOT_FOUND` (404), `NOT_ROOM_MEMBER` (403), `MATCH_NOT_FOUND` (404).

---

## 8. Live Auction WebSocket API (User App)

**Endpoint:** `ws://<host>/ws/rooms/{roomId}` (or `wss://` in staging/prod)

All frames are JSON objects. The **first message sent after connecting must be `AUTH`**. No room state or events are sent until `AUTH` succeeds.

### 8.1 Client → Server Messages

| `type` | Who | Payload | Purpose |
|---|---|---|---|
| `AUTH` | Any room member | `{ "type": "AUTH", "token": "<accessToken>" }` | Authenticates socket & returns `SNAPSHOT`. Can be re-sent to re-auth/refresh snapshot. |
| `START` | Creator only | `{ "type": "START" }` | Starts auction from `LOBBY` (creates shuffled lots by category and opens lot #1). Requires ≥2 members, enough players (`members × squadSize`), and every wallet ≥ `squadSize × lowestBasePrice`. |
| `PAUSE` | Creator only | `{ "type": "PAUSE" }` | Pauses a `LIVE` auction. |
| `RESUME` | Creator only | `{ "type": "RESUME" }` | Resumes a `PAUSED` auction and restarts timer on open lot. |
| `BID` | Eligible member | `{ "type": "BID", "lotId": 1, "amount": 110, "requestId": "uuid-123" }` | Places a bid. `amount` must be a positive whole integer. `requestId` (max 80 chars) guarantees **idempotency** on retries. Rate-limited (`300`/min/user). |
| `SKIP` | Eligible member | `{ "type": "SKIP", "lotId": 1 }` | Skips current lot (idempotent). Current highest bidder cannot skip. If no other eligible bidder remains, lot closes immediately (`ALL_SKIPPED` or `UNSOLD`). |

### 8.2 Server → Client Envelope
Every outbound frame includes:
- `type` *(string)*
- `seq` *(long)* — monotonically increasing per-room sequence number
- `serverTime` *(string)* — ISO-8601 UTC timestamp
- Plus event-specific fields merged at the top level.

### 8.3 Server → Client Events

#### `SNAPSHOT` *(unicast, right after `AUTH`)*
```json
{
  "type": "SNAPSHOT",
  "seq": 1,
  "serverTime": "2026-12-27T12:10:00Z",
  "roomId": 10,
  "name": "Office League",
  "tournamentId": 1,
  "creatorId": 1,
  "status": "LIVE",
  "version": 1,
  "inviteCode": "AB12CD34",
  "wallet": 1000,
  "squadSize": 6,
  "maxMembers": 8,
  "rules": { "bidSeconds": 10, "lastRoundEnabled": true, "lowestBasePrice": 20, "scoring": { "...": "..." } },
  "myMemberId": 100,
  "userId": 1,
  "members": [
    { "memberId": 100, "userId": 1, "displayName": "Krishna", "teamName": "Mumbai Strikers", "balance": 1000, "squadCount": 0, "creator": true }
  ],
  "currentLot": {
    "lotId": 1,
    "playerId": 3,
    "round": 1,
    "position": 1,
    "status": "OPEN",
    "leaderId": null,
    "currentBid": null,
    "price": null,
    "endsAt": "2026-12-27T12:10:10Z",
    "nextMinimumBid": 100,
    "skippedMemberIds": [],
    "player": {
      "playerId": 3,
      "name": "Kabir Shah",
      "realTeam": "Bengaluru Royals",
      "role": "AR",
      "categoryCode": "S",
      "basePrice": 100,
      "increment": 10
    }
  },
  "serverNow": "2026-12-27T12:10:00Z"
}
```
*(In JSON output, null fields like `leaderId`, `currentBid`, `price`, `currentLot` may be omitted depending on serializer settings.)*

#### `MEMBER_JOINED` *(broadcast, when someone joins a `LOBBY` room)*
```json
{
  "type": "MEMBER_JOINED",
  "seq": 2,
  "serverTime": "...",
  "roomId": 10,
  "member": {
    "memberId": 101,
    "userId": 2,
    "displayName": "Player",
    "teamName": "Chennai Titans",
    "balance": 1000,
    "squadCount": 0,
    "creator": false
  },
  "members": [
    { "memberId": 100, "userId": 1, "displayName": "Krishna", "teamName": "Mumbai Strikers", "balance": 1000, "squadCount": 0, "creator": true },
    { "memberId": 101, "userId": 2, "displayName": "Player", "teamName": "Chennai Titans", "balance": 1000, "squadCount": 0, "creator": false }
  ],
  "memberCount": 2
}
```

#### `MEMBER_LEFT` *(broadcast, when a member leaves or is removed from a `LOBBY` room)*
```json
{
  "type": "MEMBER_LEFT",
  "seq": 3,
  "serverTime": "...",
  "roomId": 10,
  "memberId": 101,
  "userId": 2,
  "teamName": "Chennai Titans",
  "removedByCreator": false,
  "members": [
    { "memberId": 100, "userId": 1, "displayName": "Krishna", "teamName": "Mumbai Strikers", "balance": 1000, "squadCount": 0, "creator": true }
  ],
  "memberCount": 1
}
```

#### `LOT_OPENED` *(broadcast)*
```json
{ "type": "LOT_OPENED", "seq": 2, "serverTime": "...", "lotId": 1, "endsAt": "...", "lot": { "...lotView..." } }
```

#### `BID_ACCEPTED` *(broadcast, or unicast when `replayed: true`)*
```json
{
  "type": "BID_ACCEPTED",
  "seq": 3,
  "serverTime": "...",
  "lotId": 1,
  "amount": 110,
  "memberId": 100,
  "teamName": "Mumbai Strikers",
  "currentBid": 110,
  "leaderId": 100,
  "endsAt": "...",
  "increment": 10,
  "nextMinimumBid": 120,
  "requestId": "uuid-123",
  "replayed": true,
  "lot": { "...lotView..." }
}
```
*(Increment is dynamic based on `rules.incrementTiers`: the highest tier with `minAmount <= currentBid` wins. Always use `event.increment` / `event.nextMinimumBid` for the bid button instead of hardcoding values. If no tiers are configured on a room, it falls back to the category increment.)*
*(If no other member can beat this bid, `LOT_CLOSED` with `reason: "NO_COMPETITION"` follows immediately.)*

#### `BID_REJECTED` *(unicast)*
```json
{
  "type": "BID_REJECTED",
  "seq": 4,
  "serverTime": "...",
  "code": "BID_TOO_LOW",
  "message": "Bid must be at least 120",
  "minimumBid": 120,
  "lotId": 1,
  "requestId": "uuid-124"
}
```
Common codes: `INVALID_REQUEST`, `INVALID_BID`, `LOT_NOT_FOUND`, `ROOM_NOT_LIVE`, `LOT_NOT_OPEN`, `LOT_EXPIRED`, `NO_EMPTY_SLOT`, `MEMBER_SKIPPED`, `ALREADY_LEADING`, `BID_TOO_LOW` (adds `minimumBid`), `INSUFFICIENT_BALANCE` (adds `maxBid`), `RATE_LIMITED`.

#### `LOT_SKIPPED` *(broadcast, when a skip does not immediately close the lot)*
```json
{
  "type": "LOT_SKIPPED",
  "seq": 4,
  "serverTime": "...",
  "lotId": 1,
  "memberId": 101,
  "skippedMemberIds": [101]
}
```

#### `LOT_CLOSED` *(broadcast)*
When `SOLD`:
```json
{
  "type": "LOT_CLOSED",
  "seq": 5,
  "serverTime": "...",
  "lotId": 1,
  "status": "SOLD",
  "price": 110,
  "winnerMemberId": 100,
  "winnerTeamName": "Mumbai Strikers",
  "winnerBalance": 890,
  "winnerSquadCount": 1,
  "playerId": 3,
  "playerName": "Kabir Shah",
  "round": 1,
  "reason": "TIMER",
  "members": [
    { "memberId": 100, "userId": 1, "displayName": "Krishna", "teamName": "Mumbai Strikers", "balance": 890, "squadCount": 1, "creator": true }
  ]
}
```
`reason` values: `TIMER`, `ALL_SKIPPED`, `NO_COMPETITION`.
Use `members` (or `winnerBalance` / `winnerSquadCount`) to immediately update every player's wallet and squad count in the UI without refetching REST APIs.

When `UNSOLD`:
```json
{
  "type": "LOT_CLOSED",
  "seq": 6,
  "serverTime": "...",
  "lotId": 2,
  "status": "UNSOLD",
  "playerId": 5,
  "playerName": "Vikram Singh",
  "round": 1
}
```

#### `PAUSED` *(broadcast)*
```json
{ "type": "PAUSED", "seq": 7, "serverTime": "...", "roomId": 10, "lot": { "...lotView or null..." } }
```

#### `RESUMED` *(broadcast)*
```json
{ "type": "RESUMED", "seq": 8, "serverTime": "...", "roomId": 10, "lotId": 1, "endsAt": "...", "lot": { "...lotView or null..." } }
```

#### `COMPLETED` *(broadcast)*
```json
{
  "type": "COMPLETED",
  "seq": 9,
  "serverTime": "...",
  "roomId": 10,
  "auctionEndedAt": "2026-12-27T13:00:00Z",
  "fills": [
    { "memberId": 101, "lotId": 12, "playerId": 18, "price": 20, "round": 2 }
  ],
  "members": [
    { "memberId": 100, "userId": 1, "displayName": "Krishna", "teamName": "Mumbai Strikers", "balance": 890, "squadCount": 5, "creator": true }
  ]
}
```
*(Note: `fills` are unsold players auto-assigned at `lowestBasePrice` to complete any remaining empty squad slots. Standings are recalculated immediately.)*

#### `AUTH_FAILED` *(unicast, then socket closed with `1008 POLICY_VIOLATION`)*
```json
{ "type": "AUTH_FAILED", "seq": 1, "serverTime": "...", "code": "AUTH_FAILED", "message": "Invalid or expired access token" }
```

#### `ERROR` *(unicast)*
```json
{ "type": "ERROR", "seq": 10, "serverTime": "...", "code": "NOT_ROOM_CREATOR", "message": "Only the room creator can do this" }
```

> **Tip:** Compute countdown timers from `endsAt - serverTime` (using `serverNow`/`serverTime` offset) instead of trusting the device clock.

---

## 9. Admin API (Admin Panel Only)

All endpoints under `/api/v1/admin/**` require a valid Bearer token with **`role: "ADMIN"`** (otherwise `403 FORBIDDEN`). All mutations are recorded in `audit_log`.

### 9.1 Tournaments — `/api/v1/admin/tournaments`

| Method | Endpoint | Description | Request Body / Params | Response |
|---|---|---|---|---|
| `GET` | `/api/v1/admin/tournaments` | List all tournaments (including `ARCHIVED`) | — | `200` `TournamentResponse[]` |
| `POST` | `/api/v1/admin/tournaments` | Create tournament | `TournamentRequest` | `201` `TournamentResponse` |
| `GET` | `/api/v1/admin/tournaments/{id}` | Get one tournament | Path: `id` | `200` `TournamentResponse` |
| `PUT` | `/api/v1/admin/tournaments/{id}` | Replace tournament | Path: `id`, Body: `TournamentRequest` | `200` `TournamentResponse` |
| `PATCH` | `/api/v1/admin/tournaments/{id}` | Update tournament (same full validation as `PUT`) | Path: `id`, Body: `TournamentRequest` | `200` `TournamentResponse` |
| `DELETE` | `/api/v1/admin/tournaments/{id}` | Delete tournament (fails `409 CONFLICT` if rooms reference it) | Path: `id` | `204 No Content` |

**`TournamentRequest`:**
```json
{
  "name": "IPL 2026",
  "format": "IPL",
  "status": "ACTIVE"
}
```
- `name` *(string, required, max 120)*
- `format` *(string, required, max 40)*
- `status` *(string, optional)*: `"ACTIVE"` or `"ARCHIVED"` (defaults to `"ACTIVE"` on create)

---

### 9.2 Categories — `/api/v1/admin/categories`

| Method | Endpoint | Description | Request Body / Params | Response |
|---|---|---|---|---|
| `GET` | `/api/v1/admin/categories` | List categories | Query: `tournamentId` *(optional)* | `200` `CategoryResponse[]` |
| `POST` | `/api/v1/admin/categories` | Create category | `CategoryRequest` | `201` `CategoryResponse` |
| `GET` | `/api/v1/admin/categories/{id}` | Get one category | Path: `id` | `200` `CategoryResponse` |
| `PUT` | `/api/v1/admin/categories/{id}` | Replace category | Path: `id`, Body: `CategoryRequest` | `200` `CategoryResponse` |
| `PATCH` | `/api/v1/admin/categories/{id}` | Update category | Path: `id`, Body: `CategoryRequest` | `200` `CategoryResponse` |
| `DELETE` | `/api/v1/admin/categories/{id}` | Delete category (fails `409 CATEGORY_IN_USE` if players use it) | Path: `id` | `204 No Content` |

**`CategoryRequest`:**
```json
{
  "tournamentId": 1,
  "code": "S",
  "sortOrder": 0,
  "basePrice": 100,
  "increment": 10
}
```
- `tournamentId` *(long, required, immutable on update)*
- `code` *(string, required, max 8, alphanumeric `^[A-Za-z0-9]+$`, stored uppercase, unique per tournament)*
- `sortOrder` *(int, required, `>= 0`)* — determines auction order
- `basePrice` *(long, required, `> 0`)*
- `increment` *(long, required, `> 0`)*

**`CategoryResponse`:** `{ id, tournamentId, code, sortOrder, basePrice, increment }`

---

### 9.3 Players — `/api/v1/admin/players`

| Method | Endpoint | Description | Request Body / Params | Response |
|---|---|---|---|---|
| `GET` | `/api/v1/admin/players` | List/filter players | Query: `tournamentId` *(opt)*, `categoryId` *(opt)*, `q` *(opt, matches name/realTeam/role)* | `200` `PlayerResponse[]` |
| `POST` | `/api/v1/admin/players` | Create player | `PlayerRequest` | `201` `PlayerResponse` |
| `GET` | `/api/v1/admin/players/{id}` | Get one player | Path: `id` | `200` `PlayerResponse` |
| `PUT` | `/api/v1/admin/players/{id}` | Replace player | Path: `id`, Body: `PlayerRequest` | `200` `PlayerResponse` |
| `PATCH` | `/api/v1/admin/players/{id}` | Update player | Path: `id`, Body: `PlayerRequest` | `200` `PlayerResponse` |
| `DELETE` | `/api/v1/admin/players/{id}` | Delete player | Path: `id` | `204 No Content` |
| `POST` | `/api/v1/admin/players/import` | Bulk CSV import (all-or-nothing, max 2000 rows, max file 2MB) | Query: `tournamentId` *(required)*; `multipart/form-data` part `file` | `201` `PlayerImportResponse` |

**`PlayerRequest`:**
```json
{
  "tournamentId": 1,
  "categoryId": 1,
  "name": "Kabir Shah",
  "realTeam": "Bengaluru Royals",
  "role": "AR",
  "externalId": "ipl-003",
  "overseas": false,
  "tier": 1,
  "basePrice": 20000000,
  "photoUrl": "https://cdn.example.com/players/kabir-shah.png"
}
```
- `tournamentId` *(long, required, immutable on update)*
- `categoryId` *(long, required, must belong to `tournamentId`)*
- `name` *(string, required, max 120)*
- `realTeam` *(string, optional, max 120)*
- `role` *(string, optional)*: `"BAT"`, `"BOWL"`, `"AR"`, or `"WK"`
- `externalId` *(string, optional, max 80, unique per tournament)*
- `overseas` *(boolean, optional, defaults to `false`)*
- `tier` *(short, optional, `1..4`)*
- `basePrice` *(long, optional, positive integer; overrides category `basePrice` when starting an auction)*
- `photoUrl` *(string, optional, max 512)*

**`PlayerResponse`:**
```json
{
  "id": 3,
  "tournamentId": 1,
  "categoryId": 1,
  "categoryCode": "S",
  "name": "Kabir Shah",
  "realTeam": "Bengaluru Royals",
  "role": "AR",
  "externalId": "ipl-003",
  "overseas": false,
  "tier": 1,
  "basePrice": 20000000,
  "photoUrl": "https://cdn.example.com/players/kabir-shah.png"
}
```

**CSV Import (`POST /api/v1/admin/players/import?tournamentId=1`):**
- Accepted columns: `name` *(required)*, `category_code` *(required)*, `real_team`, `role`, `external_id`, `overseas` (`true`/`false`), `tier` (`1..4`), `base_price` (positive whole integer), `photo_url` (max 512 chars).
- All rows are validated before inserting; if any row fails, nothing is inserted and `422 IMPORT_VALIDATION_FAILED` is returned with `errors: [{ row, message }]`.
- **Response `201 Created`:**
```json
{
  "imported": 2,
  "players": [
    { "id": 36, "tournamentId": 1, "categoryId": 1, "categoryCode": "S", "name": "...", "overseas": false }
  ]
}
```

---

### 9.4 Matches & Scoring — `/api/v1/admin/matches`

Match status lifecycle: `SCHEDULED` → `READY` (after stats upload) → `PUBLISHED`.

| Method | Endpoint | Description | Request Body / Params | Response |
|---|---|---|---|---|
| `GET` | `/api/v1/admin/matches` | List matches sorted by `startsAt` | Query: `tournamentId` *(optional)* | `200` `MatchResponse[]` |
| `POST` | `/api/v1/admin/matches` | Create match (must start as `SCHEDULED`) | `MatchRequest` | `201` `MatchResponse` |
| `GET` | `/api/v1/admin/matches/{id}` | Get one match | Path: `id` | `200` `MatchResponse` |
| `PUT` | `/api/v1/admin/matches/{id}` | Replace match (`startsAt` locked once `PUBLISHED`) | Path: `id`, Body: `MatchRequest` | `200` `MatchResponse` |
| `PATCH` | `/api/v1/admin/matches/{id}` | Update match | Path: `id`, Body: `MatchRequest` | `200` `MatchResponse` |
| `DELETE` | `/api/v1/admin/matches/{id}` | Delete match (blocked with `409 MATCH_PUBLISHED` once published) | Path: `id` | `204 No Content` |
| `GET` | `/api/v1/admin/matches/{id}/stats` | Get match detail + stored stats (default scoring) | Path: `id` | `200` `MatchDetailResponse` |
| `PUT` | `/api/v1/admin/matches/{id}/stats` | Replace all player stats for the match. Sets status to `READY`, or immediately recalculates standings if already `PUBLISHED`. | Path: `id`, Body: `UpdateStatsRequest` | `200` `MatchDetailResponse` |
| `POST` | `/api/v1/admin/matches/{id}/publish` | Publish match & recalculate all affected rooms' standings (idempotent) | Path: `id`, Body: `PublishRequest` *(optional)* | `200` `PublishResponse` |

**`MatchRequest`:**
```json
{
  "tournamentId": 1,
  "homeTeam": "Mumbai Indians",
  "awayTeam": "Chennai Kings",
  "startsAt": "2026-12-30T14:00:00Z",
  "status": "SCHEDULED"
}
```
- `startsAt` *(ISO-8601 UTC timestamp, required)*
- `status` *(optional)*: only `"SCHEDULED"` is allowed when creating a match.

**`UpdateStatsRequest`:**
```json
{
  "stats": [
    {
      "playerId": 3,
      "runs": 52,
      "fours": 4,
      "sixes": 2,
      "wickets": 1,
      "maidens": 0,
      "catches": 1,
      "stumpings": 0,
      "runOuts": 0
    }
  ]
}
```
- `stats` *(array, required, max 500 rows; no duplicate `playerId`; all players must belong to the match's tournament; omitted counts default to `0`; all counts must be `>= 0`)*

**`PublishRequest` *(optional body)*:**
```json
{
  "reason": "Official scorecard verified"
}
```
- `reason` *(string, optional, max 500 chars)* — recorded in `audit_log`.

**`PublishResponse`:**
```json
{
  "matchId": 1,
  "status": "PUBLISHED",
  "affectedRooms": 3,
  "publishedAt": "2026-12-30T18:30:00Z"
}
```

---

## 10. Quick Error Code Reference

| Status | Codes |
|---|---|
| `400` | `VALIDATION_ERROR`, `INVALID_REQUEST`, `INVALID_BID`, `EMPTY_FILE`, `FILE_READ_FAILED`, `INVALID_PLAYER_ROLE`, `INVALID_ROOM_RULES`, `CREATOR_CANNOT_LEAVE`, `CATEGORY_TOURNAMENT_IMMUTABLE`, `CATEGORY_NOT_IN_TOURNAMENT`, `PLAYER_TOURNAMENT_IMMUTABLE`, `MATCH_TOURNAMENT_IMMUTABLE`, `INVALID_MATCH_STATUS`, `DUPLICATE_PLAYER`, `PLAYER_NOT_IN_TOURNAMENT` |
| `401` | `UNAUTHENTICATED`, `OTP_EXPIRED`, `OTP_INVALID`, `OTP_TOO_MANY_ATTEMPTS`, `REFRESH_TOKEN_INVALID` |
| `403` | `FORBIDDEN`, `PHONE_NOT_ALLOWED`, `NOT_ROOM_MEMBER`, `NOT_ROOM_CREATOR` |
| `404` | `NOT_FOUND`, `TOURNAMENT_NOT_FOUND`, `CATEGORY_NOT_FOUND`, `PLAYER_NOT_FOUND`, `MATCH_NOT_FOUND`, `ROOM_NOT_FOUND`, `MEMBER_NOT_FOUND`, `LOT_NOT_FOUND` |
| `405` | `METHOD_NOT_ALLOWED` |
| `409` | `CONFLICT`, `TOURNAMENT_NOT_ACTIVE`, `NO_CATEGORIES`, `CATEGORY_CODE_TAKEN`, `CATEGORY_IN_USE`, `EXTERNAL_ID_TAKEN`, `MATCH_PUBLISHED`, `ROOM_NOT_JOINABLE`, `ALREADY_MEMBER`, `ROOM_FULL`, `TEAM_NAME_TAKEN`, `ROOM_NOT_IN_LOBBY`, `ROOM_ACTIVE`, `START_RULE_FAILED`, `ROOM_NOT_LIVE`, `ROOM_NOT_PAUSED`, `LOT_NOT_OPEN`, `LOT_EXPIRED`, `NO_EMPTY_SLOT`, `MEMBER_SKIPPED`, `ALREADY_LEADING`, `LEADER_CANNOT_SKIP`, `BID_TOO_LOW`, `INSUFFICIENT_BALANCE` |
| `413` | `FILE_TOO_LARGE` (max 2MB) |
| `415` | `UNSUPPORTED_MEDIA_TYPE` |
| `422` | `IMPORT_VALIDATION_FAILED` |
| `429` | `RATE_LIMITED`, `OTP_RESEND_TOO_SOON`, `OTP_DAILY_LIMIT` |
| `500` | `INTERNAL_ERROR` |
| `503` | `OTP_SEND_FAILED`, `OTP_SERVICE_UNAVAILABLE` |