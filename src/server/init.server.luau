--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Net = require(Shared.Net)

local Services = script:WaitForChild("Services")
local DataService = require(Services.DataService)
local AnalyticsService = require(Services.AnalyticsService)
local TowerService = require(Services.TowerService)
local TetherService = require(Services.TetherService)
local MonetizationService = require(Services.MonetizationService)

-- Deterministic Phase 2 Server Bootstrap: Net -> Init() -> Wire -> Start()
Net.Init()
DataService.Init()
AnalyticsService.Init()
TowerService.Init()
TetherService.Init()
MonetizationService.Init()

-- Cross-service wiring (zero circular dependencies)
TowerService.SetCoinMultiplierProvider(function(player: Player): number
	return MonetizationService.GetCoinMultiplier(player, TetherService.IsFriendTethered(player))
end)

TowerService.SetCheckpointLockProvider(function(player: Player): boolean
	return MonetizationService.OwnsPass(player, "CHECKPOINT_LOCK")
end)

TowerService.SetTetherCheckProvider(function(player: Player): boolean
	return TetherService.IsTethered(player)
end)

TowerService.SetMidFallCallback(function(player: Player, currentMeters: number)
	MonetizationService.NotifyMidFall(player, currentMeters)
end)

MonetizationService.SetTowerHooks({
	GetLastSafeCFrame = TowerService.GetLastSafeCFrame,
	GetCurrentStage = TowerService.GetCurrentStage,
	GetMaxStage = TowerService.GetMaxStage,
	ForceAdvanceStage = TowerService.ForceAdvanceStage,
	RewindPlayerToSafe = TowerService.RewindPlayerToSafe,
	GetPartner = TetherService.GetPartner,
	IsPartnerFalling = function(player: Player): boolean
		local partner = TetherService.GetPartner(player)
		return partner ~= nil and TowerService.IsPlayerFalling(partner)
	end,
})

DataService.Start()
AnalyticsService.Start()
TowerService.Start()
TetherService.Start()
MonetizationService.Start()

print("[TETHERED] Server Phase 2 initialized cleanly (50 Stages 0m-500m, DataStore, Monetization, Analytics).")
