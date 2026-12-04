# REVAMPED MASTER IMPLEMENTATION PLAN (V2) — TETHERED

> **Studio:** Mercian Wealth (UK)  
> **Target Standard:** Front-Page AAA Roblox Co-Op Difficulty Chart Climb (`£10,000+/month` DevEx Commercial Architecture)  
> **Engineering Stack:** 100% Free (`£0`) — Strict Luau (`--!strict`), Rojo, StyLua, Selene, Roblox Studio Official MCP, Roblox Open Cloud API  
> **Current Status:** V1 Foundation Complete (Phases 1–5 live in repo); **V2 AAA Overhaul Planned Below — Awaiting Approval Before Coding V2 Upgrades**

---

## 1. Vision: What Makes TETHERED the #1 Climb Game on Roblox

Most Roblox obbies are flat plastic blocks with zero soul. **TETHERED V2** fuses the **addictive skill progression of a true Difficulty Chart Obby (DCO)** with the **viral 2-player elastic physics comedy of Chained Together**, wrapped in **dark-luxury architectural art direction, fluid non-blocky character animations, spatial Voice Chat chaos, Clans, and Live Competitions**.

### The 6 Pillars of a Front-Page Hit
1. **True Difficulty Chart Progression (`0m → 500m`):** Escalates cleanly from `Effortless` (Stages 1–5) all the way to `Remorseless / Sovereign` (Stages 45–50) with clear, fair, readable mechanics — **plus interactive in-world micro-tutorials** so new players learn every technique naturally without a wall of text.
2. **Fluid, Non-Blocky Characters & Custom Animations:** Transition from blocky primitive NPCs/rigs to **full R15 stylized characters** with custom animations (**Anchor Brace Crouch**, **Mid-Air Dangle Flail**, **Rope Reel Pull**, **Ledge Vault**, **Duo High-Five**, **Summit Crown Salute**) and **fully dressed, animated Humanoid NPCs** (The Warden, Shopkeeper, Tournament Master) using `HumanoidDescription` + `Animator`.
3. **Living, Breathing Architectural World (Native Roblox "WebGL-Grade" Fidelity):** Monumental orbiting obsidian monoliths, rotating zone sky-gate rings, PBR `SurfaceAppearance` materials, `Future` lighting, animated skybox/aurora beams, rising atmospheric embers, and 5 distinct altitude lighting biomes.
4. **Adaptive Audio & Game Feel:** 5-stem dynamic soundtrack that crossfades smoothly with altitude `Y`, material-accurate footsteps (obsidian slate, glass, ice), dynamic rope tension creak/hum scaled by stretch ratio, and spatial Voice Chat (hear your partner's voice literally fade as they plummet 300m below you!).
5. **Social Ecosystem (Friends, Spatial Voice, Clans & Live Competitions):** 1-click Add Friend, Roblox Spatial Voice Chat, persistent **Climbing Clans** (4-letter tags, emblems, weekly Clan Leaderboard), **1v1 / 2v2 Live Summit Races**, and **Server-Wide Tournaments**.
6. **Deep, High-Utility Economy & Monetization:** Coins unlock real progression beyond trails (functional non-speedrun climber gear, emotes, rope skins, auras, titles, clan upgrades), while Robux monetization maximizes utility ethically across **Impulse Saves, Social Boosts, Clans, Competitions, and Permanent Passes**.

---

## 2. True Difficulty Chart Obby (DCO) Architecture + Built-In Tutorials

Instead of repetitive jumps, all **50 stages** follow an authentic **9-Tier Difficulty Chart** with color-coded architectural signage and **clear, fair, readable obstacle grammar**:

| Zone & Altitude | Stages | DCO Difficulty Tiers | Core Mechanics Introduced | In-World Micro-Tutorial ("How-To") |
| :--- | :---: | :--- | :--- | :--- |
| **Zone 1 · Obsidian Foundry** (`0m–100m`) | `01–10` | **Effortless → Easy** | Precision steps, moving platforms, bounce pads, basic spinning lasers | Holographic animated **Ghost Climber** demonstrating first jump, Shift Lock, and first Bounce Pad |
| **Zone 2 · Amethyst Spires** (`100m–200m`) | `11–20` | **Medium → Hard** | Disappearing glass chains, **1-stud Wraparounds**, timed laser cycles, truss climbs | Floating holographic sign + floor chevron markers showing Wraparound camera angle (`Shift Lock`) |
| **Zone 3 · Midnight Windway** (`200m–300m`) | `21–30` | **Hard → Difficult** | Swinging pendulums, directional **Wind Zones**, **Headhitters**, momentum jumps | Animated wind-arrow ribbons + `"BRACE [E] IN GUSTS"` cue when tethered |
| **Zone 4 · Violet Stratosphere** (`300m–400m`) | `31–40` | **Challenging → Intense** | Low-friction **Ice Slabs**, narrow **1.5-stud Balance Beams**, **Duo Switch Bridges** (with Solo bypass), **2-stud Wraparounds** | Clear ice-grip warning shimmer + Duo/Solo pad icon indicators |
| **Zone 5 · Champagne Gold Summit** (`400m–500m`) | `41–50` | **Remorseless → Sovereign** | Combined Wind + Ice + Pendulum precision gauntlets, narrow laser weaves, **500m Sovereign Crown Pedestal** | Stage split timer + altitude tension heartbeat SFX |

### Per-Stage & Per-Zone Skill Challenges (Replayability Engine)
Every zone features optional **Mastery Challenges** tracked server-side that award bonus Coins, exclusive Titles, and Badges:
- **Unbroken:** Clear an entire 10-stage Zone without falling once (`+250 Coins`).
- **Speed Demon:** Beat the par time for a Zone split (`+200 Coins` + Speedrun Medal).
- **Guardian Angel:** Successfully catch a dangling partner mid-air using `ANCHOR` above `200m` (`+150 Coins` + `[ANCHOR GOD]` Title).
- **Pure Skill Ascent:** Reach `500m` with Gravity Coil & Gear disabled (`+1,000 Coins` + Exclusive **Obsidian Sovereign** Aura).

---

## 3. Non-Blocky Characters, Rigging & Full Animation Suite

### Why Characters Felt Blocky in V1 — And How V2 Fixes It Completely
1. **Player Avatar Rig (Upgrade to Stylized R15 + Custom Animation Pack):**
   - Switch from blocky R6 to **R15** (or offer a classic R6 toggle in Private Servers) with **consistent, fair platforming physics** (tuned invisible collision & crisp `WalkSpeed = 15.5`, `JumpPower = 56`, Shift Lock enabled).
   - **Custom Procedural + Keyframed Animation States (`CharacterAnimationController`):**
     - **Idle & Breathing:** Subtle athletic stance, gentle weight shift.
     - **Dynamic Run & Jump Lean:** Character torso subtly leans into turns and momentum.
     - **Anchor Brace Pose (`[E]`):** Knees bent, boots planted wide, arms gripping the glowing tether tightly with sparks flying from their heels!
     - **Mid-Air Dangle Pose:** When hanging on a taut rope over the abyss, character arms reach up gripping the tether while legs kick/swing with pendulum inertia — pure TikTok gold!
     - **Rope Reel / Pull-Up:** Smooth hand-over-hand climbing motion when reeling back up to an anchored partner.
     - **Victory & Social Emotes:** Unlockable **Crown Salute**, **Duo High-Five** (synced 2-player emote!), **Mic Drop**, and **Sovereign Bow**.
2. **Real, Dressed, Animated World NPCs (Zero Primitive Boxes!):**
   - Replace the boxy Warden geometry with **full R15 `Humanoid` NPC models** loaded via `Players:CreateHumanoidModelFromDescription` / styled `HumanoidDescription` (dark-luxury obsidian trenchcoat/armor, glowing amethyst visor, gilded crown, cape, and smooth `Animator` idle/wave/beckon animations):
     - **The Warden (Spawn Courtyard):** Interactive 3-chapter Story, Controls Tutorial, and Daily Quest giver.
     - **The Artificer (Cosmetic & Gear Forge):** Stands beside a rotating 3D showcase pedestal of the Mythic Rope Skins & Climber Gear.
     - **The Herald (Competition & Clan Arena):** Stands between the Global Summit & Clan Leaderboards to launch 1v1/2v2 Duels and Clan creation.

---

## 4. Audio, UI/UX & Cinematic Polish Standards

### Adaptive Audio System (`AudioController`)
- **5-Stem Dynamic Altitude Soundtrack:** Seamless volume crossfade as you climb:
  - `0m–100m`: Deep moody obsidian synth pulse.
  - `100m–200m`: Rhythmic amethyst arpeggios.
  - `200m–300m`: Sweeping windway pads + subtle whistling wind layer.
  - `300m–400m`: High-altitude crystalline tension chords.
  - `400m–500m`: Majestic orchestral-electronic summit crescendo.
- **Full Tactile SFX Suite:** Material-aware footsteps (slate clack, ice scrape, glass chime), dynamic rope stretch creak/hum scaled by `distance / ropeLength`, metallic Anchor lock, dramatic falling wind rush, checkpoint chord progression (pitch rises with each stage!), firework bursts, and clean UI hover/click micro-sounds.

### Front-Page UI/UX & Popup Architecture
- **3D `ViewportFrame` Previews:** Every Cosmetic, Rope Skin, Crown, and Gear item renders live in a rotating 3D viewport inside the Bento Storefront.
- **Zero-Clutter HUD (`>= 85%` open viewport):**
  - Top Telemetry Pill (Altitude, Stage, Coins, Live Multiplier, Speedrun Split Timer).
  - Right-Edge Altitude Rail (`0m → 500m`) with live moving gold altitude pill, rising progress bar, and friend/rival avatar pins.
  - Clean Clip Mode (`H` key / mobile toggle) for TikTok & YouTube creators.
  - Responsive `UIScale` verified across `1920×1080`, `1440×900`, Tablet `1024×768`, and Mobile `390×844` (portrait & landscape).
- **Rich, Non-Intrusive Popups:**
  - **Cinematic Join Reveal** (`3.2s` non-blocking), **Zone Arrival Lore Banners**, **Stage Clear + Coin Burst Popups**, **Challenge Completed Ribbons**, **Live Race Split Indicators** (`+1.8s AHEAD`), and **4-Second Emotional-Peak Instant Save / Duo Rescue Overlay**.

---

## 5. Social Ecosystem: Friends, Spatial Voice, Clans & Competitions

### A. Friends & Spatial Voice Chat
- **Roblox Spatial Voice Chat (`VoiceChatService`):** Enabled natively in Creator Hub (`Communication -> Enable Microphone`). Because Roblox automatically attenuates 3D voice by distance, when a partner falls 200m below you, their voice naturally fades down into the void — creating effortless viral comedy!
- **In-Game 1-Click Social Actions:**
  - Click any player → sleek radial/action menu: **Tether Link**, **Add Friend** (`PromptSendFriendRequest`), **Challenge to Duel**, **Invite to Clan**, or **Gift Item**.
  - **1-Click Invite Friends** (`SocialService:PromptGameInvite`) + automatic **`+25% Coins` & Duo Crown** when tethered to a friend.

### B. Climbing Clans / Crews (`ClanService` + `DataStoreService`)
- **Create a Clan:** Costs **`149 R$`** (instant) or **`5,000 Coins`** (grindable for F2P players!).
- **Clan Identity:** Custom 4-letter Tag (`[APEX]`, `[MRCN]`), Clan Name, Primary/Accent Emblem colors, up to 12 members (expandable to 30 via `CLAN_SLOT_EXPANSION` `79 R$`).
- **Clan Progression & Leaderboard:** Every Summit clear & Challenge by any Clan member adds **Clan Prestige Points** to the **Global Weekly Clan Leaderboard** monolith at Obsidian Base. Top Clans earn an exclusive rotating **Sovereign Clan Halo** & `+10%` shared Coin aura!

### C. Friend Competitions, Duels & Server Tournaments (`CompetitionService`)
1. **1v1 & 2v2 Live Races / Duels:**
   - Challenge any solo player or tethered duo to a **10-Stage Sprint** or **Full 500m Summit Race** (optional friendly Coin pot wager, e.g., `100 / 250 / 500 Coins`, strictly non-Robux/free currency so it is 100% compliant with Roblox TOS!).
   - Live top-screen **Race Split Bar** showing distance ahead/behind and live countdown (`3... 2... 1... CLIMB!`).
2. **Automatic 15-Minute "SOVEREIGN RUSH" Server Tournaments:**
   - Every 15 minutes, a 5-minute server-wide competition triggers: whoever climbs the highest altitude (or clears the most stages) wins a **Coin Jackpot + Temporary Server Champion Crown + Global Announcement**.
3. **Host Custom Tournament (`HOST_TOURNAMENT` `99 R$`):**
   - Any player can launch an instant **2× Jackpot Server Tournament** with custom modifier voting (Low Gravity, Double Wind, Speedrun Rush) and their `@Username` featured on the event banner.

---

## 6. Deep Coin Economy & Full Monetization Matrix (Maximizing Ethical Utility)

### Expanded Coin Utility (6 Meaningful Sinks for Non-Payers & Grinders)
1. **Functional Climber Gear (Balanced, Auto-Disabled in Pure Skill Speedrun Mode):**
   - **Chalk Grip Gloves (Tier 1–3, `300 / 750 / 1,500 Coins`):** Better traction on Zone 4 Ice Ledges.
   - **Anchor Capacitor (Tier 1–3, `400 / 900 / 1,800 Coins`):** Extends max `ANCHOR` brace stamina (`5.0s → 6.5s`).
   - **Kinetic Reel (Tier 1–3, `500 / 1,100 / 2,200 Coins`):** Faster upward swing recovery when caught by a partner.
2. **Custom Elastic Rope Skins** (`250 → 2,500 Coins`).
3. **Trails & Footstep VFX** (`150 → 1,500 Coins`).
4. **Auras, Crowns & Chat Titles** (`300 → 3,000 Coins`).
5. **Social & Victory Emotes** (`200 → 1,200 Coins`, including Duo High-Five).
6. **Clan Creation (`5,000 Coins`) & Clan Level Contributions** (unlocks Clan Banners & shared `+10%` Coin buff).

### Complete Robux Monetization Ladder (Idempotent `ProcessReceipt` + Game Passes)

| Category | Key | Display Name | Price | Utility & Revenue Role |
| :--- | :--- | :--- | :---: | :--- |
| **Impulse Save** | `INSTANT_SAVE` | Instant Save / Rewind | `39 R$` | #1 ARPDAU driver — mid-fall emotional peak |
| **Social Impulse** | `DUO_RESCUE` | Duo Rescue — Save Both | `59 R$` | Saves both falling partners + heroic server toast |
| **Progression** | `SKIP_STAGE` | Skip Stage | `49 R$` | Instant relief on tough DCO stages (blocked on Stage 50) |
| **Starter Hook** | `STARTER_PACK` | Starter Climb Pack | `79 R$` | One-time 4m offer: Jump boost + 1 Save Token + Gold Trail |
| **Token Pack** | `SAVE_TOKEN_PACK_3` | 3× Instant Save Pack | `99 R$` | Value bundle shown when out of free tokens |
| **Server Event** | `SERVER_LOW_GRAVITY` | Server Low Gravity (3m) | `99 R$` | Social flex + server-wide fun |
| **Competition** | `HOST_TOURNAMENT` | Host 2× Jackpot Tournament | `99 R$` | Launches instant server competition with host spotlight |
| **Server Event** | `SERVER_DOUBLE_COINS` | Server 2× Coins (10m) | `129 R$` | High-value group booster |
| **Social / Clan** | `CREATE_CLAN` | Instant Clan Charter | `149 R$` | Skip the 5,000 Coin grind & launch a Clan immediately |
| **Social / Clan** | `CLAN_SLOT_EXPANSION` | Clan Capacity +10 Slots | `79 R$` | Recurring utility for growing friend groups |
| **Whale Bundle** | `MYTHIC_TETHER_BUNDLE` | Mythic Tether Bundle | `499 R$` | Exclusive Lightning + Molten Ropes + Void Aura + 5 Saves |
| **Game Pass** | `GRAVITY_COIL` | Gravity & Speed Coil | `199 R$` | Toggleable mobility coil (auto-off in Pure Skill) |
| **Game Pass** | `CHECKPOINT_LOCK` | Persistent Checkpoint Lock | `249 R$` | Cross-session highest stage save |
| **Game Pass** | `VIP_CROWN` | VIP Crown & 2× Coins | `349 R$` | Floating Crown, Gold Chat Tag, Aura, permanent `2×` Coins |
| **Gift-a-Friend** | `GIFT_*` | Gift Any Pass / Pack | Same | 1-click gifting to your climbing partner (+15–25% revenue lift) |
| **Private Server** | Private Server | Creator Competition Server | `100 R$/mo` | Host Panel (Hardcore No-Anchor, Wind Chaos, Custom Races) |

---

## 7. Revamped V2 Execution Roadmap (Zero Errors, Studio-Verified at Every Gate)

| Phase | Scope | Verification Gate |
| :--- | :--- | :--- |
| **V2-A · Character Rigging, Animations & Dressed NPCs** | Upgrade to stylized R15 + custom Animation Controller (Anchor Brace, Mid-Air Dangle, Rope Reel, Emotes); replace boxy Warden with dressed, animated R15 Humanoid NPCs (Warden, Artificer, Herald) + 3D `ViewportFrame` shop previews. | Live Studio MCP screenshot + zero animation/rig errors across R15 & Mobile. |
| **V2-B · True DCO 50-Stage Overhaul + Tutorials & Challenges** | Upgrade Zones 1–5 with true DCO mechanics (Wraparounds, Headhitters, Truss Climbs, Timed Laser Weaves), holographic Ghost Climber / How-To guides, and Per-Zone Mastery Challenges + Medals. | Full reachability math check + Studio playtest across all 9 obstacle types. |
| **V2-C · Expanded Coin Economy, Gear & Adaptive Audio** | Add Climber Gear upgrades (Chalk Gloves, Anchor Capacitor, Kinetic Reel), Emotes, Titles, 5-stem adaptive altitude soundtrack, material footsteps, and rope stretch tension audio. | `stylua` + `selene` 0 errors, audio/gear persistence verified in DataService. |
| **V2-D · Social Ecosystem: Clans, Friend Actions, Voice & Competitions** | Implement `ClanService` (creation, tags, Weekly Clan Leaderboard monolith), `CompetitionService` (1v1/2v2 Duels, 15m Sovereign Rush, `HOST_TOURNAMENT`), 1-click Add Friend, Gift-a-Friend, and Spatial Voice setup. | 2-Player Local Server QA verifying live Duel splits, Clan tags, Gifting, and Tether catch. |
| **V2-E · Launch Hardening, Open Cloud Publish & Growth Execution** | Creator Hub Product/Pass IDs wired into `Products.luau`, Studio API Services enabled, Open Cloud `Published` deploy, 3-variant Thumbnail A/B Test live, and weekly Friday 10-Stage Event cadence. | Live Roblox client verification on Desktop + Mobile + Voice Chat enabled. |

---

## 8. Engineering Standards (Non-Negotiable Across All V2 Code)
- **Strict Luau (`--!strict`)** with zero `any`, formatted by `stylua`, zero warnings in `selene`.
- **Client Network-Ownership Discipline:** All character impulses (BouncePads, WindZones, Rewind velocity zeroing, Gear traction) executed client-side after server validation; constraints (`RopeConstraint`, `SpringConstraint`, `AlignPosition`) server-owned.
- **Zero Data Loss:** Session-locked `DataStoreService` with read-only outage protection + bounded 100-receipt idempotency ring buffer + `BindToClose` flush.
- **Tether-Aware Anti-Exploit:** Excludes downward freefall, rope swings, bounce pads, low gravity, and server teleports so zero real players are ever falsely flagged.
- **100% Free (£0) Toolchain & Hosting:** Zero paid plugins, zero external server bills; Roblox hosts all multiplayer, voice, DataStores, analytics, and Open Cloud publishing for free.
