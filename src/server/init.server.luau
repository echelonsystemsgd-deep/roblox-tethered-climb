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
local LeaderboardService = require(Services.LeaderboardService)
local AntiExploitService = require(Services.AntiExploitService)
local ShopAndRetentionService = require(Services.ShopAndRetentionService)

-- Deterministic Phase 3 Server Bootstrap: Net -> Init() -> Wire -> Start()
Net.Init()
DataService.Init()
AnalyticsService.Init()
TowerService.Init()
TetherService.Init()
MonetizationService.Init()
LeaderboardService.Init()
AntiExploitService.Init()
ShopAndRetentionService.Init()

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

TowerService.SetSummitCallback(function(player: Player, totalSummits: number, runSeconds: number)
	LeaderboardService.RecordSummit(player, totalSummits, runSeconds)
end)

TowerService.SetTeleportGraceCallback(function(player: Player, seconds: number)
	AntiExploitService.GrantGrace(player, seconds)
end)

TetherService.SetRopeColorProvider(ShopAndRetentionService.GetEquippedRopeColors)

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
	OnCosmeticsGranted = ShopAndRetentionService.RefreshPlayer,
})

AntiExploitService.SetHooks({
	IsTethered = TetherService.IsTethered,
	GetLastSafeCFrame = TowerService.GetLastSafeCFrame,
	GetLastBounceTime = TowerService.GetLastBounceTime,
})

ShopAndRetentionService.SetHooks({
	SyncCoinsToTower = TowerService.SyncCoins,
	GetCurrentStage = TowerService.GetCurrentStage,
	ResetClimbForPrestige = TowerService.ResetClimb,
	OnRopeSkinChanged = TetherService.ApplyRopeSkin,
})

DataService.Start()
AnalyticsService.Start()
TowerService.Start()
TetherService.Start()
MonetizationService.Start()
LeaderboardService.Start()
AntiExploitService.Start()
ShopAndRetentionService.Start()

print("[TETHERED] Server Phase 3 initialized cleanly (Leaderboards, Shop, Streaks, Chests, Anti-Exploit).")
