---
name: roblox-monetization-and-retention
description: Governs idempotent MarketplaceService.ProcessReceipt handling, server-cached Game Pass ownership, mid-fall Instant Save conversion UX, ethical retention systems, and Roblox AnalyticsService funnel tracking for TETHERED. Use when implementing or updating Dev Products, Game Passes, shops, daily streaks, timed chests, friend multipliers, or analytics events.
---

# Roblox Monetization & Retention — TETHERED

## 1. Idempotent `MarketplaceService.ProcessReceipt` Pattern

Never lose a player's Robux and never double-grant a product.

### Mandatory Execution Order
1. Verify `player` is still in-game (`Players:GetPlayerByUserId(receiptInfo.PlayerId)`). If not, return `Enum.ProductPurchaseDecision.NotProcessedYet`.
2. Verify the player's session-locked profile is loaded in `DataService`. If not loaded yet, return `Enum.ProductPurchaseDecision.NotProcessedYet`.
3. **Idempotency check:** Check if `receiptInfo.PurchaseId` already exists in `profile.ProcessedReceipts`. If yes, return `Enum.ProductPurchaseDecision.PurchaseGranted` immediately without re-granting.
4. **Apply product effect & record receipt atomically:**
   - Look up handler in `Products.DevProducts[receiptInfo.ProductId]`.
   - Execute the server-side effect (e.g., rewind to `LastSafeCFrame`, advance stage, trigger server-wide low gravity / 2x coins, or grant Starter Pack).
   - Append `receiptInfo.PurchaseId` to `profile.ProcessedReceipts` (trim oldest entries beyond 100 to keep a bounded FIFO ring buffer).
   - Persist/flush the profile via `DataService:SaveAsync(player)` BEFORE returning.
5. Only if the save succeeds, return `Enum.ProductPurchaseDecision.PurchaseGranted`. On any failure, return `Enum.ProductPurchaseDecision.NotProcessedYet` so Roblox retries safely.

### Developer Products Rules
- `INSTANT_SAVE` (`39 R$`): Teleports player (and tethered partner if both are falling) to server-recorded `LastSafeCFrame` with `1.5s` invulnerability & zero velocity.
- `SKIP_STAGE` (`49 R$`): Advances to `currentStage + 1`. **Hard-blocked on Stage 50** to protect Summit leaderboard integrity.
- `SERVER_LOW_GRAVITY` (`99 R$`): Sets workspace gravity low for `180s` (stacks/extends cleanly if already active), broadcasts global toast with buyer's `@Username`, triggers sky shimmer.
- `SERVER_DOUBLE_COINS` (`129 R$`): Activates `2x` server coin multiplier for `600s`, broadcasts buyer credit banner.
- `STARTER_PACK` (`79 R$`): One-time purchase (`profile.StarterPackPurchased == false`). Grants Jump Coil + 1 Free Instant Save token + Champagne Gold Trail.

---

## 2. Game Pass Ownership & Live Updates

- Cache Game Pass ownership server-side per player on `PlayerAdded` via `MarketplaceService:UserOwnsGamePassAsync` (wrapped in `pcall` with retry).
- Connect `MarketplaceService.PromptGamePassPurchaseFinished` to immediately update the server cache and grant perks mid-session without requiring a rejoin.
- Replicate owned pass flags to the client via player Attributes or `Net` for UI display ONLY — **never trust client attributes for gameplay perks**.
- **Game Passes:**
  - `GRAVITY_COIL` (`199 R$`): Toggleable mobility coil; auto-disabled if the player enables "Pure Skill" speedrun timer mode.
  - `CHECKPOINT_LOCK` (`249 R$`): Persists `HighestStage` across sessions with an optional "Restart from 0m" button for speedruns.
  - `VIP_CROWN` (`349 R$`): Gold chat tag, floating crown cosmetic, Amethyst-Gold Aura, and permanent `2x` Coin multiplier.

---

## 3. Emotional-Spike Conversion UX (Instant Save)

- **Trigger condition (server-verified):** Player drops `> 25 studs` vertically below their `LastSafeCFrame.Y` while airborne and not already dead/rewinding.
- **Free token check first:** If `profile.InstantSaveTokens > 0`, offer a 1-click **USE FREE SAVE TOKEN** button before prompting Robux.
- **4-second non-blocking overlay:** Compact, sharp champagne-gold prompt with radial countdown bar (`4.0s`). Auto-dismisses cleanly if ignored or if the player lands safely/gets caught by their tethered partner.
- **Cooldown:** Enforce a short cooldown (`15s`) after dismissal so players are never spammed on consecutive slips.

---

## 4. Ethical Retention & Social Multipliers

- **Friend Tether Multiplier:** Server verifies `player:IsFriendsWith(partner.UserId)` on tether link -> automatically grants `+25% Coins` + Duo Crown cosmetic while linked.
- **1-Click Invite Friends:** Use `SocialService:CanSendGameInviteAsync(player)` + `SocialService:PromptGameInvite(player)`.
- **Timed Playtime Chests:** Server tracks active session time (`5m`, `15m`, `30m`), validates eligibility server-side, awards Coins, and prevents duplicate claims.
- **Daily Login Streaks:** Keyed by UTC day (`math.floor(os.time() / 86400)`), escalating coin rewards on Days 1–7 with a Day 7 exclusive cosmetic/bonus.
- **Coin Stacking Formula:** `FinalCoins = math.floor(BaseCoins * (VipPass ? 2 : 1) * (ServerDouble ? 2 : 1) * (FriendTether ? 1.25 : 1))`.

---

## 5. Roblox `AnalyticsService` Funnel Tracking

Emit structured server-side `AnalyticsService` events to measure every drop-off and conversion point:
1. **Onboarding & Core Funnel (`LogOnboardingFunnelStepEvent` / `LogFunnelStepEvent`):**
   - Step 1: `Spawn`
   - Step 2: `Stage1Reached`
   - Step 3: `FirstTetherLinked`
   - Step 4: `Stage10Reached`
   - Step 5: `FirstFallDetected`
   - Step 6: `FirstSavePromptShown`
   - Step 7: `FirstPurchaseCompleted`
   - Step 8: `SummitReached`
2. **Economy Events (`LogEconomyEvent`):** Log every Coin sink (cosmetic purchase) and Coin source (checkpoint, chest, daily streak, summit) with transaction type and balance after.
3. Wrap all `AnalyticsService` calls in `pcall` so analytics never interrupt gameplay.
