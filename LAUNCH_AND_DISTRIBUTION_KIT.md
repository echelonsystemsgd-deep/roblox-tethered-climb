# LAUNCH & DISTRIBUTION KIT — TETHERED (Mercian Wealth)

> **Universe ID:** `10781032078`  
> **Start Place ID:** `107209950637895`  
> **Target:** £0 upfront stack -> High-CTR Roblox Home Discovery + Short-Form Viral Acquisition -> £10,000/month DevEx scale.

---

## 1. Creator Hub Go-Live Checklist (15 Minutes Total)

### A. Roblox Studio Experience Settings
1. **Avatar Rig:** `File -> Avatar Settings -> Avatar Type -> R6 -> Save`.
2. **DataStore & Leaderboard API:** `File -> Experience Settings -> Security -> Allow Studio Access to API Services -> ON`.
3. **2-Player QA Test:** `Test tab -> Local Server (2 Players) -> Start` -> click `FIND PARTNER`, verify elastic rope swing, hold **`E`** to catch a falling partner, and verify **DUO RESCUE** prompt triggers when both fall.
4. **Private Servers:** In Creator Hub -> **TETHERED -> Audience -> Access Settings**, enable **Private Servers** at **`100 R$/mo`** (built for YouTubers & friend groups).

### B. Create Monetization Items in Creator Hub & Paste IDs into `src/shared/Config/Products.luau`

**Developer Products (`Creator Hub -> Monetization -> Developer Products`):**
| Product Key in `Products.luau` | Display Name | Price |
| :--- | :--- | :---: |
| `INSTANT_SAVE` | Instant Save / Rewind | `39 R$` |
| `DUO_RESCUE` | Duo Rescue — Save Both | `59 R$` |
| `SKIP_STAGE` | Skip Stage | `49 R$` |
| `STARTER_PACK` | Starter Climb Pack | `79 R$` |
| `SAVE_TOKEN_PACK_3` | 3x Instant Save Pack | `99 R$` |
| `SERVER_LOW_GRAVITY` | Server Low Gravity (3m) | `99 R$` |
| `SERVER_DOUBLE_COINS` | Server 2x Coins (10m) | `129 R$` |
| `MYTHIC_TETHER_BUNDLE` | Mythic Tether Bundle | `499 R$` |

**Game Passes (`Creator Hub -> Monetization -> Passes`):**
| Pass Key in `Products.luau` | Display Name | Price |
| :--- | :--- | :---: |
| `GRAVITY_COIL` | Gravity & Speed Coil | `199 R$` |
| `CHECKPOINT_LOCK` | Persistent Checkpoint Lock | `249 R$` |
| `VIP_CROWN` | VIP Crown & 2x Coins | `349 R$` |

### C. Open Cloud Automated Publishing Setup
1. Go to **Creator Hub -> Open Cloud -> API Keys -> Create API Key**.
2. Add system **Place Publishing** (`universe-places:write`) scoped strictly to Universe `10781032078`.
3. Copy `.env.example` to `.env.local` (gitignored) and paste your API key.
4. Run `.\scripts\publish-open-cloud.ps1 -VersionType Published` to lint, build, and publish live in one command (or add the 3 secrets to **GitHub -> Settings -> Secrets -> Actions** to publish directly from GitHub Actions).

---

## 2. Three High-CTR Thumbnail & Icon Creative Briefs (For Roblox Thumbnail A/B Testing)

Run all 3 variants in Roblox Creator Hub's built-in **Thumbnail Personalization / A/B Test** — keep the highest-CTR winner (`>= 3.0%` target):

### Variant A — "The 480m Cliffhanger" (Emotional Tension — Predicted Highest CTR)
- **Composition (16:9):** Dramatic high-angle vertigo shot looking straight down a towering Obsidian-and-Gold spiral spire into glowing amethyst mist 480m below.
- **Focal Action:** On a narrow gilded ledge in the foreground, Player A (R6, glowing gold anchor ring locked under their boots) strains backward holding a taut, sparking **Champagne Gold + Amethyst energy rope**. Dangling helplessly over the abyss below is Player B, flailing mid-air with wide eyes.
- **Typography:** Minimal or zero text (or clean bold `480m` height callout in top-right). Let the visual story communicate the game mechanic in **0.5 seconds**.

### Variant B — "Hold On or Fall Together" (Comedy / Social Chaos)
- **Composition (16:9):** Split-contrast diagonal framing. Upper half: luminous Champagne Gold 500m Summit Crown pedestal gleaming just 2 jumps away. Lower half: two tethered R6 friends plummeting past red spinning lasers with a glowing neon tether stretched between them and a bold **`INSTANT SAVE?`** visual cue.
- **Color Palette:** Deep Obsidian (`#0A0812`), electric Soft Amethyst (`#B794F6`), radiant Champagne Gold (`#D4AF37`).

### Variant C — "500m Summit Sovereign" (Status & Aspiration — Best for 1:1 Game Icon)
- **Composition (1:1 Square Icon):** Clean, unmistakable silhouette at small mobile sizes. Two R6 avatars connected by a bright diagonal **Gold-Amethyst glowing rope** climbing a sharp obsidian monolith toward a radiant floating **Champagne Gold Crown**.
- **Rule:** Maximum contrast, zero tiny text, instantly readable at `150×150px` on a phone screen.

---

## 3. Ten Viral TikTok / YouTube Shorts / Reels Duo-Fail Clip Concepts

Use **Clean Clip Mode (`H`)** in-game so every clip looks cinematic and uncluttered. Target **8–14 seconds**, fast hook in the first 1.5 seconds, and end on a comment-bait question (*"Tag the friend who would drop you here"*):

1. **"One Mistake at 490m..."** — Both friends are 2 jumps from the 500m Summit Crown. Friend A forgets to hold `E` (Anchor), Friend B slips on an ice ledge, and the rope yanks BOTH 490 meters straight back to `0m`.
2. **"The 0.1-Second Anchor Clutch"** — Friend B gets clipped toward the edge at 340m; Friend A slams `E` at the exact millisecond the rope snaps taut, catching them mid-air over the void (`AnchorCatch` gold spark + camera shake).
3. **"Trust Test: Who Buys Duo Rescue?"** — Both fall at 380m. The 4-second `DUO RESCUE (59 R$)` bar counts down while both scream "YOU BUY IT! NO YOU BUY IT!" — cuts right as they hit `0m`.
4. **"Spinning Laser Betrayal"** — Friend A cleanly jumps over the red Zone 2 laser, runs forward, and the tether drags Friend B straight into the laser beam.
5. **"The 100 R$ Low Gravity Chaos Server"** — Buying `SERVER LOW GRAVITY` while a full server is climbing, sending 15 tethered duos floating across the sky in slow motion.
6. **"Ice Ledge + Wind Gust = Disaster"** — Zone 4 Stratosphere ice ledge + lateral wind gust sliding an anchored friend right off the edge like a curling stone.
7. **"Pairing With a Random Stranger at 0m -> Summit"** — Wholesome 12-second speed-edit: clicking `FIND PARTNER` with a total stranger, surviving 3 close saves, and winning the 500m Crown together.
8. **"What 500m Looks Like Looking Straight Down"** — Pure vertigo hook starting from the 500m Champagne Gold Pedestal, stepping off with a friend tethered behind you, watching the Altitude Rail pins plummet from `500m` to `0m`.
9. **"No-Anchor Hardcore Challenge"** — Private Server challenge: "Can we reach 200m without pressing `E` once?" Instant chaotic fails.
10. **"Gold Rope Flex vs. Default Rope"** — Quick transition edit equipping `Molten Sovereign` Rope Skin + `Summit Gold Aura` at the 500m pedestal.

---

## 4. Founder Build-Log Post (LinkedIn / Mercian Wealth)

> **We engineered a standalone multiplayer Roblox physics game from scratch — strict typed Luau, Rojo CI/CD, and zero 2016 "vibecoded" shortcuts.**
>
> Most people still think of Roblox as hobbyist scripts dragged around inside a GUI editor. At **Mercian Wealth**, we treated our new title — **TETHERED** — like production software engineering:
>
> - **Architecture:** 100% `--!strict` Luau synced via **Rojo**, formatted with **StyLua**, statically linted with **Selene**, and published automatically through the **Roblox Open Cloud API** + GitHub Actions.
> - **Core Mechanic:** A 50-stage (`0m → 500m`) sky-tower climb playable solo or in 2-player elastic tethered co-op. One player slips at 380m, the other has a split second to brace (`ANCHOR`) and catch them mid-air — or momentum yanks both back to the bottom.
> - **Data-Driven Content Engine:** All 50 stages across 5 atmospheric altitude zones are declaratively defined in config modules (`Zone1..5.luau`), turning weekly 10-stage content drops into a 20-minute workflow.
> - **Server-Authoritative Reliability:** Session-locked `DataStoreService` persistence, idempotent `ProcessReceipt` monetization, tether-aware anti-exploit guardrails, and `AnalyticsService` conversion funnels from day one.
>
> Distribution on Roblox is one of the most overlooked software opportunities in 2026: built-in global multiplayer infrastructure, zero server hosting bills, and instant organic discovery when retention and co-play metrics hit.
>
> Next step: live 2-player testing, thumbnail CTR experiments, and shipping our first weekly Friday tower expansion.
>
> #SoftwareEngineering #RobloxDev #GameDev #MercianWealth #StartupEngineering #Luau
