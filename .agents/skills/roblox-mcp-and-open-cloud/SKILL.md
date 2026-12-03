---
name: roblox-mcp-and-open-cloud
description: Operational playbook for pairing Rojo live sync and builds with the Official Roblox Studio MCP Server and the Roblox Open Cloud Place Publishing API. Use when syncing code to Studio, building .rbxl files, running live Studio MCP playtests/inspections, or publishing versions to Roblox.
---

# Roblox MCP, Rojo & Open Cloud Playbook — TETHERED

## Source-of-Truth Rule

- **Git + Rojo is the single source of truth for all code and config.** Never author or leave un-synced scripts only inside Roblox Studio.
- **Roblox Studio MCP Server** is used for live DataModel inspection, visual scene/lighting/UI verification, running playtests, reading Studio Output logs, and invoking authorized Open Cloud tools (`open_cloud_invoke`).
- **Roblox Open Cloud API** is used for automated `.rbxl` version publishing and product/place operations from CLI or CI.

---

## 1. Rojo Workflow (Local Sync & Builds)

### Toolchain Management (`rokit.toml`)
Pin exact tool versions in `rokit.toml` at repo root:
- `rojo` (live sync & `.rbxl` build)
- `stylua` (Luau formatter)
- `selene` (Luau static linter)

### Daily Commands
```powershell
# Live-sync src/ into an open Roblox Studio place (default port 34872)
rojo serve default.project.json

# Build a standalone place file for QA or Open Cloud publishing
rojo build default.project.json -o build/tethered.rbxl

# Format & lint before every commit or publish
stylua --check src/
selene src/
```

---

## 2. Official Roblox Studio MCP Server Setup & Usage

### Enabling Inside Roblox Studio
1. Open the published TETHERED experience in the latest **Roblox Studio**.
2. Open **Assistant** -> click **`…`** (menu) -> **Settings** -> **MCP Servers**.
3. Toggle **Enable Studio as MCP server** ON.
4. For Open Cloud operations inside Studio, configure per-game **`open_cloud_invoke`** permissions in the same settings panel.
5. Connect Antigravity's MCP configuration to the Studio MCP server binary/endpoint and verify tools appear cleanly.

### Live Verification Workflow via Studio MCP
When verifying a feature or debugging:
1. Ensure `rojo serve` is running and connected in Roblox Studio (via the Rojo Studio plugin).
2. Use Studio MCP tools to:
   - Inspect the live `DataModel` hierarchy (`Workspace`, `ServerScriptService`, `ReplicatedStorage`, `StarterPlayer`).
   - Verify generated tower stages, `RopeConstraint` attachments, and `Lighting`/`Atmosphere` properties.
   - Launch a **Playtest** (or **Local Server 2-Player test** for Duo tether verification).
   - Read Studio **Output console logs** to verify zero Luau runtime errors, zero infinite yield warnings, and clean `Init()`/`Start()` boot.
3. Any permanent code or config fix MUST be edited in `src/` (never left as a Studio-only edit).

---

## 3. Roblox Open Cloud Place Publishing API

### Credential Security (Zero Secrets in Git)
- Store credentials ONLY in `.env.local` (gitignored) for local publishing and in **GitHub Actions Secrets** for CI.
- Required environment variables:
  - `ROBLOX_OPEN_CLOUD_API_KEY` — Scoped API key with `universe-places:write` permission restricted to the TETHERED Universe.
  - `ROBLOX_UNIVERSE_ID` — Numeric Universe ID from Creator Hub.
  - `ROBLOX_PLACE_ID` — Numeric Start Place ID from Creator Hub.
- Never hardcode or print the API key in logs, scripts, or commits.

### Publishing a Verified `.rbxl` Build
Endpoint:
```text
POST https://apis.roblox.com/universes/v1/{universeId}/places/{placeId}/versions?versionType=Published
```
Headers:
- `x-api-key: $ROBLOX_OPEN_CLOUD_API_KEY`
- `Content-Type: application/octet-stream`
Body: raw binary contents of `build/tethered.rbxl`.

### Safe Publish Checklist
1. `stylua --check src/` passes.
2. `selene src/` passes with zero errors.
3. Live Studio playtest confirms zero runtime errors in Output.
4. `rojo build default.project.json -o build/tethered.rbxl` succeeds.
5. Publish to staging (`versionType=Saved`) first if testing, then `versionType=Published` for live release.
6. Confirm HTTP `200` response with incremented `versionNumber`.
