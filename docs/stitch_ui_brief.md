# Bid Bounty (Friends Auction Game) — Google Stitch UI Design Brief

> **How to use this doc in Google Stitch:** Attach or paste this document directly into Stitch as the product specification. Ask it to design a **mobile-first (iOS & Android, `390×844`) dark-mode** UI system for all **11 screens** below, keeping the visual system cohesive across every screen.

---

## 1. Product Overview

**Bid Bounty** is a real-time multiplayer fantasy cricket auction app where friends create private rooms, bid live against each other on cricket players using a shared virtual wallet, build their squads, and compete on a fantasy points leaderboard as real matches are published.

- **Target audience:** Friends & office fantasy cricket leagues (mobile-first, one-handed bidding speed matters).
- **Platform:** Flutter mobile app (iOS & Android).
- **Visual direction:**
  - **Dark-mode primary** (deep charcoal/slate canvas, elevated dark cards, subtle borders).
  - **High-energy sports/auction accent:** Electric blue/indigo or emerald green primary CTA, amber/gold for countdown urgency, leader highlights & Top 3 podium, crisp red for errors/sold-out/delete/final 3-second timer.
  - **Typography:** Bold, tabular numerals (`font-variant-numeric: tabular-nums`) for bid prices, wallets, timers, and rankings so numbers never jump during live updates.
  - **Clarity under pressure:** During the live auction, the **current player, countdown timer, current bid, and Bid button** must be readable in under 1 second.

---

## 2. Screen Map & User Flow

```
Splash / Boot
  ├─ (no session) ──► Phone OTP Login (Phone Step → OTP Step)
  │                      ├─ (new / no name) ──► Complete Profile ──► Home
  │                      └─ (existing user) ───────────────────────► Home
  └─ (valid session) ──────────────────────────────────────────────► Home

Home / My Rooms
  ├──► Create Room ───────────────────────► Room Lobby
  ├──► Join Room (Invite Code) ───────────► Room Lobby
  ├──► Room Card (tap based on status):
  │       • LOBBY ────────────────────────► Room Lobby
  │       • LIVE / PAUSED ────────────────► Live Auction Room
  │       • COMPLETED / ARCHIVED ─────────► Squads
  └──► Settings / Profile

Room Lobby ──(Creator starts auction)──► Live Auction Room
Live Auction Room ◄──► Squads  |  Leaderboard & Match Breakdown
Live Auction Room ──(Auction completes)──► Squads ──► Leaderboard
```

---

## 3. Screens to Design (11 Screens)

### Screen 1: Splash / Boot Screen
- **Purpose:** Shown briefly while checking stored session tokens.
- **Elements:** App logo mark (`Bid Bounty`), subtle dark gradient/glow background, clean tagline (*"Bid live. Build your XI. Beat your friends."*), minimal loading indicator.

---

### Screen 2: Phone OTP Login *(2 states)*
- **Route:** `/login`
- **State A — Enter Phone:**
  - App logo & headline (*"Sign in to play"*).
  - Phone input field (supports `9876543210` or `+919876543210`, numeric keyboard).
  - Primary CTA: **Send OTP**.
  - Inline error message area (e.g., invalid number, resend too soon, daily limit reached).
- **State B — Enter 6-Digit OTP:**
  - Subtext showing masked/entered phone number + **Change phone number** link.
  - 6-box segmented OTP input (bold digits, auto-focus styling).
  - Countdown label (*"Resend OTP in 0:59"* → clickable **Resend OTP** button at `0:00`).
  - Primary CTA: **Verify & Continue**.
  - Error states: invalid code, expired OTP, too many attempts.
- **Also include:** Loading spinner inside primary buttons.

---

### Screen 3: Complete Profile
- **Route:** `/profile`
- **Purpose:** Shown once after OTP verification if the user hasn't set a display name yet.
- **Elements:**
  - Friendly title (*"What should friends call you?"*).
  - Subtitle explaining this name appears in lobbies & squads.
  - Single **Display Name** text input (max 80 chars, character hint).
  - Optional avatar initials preview badge (auto-generated from typed name).
  - Primary CTA: **Save & Continue**.
  - Inline validation / API error state.

---

### Screen 4: Home / My Rooms
- **Route:** `/home`
- **Purpose:** Central hub after login.
- **Elements:**
  - Top bar: App title (`Bid Bounty`), user avatar/initials button → Settings (`/settings`).
  - Hero action row / cards:
    - Primary: **Create Room** (icon + short description).
    - Secondary: **Join Room** (invite code icon + short description).
  - **My Rooms** section (pull-to-refresh list):
    - Each **Room Card** displays:
      - Room name (e.g., *Office League*)
      - Tournament name (e.g., *IPL 2026*)
      - Status pill badge: `LOBBY` (blue), `LIVE` (pulsing green), `PAUSED` (amber), `COMPLETED` (purple/slate), `ARCHIVED` (muted gray)
      - Member count (`3/8 members`), invite code chip (`AB12CD34`)
      - User's team name & remaining wallet (`Mumbai Strikers • ₹760`)
  - **States:** Loading skeletons, Error retry card, **Empty state** illustration (*"No rooms yet — create a league or enter an invite code"*).

---

### Screen 5: Create Room
- **Route:** `/create-room`
- **Purpose:** Configure a new auction room with rules frozen at creation.
- **Fields:**
  - **Tournament** selector dropdown/sheet (shows active tournament name, format like `IPL`, and total player count e.g., `IPL 2026 • 35 players`).
  - Category preview chips (optional compact strip showing category codes & base prices, e.g., `S: 100`, `A: 60`, `B: 20`).
  - **Room Name** (max 100 chars, e.g., *Office League*).
  - **Your Team Name** (max 60 chars, e.g., *Mumbai Strikers*).
  - **Max Members** stepper or numeric field (`2–20`).
  - **Squad Size** stepper or numeric field (`1–30`).
  - **Wallet per Member** numeric field (with inline validation hint: *"Min required: `squadSize × lowestBasePrice`"*).
- **CTA:** Sticky bottom primary button **Create Room**.
- **States:** Loading tournaments, validation errors (`INVALID_ROOM_RULES`, `NO_CATEGORIES`), submitting spinner.

---

### Screen 6: Join Room
- **Route:** `/join-room`
- **Purpose:** Join an existing `LOBBY` room using a friend's invite code.
- **Elements:**
  - Back arrow + title (`Join Room`).
  - **Invite Code** input (large monospace uppercase styling, max 16 chars, e.g., `AB12CD34`).
  - **Unique Team Name** input (max 60 chars, e.g., *Chennai Titans*).
  - Helper text (*"Ask the room creator for the 8-character invite code."*).
  - Primary CTA: **Join Lobby**.
  - Inline error states for: `ROOM_NOT_FOUND`, `ROOM_FULL`, `TEAM_NAME_TAKEN`, `ROOM_NOT_JOINABLE`, `ALREADY_MEMBER`.

---

### Screen 7: Room Lobby
- **Route:** `/lobby`
- **Purpose:** Waiting room before the auction starts; updates live via WebSocket.
- **Elements:**
  - Top bar: Room name + Tournament name + **Leave Lobby** / **More menu** (for creator: Archive/Delete room).
  - **Invite Code Share Card:** Large bold code (`AB12CD34`) with **Copy** & **Share** buttons.
  - **Room Rules Summary strip:** Wallet (`1000`), Squad Size (`11`), Bid Timer (`10s`), Members (`3/8`).
  - **Joined Members List:**
    - Each row: avatar initials, **Team Name**, player display name, starting wallet balance, **Creator** crown/badge.
    - Creator view includes subtle **Remove** icon action on non-creator members.
  - **Sticky bottom action:**
    - *Creator view:* Primary **Start Auction** button (disabled with helper text if `< 2` members).
    - *Member view:* Subtle pulsing status card (*"Waiting for creator to start the auction..."*).
  - **States:** Connecting spinner, WebSocket error banner.

---

### Screen 8: Live Auction Room *(Hero Screen)*
- **Route:** `/auction`
- **Purpose:** Fast-paced, real-time bidding screen. **Most important screen to polish.**
- **Top Bar:**
  - Room name + live status indicator (`LIVE` green dot / `PAUSED` amber pill).
  - Quick icon buttons: **Squads**, **Leaderboard**, and **More** (creator only: `Pause` / `Resume`).
- **My Status Strip (compact horizontal bar):**
  - My Balance (`760`), My Squad Slots (`2/11`), Max Safe Bid indicator (optional visual bar).
- **Center Hero — Player Spotlight Card:**
  - Round & lot metadata pills: `Round 1` • `Cat S` • Role badge (`BAT` / `BOWL` / `AR` / `WK`).
  - Large player name (`Kabir Shah`) + real team (`Bengaluru Royals`).
  - Base price (`Base: 100`) & bid increment (`+10`).
  - **Countdown Timer:** Large bold seconds (`08s`) with animated circular ring or linear progress bar (transitions **green/blue → amber ≤ 5s → red ≤ 3s**).
- **Current Bid Banner:**
  - Either *"No bids yet — starting at 100"* or large **Current Bid (`140`)** + leading team name (`Mumbai Strikers`) + highlighted *"You are leading!"* state when `leaderId == myMemberId`.
- **Skipped/Status indicator:** Compact row of member pills/avatars showing who is leading or has skipped this lot.
- **Sticky Bottom Bidding Console:**
  - Primary oversized CTA: **`Bid 150`** (updates dynamically to `nextMinimumBid`, disabled when already leading / skipped / no empty slot / paused).
  - Secondary CTA: **`Skip`** (outlined button, disabled when leading).
  - *(Creator only, compact subtle bar)*: **`Pause`** / **`Resume`**.
- **Required Overlay / Banner States:**
  - **Lot Closed — SOLD:** Celebratory compact banner/modal (*"SOLD to Mumbai Strikers for 140"*).
  - **Lot Closed — UNSOLD:** Neutral banner (*"Unsold — moves to final round"*).
  - **Auction Paused:** Frosted overlay banner (*"Paused by creator"*).
  - **Bid Rejected Toast:** Non-blocking error snackbar (e.g., *"Bid must be at least 150"*, *"Insufficient balance"*).
  - **Waiting for Next Lot:** Clean transitional placeholder.
  - **Auction Completed:** Transitions cleanly to **Squads**.

---

### Screen 9: Squads Screen
- **Route:** `/squads`
- **Purpose:** View your bought players and inspect every friend's squad after or during an auction.
- **Elements:**
  - Top bar: `Squads` + shortcut button to **Leaderboard**.
  - **Tabs:** `My Squad` | `All Squads`.
  - **Team Summary Card:** Team name, owner display name, `squadCount / squadSize` progress bar, **Remaining Balance**, **Total Spent**.
  - **Player List Items:**
    - Player name, real team, role badge (`BAT` / `BOWL` / `AR` / `WK`), category chip (`S`), bought price (`140`), round badge (`R1` / `R2`).
  - *All Squads tab:* Expandable accordion cards per team (collapsed shows team summary, expanded shows full roster).
  - **States:** Loading skeletons, Empty squad (*"No players bought yet"*), Error retry.

---

### Screen 10: Leaderboard & Match Breakdown
- **Route:** `/leaderboard`
- **Purpose:** Ranked fantasy standings and match-by-match scoring details.
- **Elements:**
  - Top bar: `Standings`.
  - **Tabs:** `Leaderboard` | `Match Breakdown`.
  - **Leaderboard Tab:**
    - **Top 3 Podium Header** (Gold `#1`, Silver `#2`, Bronze `#3` compact cards with team name & total points).
    - **Ranked List** (`#1`–`#N`): rank badge, team name, total points (`182 pts` bold), tie-breaker metadata (*"Best player: 94 • Balance: 760"*), subtle highlight on the current user's row.
  - **Match Breakdown Tab:**
    - Match header card: Home vs Away (`Mumbai Indians vs Chennai Kings`), start date/time, status badge (`PUBLISHED` / *"Does not count — before auction ended"* when `counts: false`).
    - Per-player fantasy stat rows: player name, category chip, total points (`94 pts`), compact stat chips (`52R`, `4×4`, `2×6`, `1W`, `1C`, `0M`, `0St`, `0RO`).
  - **States:** Loading, Empty (*"No matches published yet after your auction ended"*), Error retry.

---

### Screen 11: Settings & Profile
- **Route:** `/settings`
- **Purpose:** Account management, preferences, and destructive actions.
- **Elements:**
  - Top bar: `Settings`.
  - **Profile Header Card:** Avatar initials, display name, phone number, **Edit Name** action (opens dialog/sheet or routes to Profile).
  - **Preferences section:** Push notifications toggle (for FCM device token registration).
  - **App Info section:** Environment badge (`LOCAL` / `DEV` / `PREPROD` / `PROD`, hidden or subtle in prod) + app version.
  - **Account Actions:**
    - **Log Out** row.
    - **Delete Account** row (red destructive styling, opens **confirmation dialog**: *"This will anonymize your account and sign you out. Past room histories will stay intact as 'Player'."*).

---

## 4. Reusable Components & Visual Tokens

Ask Google Stitch to define a consistent component sheet including:
- **Room Status Pills:** `LOBBY`, `LIVE`, `PAUSED`, `COMPLETED`, `ARCHIVED`
- **Player Role Badges:** `BAT` (blue), `BOWL` (purple/teal), `AR` (emerald/amber), `WK` (orange)
- **Category Badges:** `S` (gold), `A` (blue), `B` (teal), `C` (slate)
- **Primary / Secondary / Destructive Buttons** (default, pressed, disabled, loading)
- **Text Inputs & Segmented OTP Input** (default, focused, error, disabled)
- **Live Auction Timer** (normal, warning `≤ 5s`, urgent `≤ 3s`)
- **Empty State & Error Banner templates**
