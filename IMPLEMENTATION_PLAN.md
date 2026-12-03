# IMPLEMENTATION PLAN — TETHERED (Roblox Studio)

> **Studio:** Mercian Wealth  
> **Repository:** `roblox-tethered-climb` (Standalone — completely isolated from website repos)  
> **Status:** Phase 0 — Architecture, Governance & Toolchain Setup (Awaiting Approval before Phase 1 Code)

---

## 1. Executive Summary & Architectural Principles

**TETHERED** is a vertical 50-stage (`0m -> 500m`) sky-tower climb playable **Solo** or in **2-Player Elastic Tethered Co-Op**. Every system is engineered to modern studio standards:

- **Strict Luau (`--!strict`)** across all server, client, and shared modules.
- **Git + Rojo as Single Source of Truth** (`src/` synced live via `rojo serve`, built cleanly via `rojo build`).
- **Server-Authoritative State** for tether physics, anchor bracing, safe ledge tracking, stage progression, coins, monetization, and anti-exploit validation.
- **Data-Driven Stage Engine** (`TowerService` + declarative `Zone1..5.luau` stage configs) so future 10-stage Friday updates take ~20 minutes with zero manual part placement.
- **Dark-Luxury Architectural UI** (`#0A0812` Obsidian, `#150E26` Midnight Purple, `#B794F6` Soft Amethyst, `#D4AF37` Champagne Gold, `#F5F4F0` Crisp White) engineered for Desktop (`1440x900`), Tablet, and Mobile (`390x844`).

### Project Skills Authored (`.agents/skills/`)
1. [roblox-luau-architecture](.agents/skills/roblox-luau-architecture/SKILL.md) — Strict Luau, Rojo layout, session-locked DataStore, tether-aware anti-exploit.
2. [roblox-mcp-and-open-cloud](.agents/skills/roblox-mcp-and-open-cloud/SKILL.md) — Rojo + Official Roblox Studio MCP Server + Open Cloud Place Publishing API playbook.
3. [roblox-monetization-and-retention](.agents/skills/roblox-monetization-and-retention/SKILL.md) — Idempotent `ProcessReceipt`, Game Pass cache, mid-fall Instant Save UX, retention, `AnalyticsService`.
4. [roblox-game-feel-and-ui](.agents/skills/roblox-game-feel-and-ui/SKILL.md) — Dark-luxury color tokens, HUD architecture, game-feel juice, mobile thumb ergonomics.

---

## 2. Exact Rojo Folder Tree & Service Mapping

```text
roblox-tethered-climb/
├── .agents/
│   └── skills/
│       ├── roblox-luau-architecture/SKILL.md
│       ├── roblox-mcp-and-open-cloud/SKILL.md
│       ├── roblox-monetization-and-retention/SKILL.md
│       └── roblox-game-feel-and-ui/SKILL.md
├── .github/
│   └── workflows/
│       └── ci-and-publish.yml           # StyLua + Selene + Rojo build + Open Cloud publish (Phase 4)
├── build/                               # Gitignored .rbxl outputs
├── src/
│   ├── server/                          # -> ServerScriptService.Server
│   │   ├── init.server.luau             # Deterministic Service Init() -> Start() bootstrapper
│   │   └── Services/
│   │       ├── DataService.luau         # Session-locked DataStore (UpdateAsync + BindToClose)
│   │       ├── TowerService.luau        # Procedural/config-driven 50-stage tower + obstacle runtime
│   │       ├── TetherService.luau       # Elastic RopeConstraint, tension damping, ANCHOR catch
│   │       ├── MonetizationService.luau # Idempotent ProcessReceipt, GamePass cache, server boosts
│   │       ├── AnalyticsService.luau    # Roblox AnalyticsService onboarding/conversion/economy funnels
│   │       ├── AntiExploitService.luau  # Elastic-tether-aware movement & checkpoint validation
│   │       └── LeaderboardService.luau  # OrderedDataStore Global Summit (Fastest + Most Summits)
│   ├── client/                          # -> StarterPlayer.StarterPlayerScripts.Client
│   │   ├── init.client.luau             # Deterministic Controller Init() -> Start() bootstrapper
│   │   └── Controllers/
│   │       ├── HudController.luau             # Live vertical Altitude Rail, Coins, Stage, Server Toasts
│   │       ├── AltitudeLightingController.luau # Smooth Y-based Lighting/Atmosphere/ColorCorrection
│   │       ├── TetherUiController.luau        # 1-click Tether invite/accept, partner status, anchor cue
│   │       ├── SoundAndJuiceController.luau   # Pitch-varied SFX, rope tension creak, dust/shake VFX
│   │       ├── ShopController.luau            # Trails, Rope Skins, Auras, Game Passes, Timed Chests
│   │       └── MobileControlsController.luau  # Safe-area thumb buttons (ANCHOR, TETHER, SHOP, INVITE)
│   └── shared/                          # -> ReplicatedStorage.Shared
│       ├── Config/
│       │   ├── GameConfig.luau          # Altitude scale, rope constants, zone definitions, multipliers
│       │   ├── Products.luau            # Dev Products & Game Passes catalog (IDs + pricing metadata)
│       │   └── Cosmetics.luau           # Trails, Rope Skins, Auras, VIP/Duo Crowns
│       ├── Stages/
│       │   ├── StageTypes.luau          # Strict Luau types for stage & obstacle prefab definitions
│       │   ├── Zone1.luau               # 0m–100m   (Stages 01–10: Obsidian Foundry)
│       │   ├── Zone2.luau               # 100m–200m (Stages 11–20: Amethyst Spires)
│       │   ├── Zone3.luau               # 200m–300m (Stages 21–30: Midnight Windway)
│       │   ├── Zone4.luau               # 300m–400m (Stages 31–40: Violet Stratosphere)
│       │   └── Zone5.luau               # 400m–500m (Stages 41–50: Champagne Gold Summit)
│       ├── Net.luau                     # Typed RemoteEvent & RemoteFunction registry + validators
│       └── Trove.luau                   # Instance/connection lifecycle cleanup utility
├── default.project.json                 # Rojo project tree mapping
├── rokit.toml                           # Pinned versions: rojo, stylua, selene
├── stylua.toml                          # Formatter rules
├── selene.toml                          # Linter rules (roblox std)
├── .gitignore                           # Ignores .env*, build/*.rbxl*, OS/temp files
├── IMPLEMENTATION_PLAN.md
└── README.md
```

---

## 3. Core Systems Architecture

### 3.1 Elastic Tether & ANCHOR Physics (`TetherService`)
- **Link Flow:** 1-click invite from player click/proximity or UI -> server validates both players are untethered and within range -> creates server-owned `Attachment`s on both `HumanoidRootPart`s + `RopeConstraint` (`Length = 16–20 studs`, `Restitution = 0.25`, `Visible = true` styled by equipped Rope Skin `Beam` overlay).
- **Tension Damping:** Server `Heartbeat` monitors separation distance; when taut (`> 85%` length), applies subtle spring damping so swings feel elastic and dramatic rather than glitchy/flinging.
- **ANCHOR Mid-Air Catch:**
  - Holding `ANCHOR` (`Left Shift` PC / thumb button Mobile / `L2` Gamepad) while grounded increases the anchoring player's effective stability (temporary `LinearVelocity` / `AlignPosition` brace + grounded friction boost + gold foot-lock VFX) for up to `5.0s` (with brief recharge bar), allowing them to arrest a falling partner's momentum and let the partner climb/reel back up.
  - If the partner fails to anchor in time (or is airborne), momentum transfers through the `RopeConstraint` and yanks both players down together.
- **Friend Virality:** Server verifies `player:IsFriendsWith(partner.UserId)` -> activates `+25% Coins` multiplier + equips exclusive **Duo Crown**.

### 3.2 Data-Driven 50-Stage Tower (`TowerService`)
- **Altitude Scale:** `1 meter = 3.5 studs` (`500m = 1,750 studs` vertical climb, ~`35 studs` rise per stage across 50 stages) — tuned so falls look dizzying and dramatic while keeping Roblox physics precision crisp.
- **9 Modular Obstacle Prefabs:**
  1. `StaticLedge` — Architectural obsidian/amethyst slab with subtle gold trim.
  2. `MovingPlatform` — Deterministic server-synced oscillation (`TweenService` / CFrame stepper + player carry).
  3. `DisappearingTile` — Shatter/fade glass tile (`0.6s` warning shimmer -> `2.5s` vanish -> restore).
  4. `SpinningBeam` — Rotating sweeper hazard with angular knockback.
  5. `PendulumHazard` — Swinging architectural counterweight hazard.
  6. `BouncePad` — Tuned upward impulse pad with anti-exploit exemption hook.
  7. `WindZone` — Lateral gust volume with directional streak particles.
  8. `IceLedge` — Low-friction `PhysicalProperties` stratosphere slab.
  9. `DuoSwitchBridge` — Dual-pressure bridge for tethered pairs with an automatic **Solo Bypass Pad** so solo players are never soft-locked.
- **500m Summit Pedestal (Stage 50):** Crown pedestal, server-wide victory announcement, firework particle burst, speedrun timer recording to `LeaderboardService`, and Prestige/Rebirth reset flow.

### 3.3 Monetization, Economy & Retention (`MonetizationService` + `DataService`)
- **Session-Locked Profiles:** `UpdateAsync` with `SessionLock = game.JobId`, automatic retry backoff, `PlayerRemoving` flush, and `game:BindToClose` safe shutdown.
- **Idempotent `ProcessReceipt`:** Verifies loaded profile -> checks `ProcessedReceipts` ring buffer (100 IDs) -> applies effect -> saves profile -> returns `PurchaseGranted`.
- **Dev Products:** `INSTANT_SAVE` (`39 R$`), `DUO_RESCUE` (`59 R$` — rescues both falling tethered players + heroic server toast), `SKIP_STAGE` (`49 R$`, blocked on Stage 50), `SAVE_TOKEN_PACK_3` (`99 R$`), `SERVER_LOW_GRAVITY` (`99 R$`, 3m), `SERVER_DOUBLE_COINS` (`129 R$`, 10m), `STARTER_PACK` (`79 R$`, one-time offer at 4m active play), `MYTHIC_TETHER_BUNDLE` (`499 R$`), plus **Gift-to-Friend** flow for passes & token packs.
- **Game Passes:** `GRAVITY_COIL` (`199 R$`, disabled in Pure Skill timer mode), `CHECKPOINT_LOCK` (`249 R$`), `VIP_CROWN` (`349 R$`).
- **Free Retention & Virality:** Checkpoint Coins, Timed Playtime Chests (`5m / 15m / 30m`), Daily Login Streaks (Days 1–7), Trails/Ropes/Auras Cosmetic Shop with real-time 3D `ViewportFrame` previews, **Quick Pair** matchmaking at Obsidian Base, **Prestige / Rebirth** tiers (`+15%` permanent coin multiplier per Prestige), **Creator Codes**, **Clean Clip Mode (`H`)**, **Private Server Creator Host Controls**, and 1-click `SocialService` Friend Invite.
- **Commercial & Visual Deep Dive:** See [COMMERCIAL_AND_VISUAL_STRATEGY.md](COMMERCIAL_AND_VISUAL_STRATEGY.md) for the Three.js/WebGL split architecture, native Roblox PBR/Future-lighting visual parity plan, and £10,000/month DevEx financial model.

---

## 4. Phase 0 Setup Audit & Actionable Checklist

### Current Machine Audit Results
| Tool / Requirement | Status | Details |
| :--- | :--- | :--- |
| **Git Repository** | READY | `git 2.53.0`, standalone repo on `main` -> `echelonsystemsgd-deep/roblox-tethered-climb.git` |
| **Roblox Studio** | READY | Installed at `AppData\Local\Roblox\Versions\version-f7c5665ed70e4269` |
| **Node.js / winget** | READY | `node v24.14.0`, `winget` available |
| **Rokit (Toolchain Manager)** | MISSING | Needs installation to manage `rojo`, `stylua`, `selene` |
| **Rojo / StyLua / Selene** | MISSING | Will be installed automatically once Rokit + `rokit.toml` are set up |
| **Roblox Studio MCP Server** | NOT CONFIGURED | Needs enabling inside Roblox Studio + wiring into Antigravity `mcp_config.json` |
| **Open Cloud API Credentials** | NOT CONFIGURED | Needs Universe ID, Place ID, and scoped API key in `.env.local` (for Phase 4 publish) |

### Steps to Complete Before Phase 1
1. **Install Rokit (Windows PowerShell):**
   - Download/run the official Rokit installer (`irm https://raw.githubusercontent.com/rojo-rbx/rokit/main/scripts/install.ps1 | iex`) or install via `winget` / GitHub Releases, then restart terminal so `%USERPROFILE%\.rokit\bin` is on `PATH`.
   - Once approved, I will initialize `.gitignore`, `rokit.toml`, `default.project.json`, `stylua.toml`, and `selene.toml`, and run `rokit install` to pull `rojo`, `stylua`, and `selene`.
2. **Install the Rojo Plugin in Roblox Studio:**
   - Install the official **Rojo** plugin in Roblox Studio (or build it via `rojo plugin install`) so `rojo serve` syncs live.
3. **Create / Open the Experience in Roblox Studio & Enable Official Studio MCP:**
   - Open Roblox Studio, create and publish an empty Experience named **TETHERED** (to your personal or Mercian Wealth group).
   - Enable **Assistant -> `…` -> Settings -> MCP Servers -> Enable Studio as MCP server**.
   - Configure per-game **`open_cloud_invoke`** permissions in the same settings panel.
   - Connect the Roblox Studio MCP server in Antigravity's MCP settings so I can inspect the live DataModel and run Studio playtests.
4. **Prepare Roblox Open Cloud Credentials (Needed by Phase 4, optional during Phase 1):**
   - In **Creator Hub -> Open Cloud -> API Keys**, create a key scoped to the TETHERED Universe with **`universe-places:write`**.
   - Note your `ROBLOX_UNIVERSE_ID` and `ROBLOX_PLACE_ID` and place them in a gitignored `.env.local` (and GitHub Actions Secrets when ready for automated deploys).

---

## 5. Phased Execution Roadmap & Verification Gates

### Phase 1 — Playable Vertical Slice (`Stages 01–15`, Core Rope Feel)
- **Deliverables:**
  - Repo scaffolding (`default.project.json`, `rokit.toml`, `stylua.toml`, `selene.toml`, `.gitignore`).
  - `Net.luau`, `Trove.luau`, `GameConfig.luau`, `StageTypes.luau`, `Zone1.luau` + first 5 stages of `Zone2.luau`.
  - `TowerService` (core prefabs: `StaticLedge`, `MovingPlatform`, `BouncePad`, `SpinningBeam`), `TetherService` (elastic `RopeConstraint`, tension damping, `ANCHOR` catch, safe ledge tracking), `HudController` (live Altitude Rail + top telemetry), `TetherUiController`, `SoundAndJuiceController` (basic jump/land/anchor/rope SFX & dust VFX), `MobileControlsController` (`ANCHOR` + `TETHER` buttons).
- **Verification Gate 1:**
  - `stylua --check src/` and `selene src/` pass with zero errors.
  - Live Roblox Studio MCP 2-Player Local Server playtest proves elastic rope swinging, `ANCHOR` mid-air catch, shared falls, and Altitude Rail tracking feel responsive with zero Output console errors.

### Phase 2 — Full 50-Stage Tower, Persistence & Monetization
- **Deliverables:**
  - All 5 altitude zones (`Zone1..5.luau`, `0m -> 500m`) + remaining prefabs (`DisappearingTile`, `PendulumHazard`, `WindZone`, `IceLedge`, `DuoSwitchBridge` with Solo bypass).
  - `AltitudeLightingController` smooth `Y`-based atmosphere/lighting interpolation across all 5 zones.
  - `DataService` (session-locked `DataStoreService` + `BindToClose` safe flush).
  - `MonetizationService` (idempotent `ProcessReceipt`, all 5 Dev Products, 3 Game Passes, mid-fall 4-second `INSTANT_SAVE` overlay, Friend `+25%` multiplier).
  - `AnalyticsService` funnel & economy instrumentation.
- **Verification Gate 2:**
  - Studio playtest verifies smooth lighting transitions from `0m` to `500m`, Solo bypass on Duo switches, profile save/reload persistence, and simulated `ProcessReceipt` idempotency (duplicate `PurchaseId` ignored).

### Phase 3 — Retention, Global Leaderboards, Anti-Exploit & Cross-Device Polish
- **Deliverables:**
  - 500m Summit Crown Pedestal, server-wide victory announcement, firework VFX, Prestige/Rebirth loop.
  - `LeaderboardService` (`OrderedDataStore` for Fastest Summit + Most Summits, Pure Skill timer mode).
  - `ShopController` (Trails, Rope Skins, Auras shop), Daily Login Streaks, Timed Playtime Chests (`5m / 15m / 30m`), 1-click `SocialService` Invite Friends.
  - `AntiExploitService` calibrated with tether/bounce/wind/save grace windows.
  - Responsive layout audit across `1440x900` Desktop, Tablet, and `390x844` Mobile portrait/landscape + Gamepad bindings.
- **Verification Gate 3:**
  - Studio Device Emulator verification (Desktop + iPhone/Mobile portrait & landscape) confirms zero overlapping touch controls, zero false anti-exploit flags during aggressive rope swings, and full shop/chest/leaderboard persistence.

### Phase 4 — Launch QA, Open Cloud Publish & Distribution Assets
- **Deliverables:**
  - Full end-to-end QA pass in Roblox Studio (Solo + 2-Player Local Server + Mobile Emulator).
  - `rojo build -o build/tethered.rbxl` + automated Open Cloud publish to live Roblox Universe (`versionType=Published`) + optional GitHub Actions workflow.
  - 3 high-CTR Thumbnail/Icon creative briefs (for Roblox Thumbnail A/B testing).
  - 10 viral TikTok / YouTube Shorts / Reels Duo-fail clip concepts.
  - 1 founder build-log post for LinkedIn / Mercian Wealth.
- **Verification Gate 4:**
  - Live published place version confirmed (`HTTP 200`, incremented `versionNumber`) and verified playable on live Roblox client.

### Phase 5 — Optional Three.js / WebGL Companion Microsite & Growth Engine (Post-Launch)
- **Deliverables:**
  - Standalone dark-luxury **Three.js / WebGL 3D Launch Microsite** (`tethered.mercianwealth.com` in a separate web repo/folder) featuring an interactive orbitable 500m Obsidian-and-Gold tower, live Global Summit Leaderboard via Roblox Open Cloud DataStore API, 3D Rope Skin showcase, and 1-click `roblox://` deep link.
  - 3D thumbnail/icon rendering pipeline for rapid weekly Roblox CTR experiments.
  - Weekly Friday 10-stage drop cadence paired with Roblox Creator Hub Events ("Notify Me" push re-engagement).
