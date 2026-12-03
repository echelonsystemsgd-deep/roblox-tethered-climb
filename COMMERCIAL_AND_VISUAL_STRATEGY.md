# COMMERCIAL, VISUAL & £10,000/MONTH GROWTH STRATEGY — TETHERED

> **Purpose:** Deep-dive technical & commercial blueprint answering:
> 1. How **Three.js / WebGL** fits into the TETHERED ecosystem (what belongs on the web vs. inside Roblox's native 3D engine).
> 2. Exact **£10,000/month DevEx revenue math** and the CCU / ARPDAU targets required.
> 3. High-leverage product, monetization, retention, and virality upgrades to incorporate before Phase 1 coding begins.

---

## 1. Three.js & WebGL — Honest Technical Architecture

### Can Three.js / WebGL Run Inside Roblox?
**No.** Roblox experiences run exclusively on Roblox's proprietary C++ 3D rendering engine and Luau runtime. You cannot embed a browser canvas, WebGL context, or Three.js scene inside the Roblox client.

### Where Three.js / WebGL *IS* a Massive Competitive Advantage
Instead of trying to force WebGL inside Roblox, we split the visual stack into **two complementary layers**:

#### Layer A — Native Roblox "WebGL-Grade" Visuals (Inside the Game)
We achieve the same jaw-dropping, dark-luxury architectural look natively inside Roblox at **60 FPS on mobile**:
- **Lighting Pipeline:** `Lighting.Technology = Enum.Technology.Future` + calibrated `BloomEffect`, `ColorCorrectionEffect`, `SunRaysEffect`, and continuous altitude-driven `Atmosphere` interpolation (`0m -> 500m`).
- **PBR Materials (`SurfaceAppearance`):** Custom obsidian slate, brushed champagne gold, frosted amethyst glass, and emissive trim — never flat 2016 plastic parts.
- **3D Interactive Shop (`ViewportFrame`):** Real-time rotating 3D previews of Rope Skins, Trails, Crowns, and Auras right inside the dark-luxury shop UI.
- **Procedural Architectural Backdrop:** Slowly orbiting obsidian monoliths, vertical light shafts, rising wind ribbons, and a 500m Summit Aurora beam so the sky feels alive and cinematic from every angle.
- **High-Impact Rope VFX (`Beam` + `ParticleEmitter`):** Custom layered beams with animated texture scrolling (Lightning Arc, Molten Gold Chain, Void Amethyst Ribbon, Starlight Tether) that stretch and glow brighter as rope tension approaches 100%.

#### Layer B — Standalone Three.js / WebGL Companion Ecosystem (Outside the Game)
If we add a Three.js / WebGL web project (kept in a separate web repo or `/web` companion later in Phase 5), it serves **3 high-ROI revenue/growth functions**:
1. **Interactive 3D Launch Microsite (`tethered.mercianwealth.com`):**
   - Visitors from TikTok, YouTube Shorts, Instagram Reels, or LinkedIn land on a dark-luxury WebGL 3D tower they can orbit in the browser.
   - Displays **live Global Summit Leaderboard & active player stats** pulled via Roblox Open Cloud DataStore API.
   - Features a 1-click **"PLAY ON ROBLOX"** deep link (`roblox://experiences/start?placeId=...`) and a **"GIFT / CREATOR CODE"** showcase.
2. **High-CTR 3D Thumbnail & Marketing Asset Renderer:**
   - Use Three.js / Blender to render razor-sharp, dark-luxury 16:9 thumbnails and 1:1 game icons for Roblox's built-in **Thumbnail A/B Testing** (CTR is the #1 multiplier of free Roblox Home traffic).
3. **Internal 3D Stage & Zone Previewer (Optional):**
   - Visualizes our declarative `Zone1..5` stage layouts in a browser so Friday 10-stage updates can be inspected and balanced rapidly.

> **Recommendation:** Ship **Phases 1–4 in Roblox first** so the game starts generating real player data, retention metrics, and Robux ASAP. Build the **Three.js / WebGL Companion Microsite as Phase 5** once core gameplay is live and validated.

---

## 2. Reverse-Engineering £10,000/Month (Real Roblox DevEx Math)

Let's ground the £10,000/month goal in exact Roblox economics so every design decision serves the numbers:

- **Target Payout:** `£10,000 GBP / month` ≈ **`$12,700–$13,000 USD / month`**
- **Roblox DevEx Rate:** `$0.0035 USD` per earned Robux (`1,000,000 R$ = $3,500 USD`)
- **Required Net Earned Robux (post-30% Marketplace fee):**
  - `$13,000 / $0.0035` ≈ **`3,715,000 R$ / month`** (**~124,000 R$ / day** net)
- **Required Gross Player Spend (pre-30% fee):**
  - `3,715,000 / 0.70` ≈ **`5,310,000 R$ / month`** (**~177,000 R$ / day** gross)

### Traffic & ARPDAU Scenarios to Hit £10,000/Month

| Scenario | Gross ARPDAU | Net ARPDAU | Required DAU | Approx. Average CCU (18m avg session) |
| :--- | :---: | :---: | :---: | :---: |
| **Conservative** | `8 R$` | `5.6 R$` | `22,100 DAU` | `~750–900 CCU` |
| **Target (Optimized Co-Op Tower)** | `12 R$` | `8.4 R$` | `14,750 DAU` | `~500–650 CCU` |
| **High-Performing (Strong Impulse + Gifting)** | `18 R$` | `12.6 R$` | `9,850 DAU` | `~350–450 CCU` |

**Key Insight:** You do **not** need a 50,000 CCU mega-hit to make £10,000/month on Roblox. A tightly engineered, high-retention 2-player co-op tower holding **450–700 average CCU** with strong mid-fall conversion and social gifting reliably clears £10,000/month.

---

## 3. Seven High-Leverage Upgrades to Reach £10,000/Month

These upgrades directly lift the 4 metrics Roblox's Home algorithm and DevEx payout depend on: **CTR, Session Length, D1/D7 Retention, and ARPDAU**.

### 1. "DUO RESCUE — SAVE BOTH" (`59 R$`) Impulse Product
- When *both* tethered players fall >25 studs, both see a 4-second champagne-gold prompt: **SAVE SELF (`39 R$`)** or **RESCUE BOTH (`59 R$`)**.
- Whoever buys **RESCUE BOTH** teleports both players back to the last safe ledge and triggers a heroic server toast: `"@Alex RESCUED @Sam at 360m!"`
- **Why it prints:** Social heroism converts dramatically higher than solo saves, and two players see the prompt at the same emotional peak.

### 2. Gift-a-Friend Monetization (`Gift Any Pass` & `Gift Save Pack`)
- In a 2-player game, older/wealthier friends constantly buy perks for their partner so they can beat the tower together.
- Adding a clean **"Gift to Partner / Friend"** button on `GRAVITY_COIL`, `CHECKPOINT_LOCK`, `VIP_CROWN`, and a `3× Instant Save Token Pack (99 R$)` typically lifts total revenue by **+15% to +25%**.

### 3. Prestige / Rebirth System (Infinite Replay Loop)
- Reaching the `500m` Summit shouldn't be the end of a player's journey.
- At the Summit Pedestal, players can **Ascend (Prestige 1 -> 10+)** to earn:
  - Permanent `+15%` Coin multiplier per Prestige level.
  - Exclusive Prestige Crown badges & Rope Skins (Obsidian Sovereign, Celestial Gold, Void Monarch).
  - Resets climb to `0m` cleanly while keeping cosmetics, passes, and `Most Summits` leaderboard rank.

### 4. Built-In Creator & TikTok Virality Features (Zero-CAC Acquisition)
- **Clean Clip Mode (`H` key / mobile toggle):** Hides non-essential HUD while keeping the sleek Altitude readout so TikTok/Shorts clips look like AAA trailers.
- **Creator Codes System:** Redeemable codes (`MERCIAN`, creator partner codes) granting `250 Coins` + 10-minute trial of an exclusive Rope Skin — makes sponsoring/partnering with 10k–100k Roblox TikTokers effortless and trackable.
- **Private Server Creator Controls (`100 R$/mo`):** Private server owners get a clean **Host Panel** (Toggle Low Gravity, Double Wind Chaos, Hardcore No-Anchor Mode, Instant Reset Both) — turning private servers into a content-creation machine for YouTubers and friend groups.

### 5. Instant Partner Matchmaking ("Quick Pair" Button)
- Solo players shouldn't have to awkwardly chase strangers to try the signature mechanic.
- Add a 1-click **"FIND PARTNER"** button at the Obsidian Base that automatically pairs waiting players who want a tethered run, instantly triggering the core viral mechanic within 10 seconds of spawning.

### 6. Roblox Home Algorithm Optimization
- **Thumbnail A/B Testing:** Launch with 3 distinct dark-luxury thumbnails (1. Mid-air dangle catch at 400m with glowing gold rope, 2. Split-screen Chaos Fail vs. Heroic Anchor Save, 3. 500m Champagne Gold Summit Crown glow) and let Roblox's built-in CTR test pick the winner.
- **Creator Hub Events (Friday Drops):** Schedule every weekly 10-stage update as an official **Roblox Event** so players click "Notify Me" and receive free Roblox push notifications every Friday.
- **First 30 Seconds Tuning:** Zero dialogue boxes, zero loading walls — immediate sightline of the 500m tower, glowing Stage 1 jump pad 15 studs ahead, and real players dangling overhead.

### 7. Payer Depth & Ethical Value Bundles
- Add a **Mythic Tether Bundle (`499 R$`)** (exclusive Lightning + Molten Gold Rope Skins + Void Aura + 5 Instant Save Tokens) for high-affinity players who already own VIP/Passes and want to flex at the Summit.

---

## 4. Recommended KPI Dashboard (Tracked via `AnalyticsService`)

| Metric | Launch Target | Scale Target (£10k/mo) | Primary Lever |
| :--- | :---: | :---: | :--- |
| **Home Thumbnail CTR** | `>= 2.0%` | `>= 3.5%` | 3D Thumbnail A/B testing |
| **Qualified Play Through Rate (QPTR)** | `>= 60%` | `>= 75%` | 5-second hook, instant spawn-to-jump |
| **Average Session Length** | `>= 12 min` | `>= 20 min` | Quick Pair, Friend +25%, Timed Chests |
| **Day 1 Retention (D1)** | `>= 12%` | `>= 18%+` | Daily Streaks, Checkpoint Lock, Prestige |
| **Day 7 Retention (D7)** | `>= 4%` | `>= 7%+` | Friday 10-Stage Events + Leaderboards |
| **Gross ARPDAU** | `>= 8 R$` | `>= 14 R$` | Instant Save, Duo Rescue, Gifting, Passes |
