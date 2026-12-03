---
name: roblox-luau-architecture
description: Enforces strict Luau (--!strict) engineering standards, modular Rojo folder architecture, server-authoritative state validation, session-locked DataStore persistence, and elastic-tether-aware anti-exploit guardrails for TETHERED. Use when creating or modifying any Luau script, Rojo project mapping, DataStore schema, RemoteEvent/RemoteFunction contract, or physics/anti-exploit module.
---

# Roblox Luau Architecture — TETHERED

## Core Engineering Rules

1. **Strict Luau Everywhere:** Every `.luau` file MUST begin with `--!strict`. Avoid `any`; define explicit `export type` records in shared modules.
2. **Modular Rojo Layout:** All game code lives in Git under `src/` and maps cleanly via `default.project.json`:
   ```text
   src/
     server/
       init.server.luau              # Bootstrapper: Init() -> Start() lifecycle
       Services/
         DataService.luau            # Session-locked player profile persistence
         TowerService.luau           # Data-driven stage builder + obstacle runtime
         TetherService.luau          # 2-player elastic RopeConstraint + ANCHOR physics
         MonetizationService.luau    # ProcessReceipt + GamePass cache + boosts
         AnalyticsService.luau       # Roblox AnalyticsService funnels & economy events
         AntiExploitService.luau     # Tether-aware movement & state validation
         LeaderboardService.luau     # OrderedDataStore Global Summit rankings
     client/
       init.client.luau              # Bootstrapper: Init() -> Start() lifecycle
       Controllers/
         HudController.luau          # Altitude rail, coins, stage banner, timers
         AltitudeLightingController.luau # Smooth Y-based Lighting/Atmosphere lerp
         TetherUiController.luau     # 1-click tether prompts, status, anchor cue
         SoundAndJuiceController.luau # Pitch-varied SFX, particles, camera shake
         ShopController.luau         # Coins shop (trails/ropes/auras) & passes UI
         MobileControlsController.luau # Safe-area touch buttons (ANCHOR, TETHER, etc.)
     shared/
       Config/
         GameConfig.luau             # Physics constants, zones, altitudes, rewards
         Products.luau               # Dev Product & Game Pass IDs + metadata
         Cosmetics.luau              # Trails, rope skins, auras, crowns catalog
       Stages/
         StageTypes.luau             # Strict Luau schema for declarative stages
         Zone1.luau                  # 0m-100m (Stages 01-10)
         Zone2.luau                  # 100m-200m (Stages 11-20)
         Zone3.luau                  # 200m-300m (Stages 21-30)
         Zone4.luau                  # 300m-400m (Stages 31-40)
         Zone5.luau                  # 400m-500m (Stages 41-50)
       Net.luau                      # Typed RemoteEvent / RemoteFunction registry
       Trove.luau                    # Lifecycle cleanup utility (connections/instances)
   ```
3. **Deterministic Lifecycle:** Services and Controllers export `Init()` (wire dependencies, build remotes/tables) and `Start()` (connect runtime loops/events). Never rely on script execution order.
4. **Zero Memory Leaks:** Attach all `RBXScriptConnection`s, temporary constraints, tweens, and character instances to a `Trove` scoped to the player, character, or tether session and call `trove:Clean()` on leave/respawn/untether.

---

## Server-Authoritative State Rules

- **Client requests; server decides.** Clients send intents (`RequestTether`, `SetAnchorState`, `RequestBuyCosmetic`, `ClaimChest`). The server validates every precondition before mutating state.
- **Typed Remote Boundary (`src/shared/Net.luau`):**
  - Validate every incoming client argument on the server with runtime type guards (`typeof(x) == "number"`, finite check `x == x`, range bounds) and per-player rate limits.
  - Never trust client-supplied CFrames, stage numbers, coin amounts, or purchase statuses.
- **Safe Ledge Tracking:** `TowerService` / `AntiExploitService` records a player's `LastSafeCFrame` server-side only when their `Humanoid.FloorMaterial ~= Enum.Material.Air` on a tagged static/valid checkpoint ledge and their velocity is settled. `Instant Save` always teleports to this server-recorded `CFrame`.

---

## Session-Locked DataStore Persistence (`DataService`)

- **Use session-locked `DataStoreService` persistence** (either vendored `ProfileStore` or a strict `UpdateAsync` session-lock wrapper with `SessionLock = game.JobId`, heartbeat timestamp, and exponential-backoff retries).
- **Mandatory Guarantees:**
  1. **No data overwrite across servers:** Refuse to grant rewards or process receipts until the player's profile is loaded and session-locked.
  2. **Clean release on leave:** Flush and release the session lock in `Players.PlayerRemoving`.
  3. **Safe shutdown (`game:BindToClose`):** Release and save all active profiles concurrently on shutdown (respecting the 30-second shutdown budget; shorter wait in Studio via `RunService:IsStudio()`).
  4. **Schema versioning & reconciliation:** Reconcile missing keys on load so weekly updates never break existing player profiles.
- **Profile Schema Essentials:**
  - `SchemaVersion: number`
  - `Coins: number`
  - `HighestStage: number` (used by `CHECKPOINT_LOCK` pass)
  - `Summits: number`, `BestSummitSeconds: number?`
  - `OwnedCosmetics: { [string]: boolean }`, `Equipped: { Trail: string?, RopeSkin: string?, Aura: string? }`
  - `ProcessedReceipts: { string }` (FIFO ring buffer, max 100 entries for idempotent Dev Products)
  - `StarterPackPurchased: boolean`
  - `InstantSaveTokens: number`
  - `DailyStreak: { Count: number, LastClaimUtcDay: number }`

---

## Tether-Aware Anti-Exploit Guardrails (`AntiExploitService`)

Elastic rope physics legitimately produces high swing speeds, pendulum arcs, and mid-air upward rebounds. Naive speed/fly checks will falsely punish real players.

### Calibration Rules
1. **Tether State Exemption Window:** Query `TetherService:GetPlayerTetherState(player)` before flagging:
   - While tethered, allow higher transient tangential/vertical velocities bounded by `MaxTetherImpulseSpeed` (e.g., `160 studs/s`) and grant a `2.0s` grace window after untethering, bounce pad launch, or `Instant Save` rewind.
   - Never kick on a single physics spike; rubber-band back to `LastSafeCFrame` after sustained violations.
2. **Teleport Detection:** Flag instantaneous horizontal/vertical displacement exceeding `MaxAllowedStepDistance` ONLY when:
   - Not inside a server-issued teleport (`Instant Save`, `Skip Stage`, checkpoint respawn, stage reset).
   - Not constrained by an active `RopeConstraint` snapping taut.
3. **Fly / Noclip Detection:**
   - Track continuous airborne time (`airTime`) only when `Humanoid.FloorMaterial == Enum.Material.Air` AND the player is NOT dangling on a taut tether (`distanceToPartner < ropeLength * 0.92`).
   - Flag sustained upward vertical velocity (`vy > 4 studs/s` for `> 1.8s`) with no active bounce pad, wind zone, low-gravity buff, or upward rope tension from a higher partner.
4. **Stage Sequence Integrity:** Stage checkpoints only advance sequentially (`targetStage <= currentStage + 1`) unless `Skip Stage` Dev Product or `CHECKPOINT_LOCK` resume is authorized server-side.
5. **Enforcement Ladder:** Log telemetry -> soft rubber-band to `LastSafeCFrame` -> escalate to kick only on repeated confirmed exploit strikes within a rolling window.

---

## Code Quality Checklist

- [ ] `--!strict` at line 1 of every `.luau` file.
- [ ] Formatted with `stylua` and passes `selene` with zero warnings.
- [ ] All remotes validate argument types and enforce rate limits.
- [ ] All player/character/tether resources cleaned via `Trove`.
- [ ] No hardcoded secrets, place IDs, or magic numbers outside `src/shared/Config/`.
