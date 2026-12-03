---
name: roblox-game-feel-and-ui
description: Defines the dark-luxury architectural visual identity, color tokens, procedural game-feel juice (particles, audio, camera feedback), and cross-device safe-area UI ergonomics for TETHERED. Use when designing or implementing HUD components, shop menus, tether prompts, altitude lighting, audio/VFX, or mobile touch controls.
---

# Roblox Game Feel & UI Standards — TETHERED

## 1. Visual Identity & Color System

Architectural dark-luxury aesthetic: sharp geometry, crisp typography, high-contrast legibility, zero cluttered 2016 rainbow buttons.

| Token | Hex | `Color3.fromRGB` | Usage |
| :--- | :--- | :--- | :--- |
| `Obsidian` | `#0A0812` | `(10, 8, 18)` | Primary HUD panels, modal backdrops, Zone 1 rock/slate |
| `MidnightPurple` | `#150E26` | `(21, 14, 38)` | Secondary cards, elevated surfaces, Zone 2–3 atmosphere |
| `SoftAmethyst` | `#B794F6` | `(183, 148, 246)` | Active accents, tether glow, friend badges, progress fills |
| `ChampagneGold` | `#D4AF37` | `(212, 175, 55)` | Summit accents, VIP/Crown highlights, primary CTAs, Coins |
| `CrispWhite` | `#F5F4F0` | `(245, 244, 240)` | Primary text, altitude numerals, clean icon strokes |

### Styling Rules
- **Corner Radius:** Sharp architectural framing (`UICorner` `4px–8px` max; never bubbly `24px` pills except circular avatar pins).
- **Borders:** Subtle `1px` `UIStroke` using `SoftAmethyst` or `ChampagneGold` at `0.35–0.65` transparency.
- **Typography:** `Enum.Font.GothamBold` / `Enum.Font.BuilderSansBold` for headers & altitude readouts; `Enum.Font.BuilderSansMedium` for body/labels. Always enable `TextScaled` with `UITextSizeConstraint` bounds.
- **Zero Tutorial Wall:** HUD must leave `>= 80%` of the central viewport unobstructed at all times.

---

## 2. Core HUD Components (`HudController` & `TetherUiController`)

1. **Live Vertical Altitude Rail (Right Edge):**
   - Slim translucent Obsidian track (`0m` bottom -> `500m` Summit Crown top) with subtle 100m zone ticks.
   - Real-time player avatar thumbnail pins smoothly lerped (`RunService.RenderStepped`) to each player's altitude `Y`.
   - Local player pin highlighted with a `ChampagneGold` ring; tethered partner pin linked by a thin `SoftAmethyst` vertical line.
2. **Top-Center Compact Telemetry:** Current altitude (`142m`), Stage (`15 / 50`), and live Coin balance.
3. **1-Click Tether Prompt & Status:** Clicking any player (or hovering/tapping nearby prompt) sends a non-intrusive toast invite (`Accept` / `Decline`). When linked, show partner name, `+25% Friend Bonus` pill if friends, and `Untether` action.
4. **Global Server Event Banner:** Slim top toast for Server Low Gravity / Server 2x Coins / Summit Victory with buyer/winner `@Username`.

---

## 3. Game-Feel "Juice" (`SoundAndJuiceController` & `AltitudeLightingController`)

- **Landing Dust & Checkpoint Burst:** Subtle amethyst/gold particle puff on landing from high falls; celebratory upward chime + radial ring burst on hitting a new stage checkpoint.
- **Pitch-Varied Audio:** Randomize `PlaybackSpeed` (`0.94–1.06`) on jump, land, and coin pickup SFX to prevent ear fatigue.
- **Elastic Rope Tension Feedback:**
  - Dynamically scale rope stretch creak/hum volume and pitch by `currentDistance / ropeLength` when tension > `80%`.
  - When a partner anchors (`ANCHOR` active) and catches a falling player: brief crisp **camera micro-shake**, gold anchor spark at feet, and satisfying metallic lock SFX.
- **Spring-Tweened UI:** Use `TweenService` (`Enum.EasingStyle.Back` or `Quart`, `0.18s–0.28s`) for popups, coin increments, and stage banners.
- **Smooth Altitude Lighting:** Client-side `AltitudeLightingController` interpolates `Lighting` (`Ambient`, `OutdoorAmbient`, `Brightness`, `ClockTime`), `Atmosphere` (`Density`, `Color`, `Decay`, `Glare`), and `ColorCorrectionEffect` continuously from `Y = 0` to `Y = 500m` across all 5 zones (Obsidian Foundry -> Amethyst Spires -> Midnight Windway -> Violet Stratosphere -> Champagne Gold Summit).

---

## 4. Cross-Device Ergonomics (PC, Tablet, Mobile)

- **Safe-Area Awareness:** Set `ScreenGui.IgnoreGuiInset = true` for full-bleed backdrops/vignettes, and keep interactive HUD inside `GuiService:GetGuiInset()` / safe padding (`12px–16px` margin).
- **Target Viewports:** Must look crisp and non-overlapping at:
  - Desktop `1440×900` & `1920×1080`
  - Tablet `1024×768`
  - Mobile Portrait & Landscape `390×844` / `844×390`
- **Mobile Thumb Ergonomics (`MobileControlsController`):**
  - Detect touch via `UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled`.
  - Place **ANCHOR** (hold button, `64×64` minimum hit target) cleanly above/left of Roblox's default Jump button in the lower-right thumb zone—never overlapping the Jump button or thumbstick.
  - Keep `TETHER`, `SHOP`, and `INVITE` in compact left/top-left rail buttons (`>= 44×44` tap targets) so the Altitude Rail on the right stays uncluttered.
  - Support PC (`Left Shift` for Anchor, `E` / click for Tether) and Gamepad (`ButtonL2` / `ButtonB` for Anchor) via `ContextActionService`.
