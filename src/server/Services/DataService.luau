--!strict

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Net = require(Shared.Net)

export type PlayerProfile = {
	SchemaVersion: number,
	Coins: number,
	HighestStage: number,
	Summits: number,
	Prestige: number,
	BestSummitSeconds: number?,
	InstantSaveTokens: number,
	StarterPackPurchased: boolean,
	OwnedCosmetics: { [string]: boolean },
	Equipped: {
		Trail: string?,
		RopeSkin: string?,
		Aura: string?,
		Gear: string?,
		Title: string?,
	},
	ClanTag: string?,
	ClanName: string?,
	CompletedChallenges: { [string]: boolean },
	ProcessedReceipts: { string },
	DailyStreak: {
		Count: number,
		LastClaimUtcDay: number,
	},
	_SessionLock: string?,
	_SessionHeartbeat: number?,
}

local DATASTORE_NAME = "TetheredProfiles_v1"
local MAX_RECEIPT_HISTORY = 100
local STALE_LOCK_SECONDS = 1800 -- 30 minutes

local DataService = {}

local store: GlobalDataStore? = nil
local storeAvailable = false
local profiles: { [Player]: PlayerProfile } = {}
local loadedFlags: { [Player]: boolean } = {}
local sessionLoadFailed: { [Player]: boolean } = {}
local isShuttingDown = false

local function createDefaultProfile(): PlayerProfile
	return {
		SchemaVersion = 1,
		Coins = 0,
		HighestStage = 0,
		Summits = 0,
		Prestige = 0,
		BestSummitSeconds = nil,
		InstantSaveTokens = 1, -- 1 free starter save token so every player experiences Instant Save once!
		StarterPackPurchased = false,
		OwnedCosmetics = {},
		Equipped = {
			Trail = nil,
			RopeSkin = nil,
			Aura = nil,
			Gear = nil,
			Title = nil,
		},
		ClanTag = nil,
		ClanName = nil,
		CompletedChallenges = {},
		ProcessedReceipts = {},
		DailyStreak = {
			Count = 0,
			LastClaimUtcDay = 0,
		},
		_SessionLock = nil,
		_SessionHeartbeat = nil,
	}
end

local function reconcileProfile(raw: { [string]: any }?): PlayerProfile
	local defaults = createDefaultProfile()
	if type(raw) ~= "table" then
		return defaults
	end

	local result: { [string]: any } = raw
	for key, defaultVal in pairs(defaults :: { [string]: any }) do
		if result[key] == nil then
			if type(defaultVal) == "table" then
				result[key] = table.clone(defaultVal)
			else
				result[key] = defaultVal
			end
		end
	end

	if type(result.ProcessedReceipts) ~= "table" then
		result.ProcessedReceipts = {}
	end
	if type(result.OwnedCosmetics) ~= "table" then
		result.OwnedCosmetics = {}
	end
	if type(result.Equipped) ~= "table" then
		result.Equipped = { Trail = nil, RopeSkin = nil, Aura = nil }
	end
	if type(result.DailyStreak) ~= "table" then
		result.DailyStreak = { Count = 0, LastClaimUtcDay = 0 }
	end

	return (result :: unknown) :: PlayerProfile
end

local function getKey(userId: number): string
	return `player_{userId}`
end

local function updateWithRetry(key: string, transform: (any) -> any): (boolean, any)
	if not storeAvailable or not store then
		return false, "DataStore unavailable"
	end

	local lastErr: any = nil
	for attempt = 1, 3 do
		local ok, result = pcall(function()
			return (store :: GlobalDataStore):UpdateAsync(key, transform)
		end)
		if ok then
			return true, result
		end
		lastErr = result
		if attempt < 3 then
			task.wait(0.6 * (2 ^ (attempt - 1)))
		end
	end
	return false, lastErr
end

function DataService.GetProfile(player: Player): PlayerProfile?
	return profiles[player]
end

function DataService.IsLoaded(player: Player): boolean
	return loadedFlags[player] == true and profiles[player] ~= nil
end

function DataService.SyncToClient(player: Player)
	local profile = profiles[player]
	if not profile or not player.Parent then
		return
	end
	Net.GetEvent("ProfileSync"):FireClient(player, {
		Coins = profile.Coins,
		HighestStage = profile.HighestStage,
		Summits = profile.Summits,
		Prestige = profile.Prestige,
		InstantSaveTokens = profile.InstantSaveTokens,
		StarterPackPurchased = profile.StarterPackPurchased,
	})
end

function DataService.HasProcessedReceipt(player: Player, purchaseId: string): boolean
	local profile = profiles[player]
	if not profile then
		return false
	end
	for _, existingId in ipairs(profile.ProcessedReceipts) do
		if existingId == purchaseId then
			return true
		end
	end
	return false
end

function DataService.RecordReceipt(player: Player, purchaseId: string)
	local profile = profiles[player]
	if not profile then
		return
	end
	table.insert(profile.ProcessedReceipts, purchaseId)
	while #profile.ProcessedReceipts > MAX_RECEIPT_HISTORY do
		table.remove(profile.ProcessedReceipts, 1)
	end
end

function DataService.SaveAsync(player: Player, releaseLock: boolean?): boolean
	local profile = profiles[player]
	if not profile then
		return false
	end

	-- Never overwrite cloud data if this session failed to load from DataStore!
	if sessionLoadFailed[player] then
		return false
	end

	if not storeAvailable then
		-- Studio fallback when API Services are disabled
		return true
	end

	local jobId = if game.JobId ~= "" then game.JobId else "StudioSession"
	local snapshot = table.clone(profile)
	snapshot._SessionLock = if releaseLock then nil else jobId
	snapshot._SessionHeartbeat = if releaseLock then nil else os.time()

	local ok, err = updateWithRetry(getKey(player.UserId), function(_old: any)
		return snapshot
	end)
	if not ok then
		warn(`[TETHERED][DataService] Failed to save profile for {player.Name}: {tostring(err)}`)
	end
	return ok
end

local function loadPlayerProfile(player: Player)
	local jobId = if game.JobId ~= "" then game.JobId else "StudioSession"

	if not storeAvailable then
		profiles[player] = createDefaultProfile()
		loadedFlags[player] = true
		DataService.SyncToClient(player)
		return
	end

	local lockedByOther = false
	local ok, loaded = updateWithRetry(getKey(player.UserId), function(oldData: any)
		local profile = reconcileProfile(oldData)
		local now = os.time()
		local existingLock = profile._SessionLock
		local heartbeat = profile._SessionHeartbeat or 0

		if existingLock ~= nil and existingLock ~= jobId and (now - heartbeat) < STALE_LOCK_SECONDS then
			lockedByOther = true
			return nil -- Abort write so we never overwrite an active session
		end

		profile._SessionLock = jobId
		profile._SessionHeartbeat = now
		return profile
	end)

	if not player.Parent then
		return
	end

	if lockedByOther then
		player:Kick("Your TETHERED save profile is still closing in another server. Please rejoin in a moment.")
		return
	end

	if ok and type(loaded) == "table" then
		profiles[player] = reconcileProfile(loaded)
		loadedFlags[player] = true
	else
		warn(
			`[TETHERED][DataService] DataStore load failed for {player.Name} — read-only fallback active: {tostring(
				loaded
			)}`
		)
		sessionLoadFailed[player] = true
		profiles[player] = createDefaultProfile()
		loadedFlags[player] = false
	end

	DataService.SyncToClient(player)
end

local function onPlayerRemoving(player: Player)
	if profiles[player] and not sessionLoadFailed[player] then
		DataService.SaveAsync(player, true)
	end
	profiles[player] = nil
	loadedFlags[player] = nil
	sessionLoadFailed[player] = nil
end

function DataService.Init()
	local ok, result = pcall(function()
		return DataStoreService:GetDataStore(DATASTORE_NAME)
	end)
	if ok and result then
		store = result
		-- Probe API availability safely in Studio
		if RunService:IsStudio() then
			local probeOk = pcall(function()
				(result :: GlobalDataStore):GetAsync("__tethered_probe__")
			end)
			storeAvailable = probeOk
			if not probeOk then
				warn(
					"[TETHERED][DataService] Studio API Services disabled — using in-memory profiles (enable Studio Access to API Services for persistent tests)."
				)
			end
		else
			storeAvailable = true
		end
	else
		storeAvailable = false
		warn(`[TETHERED][DataService] DataStore unavailable: {tostring(result)}`)
	end
end

function DataService.Start()
	Players.PlayerAdded:Connect(function(player: Player)
		task.spawn(loadPlayerProfile, player)
	end)
	Players.PlayerRemoving:Connect(onPlayerRemoving)

	for _, player in ipairs(Players:GetPlayers()) do
		task.spawn(loadPlayerProfile, player)
	end

	-- Periodic autosave heartbeat every 90s
	task.spawn(function()
		while not isShuttingDown do
			task.wait(90)
			for player in pairs(profiles) do
				if player.Parent and loadedFlags[player] then
					task.spawn(DataService.SaveAsync, player, false)
				end
			end
		end
	end)

	-- Safe concurrent flush on server shutdown
	game:BindToClose(function()
		isShuttingDown = true
		local activePlayers: { Player } = {}
		for player in pairs(profiles) do
			table.insert(activePlayers, player)
		end

		local remaining = #activePlayers
		if remaining == 0 then
			return
		end

		for _, player in ipairs(activePlayers) do
			task.spawn(function()
				DataService.SaveAsync(player, true)
				remaining -= 1
			end)
		end

		local deadline = os.clock() + (if RunService:IsStudio() then 3 else 25)
		while remaining > 0 and os.clock() < deadline do
			task.wait(0.1)
		end
	end)
end

return DataService
