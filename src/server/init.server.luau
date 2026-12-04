--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Net = require(Shared.Net)

local Services = script:WaitForChild("Services")
local TowerService = require(Services.TowerService)
local TetherService = require(Services.TetherService)

-- Deterministic Phase 1 Server Bootstrap: Init() -> Wire -> Start()
Net.Init()
TowerService.Init()
TetherService.Init()

TowerService.SetCoinMultiplierProvider(function(player: Player): number
	return TetherService.GetCoinMultiplier(player)
end)

TowerService.Start()
TetherService.Start()

print("[TETHERED] Server Phase 1 initialized cleanly (Stages 01-15).")
