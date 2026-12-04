--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Net = require(Shared.Net)

local Services = script.Parent
local DataService = require(Services.DataService)

export type ClanHooks = {
	SyncCoinsToTower: (Player, number) -> (),
	RefreshOverhead: (Player) -> (),
}

type ClanInfo = {
	Tag: string,
	Name: string,
	LeaderUserId: number,
	Members: { number },
	MaxMembers: number,
	SummitPoints: number,
}

local CLAN_COIN_COST = 5000

local ClanService = {}

local hooks: ClanHooks? = nil
local clans: { [string]: ClanInfo } = {} -- keyed by uppercase 4-letter Tag

local function sanitizeTag(raw: string): string
	local clean = string.upper(string.gsub(raw, "[^%a%d]", ""))
	return string.sub(clean, 1, 4)
end

local function syncClanToPlayer(player: Player)
	local profile = DataService.GetProfile(player)
	local myTag = if profile then profile.ClanTag else nil
	local myClan = if myTag then clans[myTag] else nil

	local directory: { { Tag: string, Name: string, Members: number, MaxMembers: number } } = {}
	for _, clan in pairs(clans) do
		table.insert(directory, {
			Tag = clan.Tag,
			Name = clan.Name,
			Members = #clan.Members,
			MaxMembers = clan.MaxMembers,
		})
	end

	Net.GetEvent("ClanStateSync"):FireClient(player, {
		MyClanTag = myTag,
		MyClanName = if myClan then myClan.Name elseif profile then profile.ClanName else nil,
		Directory = directory,
	})
end

local function broadcastAllClans()
	for _, player in ipairs(Players:GetPlayers()) do
		syncClanToPlayer(player)
	end
end

function ClanService.SetHooks(h: ClanHooks)
	hooks = h
end

function ClanService.HasClanBonus(player: Player): boolean
	local profile = DataService.GetProfile(player)
	return profile ~= nil and profile.ClanTag ~= nil and profile.ClanTag ~= ""
end

function ClanService.CreateClanFree(player: Player, tag: string, name: string): boolean
	local profile = DataService.GetProfile(player)
	if not profile then
		return false
	end
	local cleanTag = sanitizeTag(tag)
	if #cleanTag < 2 then
		Net.GetEvent("ToastNotification"):FireClient(player, "Clan Tag must be 2-4 letters/numbers.", "Warn")
		return false
	end
	if clans[cleanTag] then
		Net.GetEvent("ToastNotification"):FireClient(player, `Clan [{cleanTag}] already exists!`, "Warn")
		return false
	end

	local cleanName = string.sub(name, 1, 20)
	if #cleanName < 2 then
		cleanName = `Clan {cleanTag}`
	end

	clans[cleanTag] = {
		Tag = cleanTag,
		Name = cleanName,
		LeaderUserId = player.UserId,
		Members = { player.UserId },
		MaxMembers = 12,
		SummitPoints = 0,
	}

	profile.ClanTag = cleanTag
	profile.ClanName = cleanName
	DataService.SyncToClient(player)
	if hooks then
		hooks.RefreshOverhead(player)
	end
	broadcastAllClans()
	Net.GetEvent("ToastNotification"):FireAllClients(
		`@{player.DisplayName} founded Climbing Clan [{cleanTag}] {cleanName}! (+10% Clan Coins)`,
		"Success"
	)
	return true
end

function ClanService.Init()
	Net.GetEvent("CreateClan").OnServerEvent:Connect(function(player: Player, rawTag: unknown, rawName: unknown)
		if not Net.CheckRateLimit(player, "CreateClan", 1.5) then
			return
		end
		if typeof(rawTag) ~= "string" or typeof(rawName) ~= "string" then
			return
		end
		local profile = DataService.GetProfile(player)
		if not profile then
			return
		end
		if profile.Coins < CLAN_COIN_COST then
			Net.GetEvent("ToastNotification")
				:FireClient(
					player,
					`Need {CLAN_COIN_COST} Coins (or use Instant Clan Charter 149 R$ in Store!).`,
					"Warn"
				)
			return
		end
		if ClanService.CreateClanFree(player, rawTag, rawName) then
			profile.Coins -= CLAN_COIN_COST
			if hooks then
				hooks.SyncCoinsToTower(player, profile.Coins)
			end
			DataService.SyncToClient(player)
		end
	end)

	Net.GetEvent("JoinClan").OnServerEvent:Connect(function(player: Player, rawTag: unknown)
		if not Net.CheckRateLimit(player, "JoinClan", 1.0) then
			return
		end
		if typeof(rawTag) ~= "string" then
			return
		end
		local tag = sanitizeTag(rawTag)
		local clan = clans[tag]
		local profile = DataService.GetProfile(player)
		if not (clan and profile) then
			return
		end
		if #clan.Members >= clan.MaxMembers then
			Net.GetEvent("ToastNotification"):FireClient(player, `Clan [{tag}] is full!`, "Warn")
			return
		end
		table.insert(clan.Members, player.UserId)
		profile.ClanTag = clan.Tag
		profile.ClanName = clan.Name
		DataService.SyncToClient(player)
		if hooks then
			hooks.RefreshOverhead(player)
		end
		broadcastAllClans()
		Net.GetEvent("ToastNotification"):FireClient(player, `Joined Clan [{clan.Tag}] (+10% Coins)!`, "Success")
	end)

	Net.GetEvent("LeaveClan").OnServerEvent:Connect(function(player: Player)
		if not Net.CheckRateLimit(player, "LeaveClan", 1.0) then
			return
		end
		local profile = DataService.GetProfile(player)
		if not profile or not profile.ClanTag then
			return
		end
		local clan = clans[profile.ClanTag]
		if clan then
			for i = #clan.Members, 1, -1 do
				if clan.Members[i] == player.UserId then
					table.remove(clan.Members, i)
				end
			end
		end
		profile.ClanTag = nil
		profile.ClanName = nil
		DataService.SyncToClient(player)
		if hooks then
			hooks.RefreshOverhead(player)
		end
		broadcastAllClans()
		Net.GetEvent("ToastNotification"):FireClient(player, "Left Climbing Clan.", "Info")
	end)
end

function ClanService.Start()
	Players.PlayerAdded:Connect(function(player: Player)
		task.delay(1.5, function()
			if player.Parent then
				syncClanToPlayer(player)
			end
		end)
	end)
	for _, player in ipairs(Players:GetPlayers()) do
		task.defer(syncClanToPlayer, player)
	end
end

return ClanService
