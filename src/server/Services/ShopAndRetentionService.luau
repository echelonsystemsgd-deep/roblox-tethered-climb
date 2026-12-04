--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Cosmetics = require(Shared.Config.Cosmetics)
local Net = require(Shared.Net)

local Services = script.Parent
local DataService = require(Services.DataService)
local AnalyticsService = require(Services.AnalyticsService)

export type RetentionHooks = {
	SyncCoinsToTower: (Player, number) -> (),
	GetCurrentStage: (Player) -> number,
	ResetClimbForPrestige: (Player) -> (),
	OnRopeSkinChanged: (Player, Color3?, Color3?) -> (),
}

local ShopAndRetentionService = {}

local hooks: RetentionHooks? = nil
local sessionJoinTime: { [Player]: number } = {}
local claimedChests: { [Player]: { [string]: boolean } } = {}

local function getUtcDay(): number
	return math.floor(os.time() / 86400)
end

local function applyCharacterCosmetics(player: Player, character: Model)
	local profile = DataService.GetProfile(player)
	if not profile then
		return
	end
	local root = character:FindFirstChild("HumanoidRootPart")
	if not (root and root:IsA("BasePart")) then
		return
	end

	-- Clean existing cosmetic VFX
	for _, name in ipairs({ "TetheredTrail", "TrailAtt0", "TrailAtt1", "TetheredAura" }) do
		local old = root:FindFirstChild(name)
		if old then
			old:Destroy()
		end
	end
	local oldTitle = character:FindFirstChild("OverheadTitleGui")
	if oldTitle then
		oldTitle:Destroy()
	end

	-- Apply equipped Trail
	if profile.Equipped.Trail then
		local item = Cosmetics.GetItemById(profile.Equipped.Trail)
		if item then
			local att0 = Instance.new("Attachment")
			att0.Name = "TrailAtt0"
			att0.Position = Vector3.new(0, 1.2, 0)
			att0.Parent = root

			local att1 = Instance.new("Attachment")
			att1.Name = "TrailAtt1"
			att1.Position = Vector3.new(0, -1.2, 0)
			att1.Parent = root

			local trail = Instance.new("Trail")
			trail.Name = "TetheredTrail"
			trail.Attachment0 = att0
			trail.Attachment1 = att1
			trail.Color = ColorSequence.new(item.PrimaryColor, item.SecondaryColor)
			trail.Lifetime = 0.55
			trail.LightEmission = 0.85
			trail.Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 0.15),
				NumberSequenceKeypoint.new(1, 1),
			})
			trail.Parent = root
		end
	end

	-- Apply equipped Aura
	if profile.Equipped.Aura then
		local item = Cosmetics.GetItemById(profile.Equipped.Aura)
		if item then
			local emitter = Instance.new("ParticleEmitter")
			emitter.Name = "TetheredAura"
			emitter.Color = ColorSequence.new(item.PrimaryColor, item.SecondaryColor)
			emitter.Size = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 0.35),
				NumberSequenceKeypoint.new(1, 0),
			})
			emitter.Lifetime = NumberRange.new(0.6, 1.1)
			emitter.Rate = 18
			emitter.Speed = NumberRange.new(2, 5)
			emitter.SpreadAngle = Vector2.new(180, 180)
			emitter.LightEmission = 0.8
			emitter.Parent = root
		end
	end

	-- Apply Overhead Clan Tag + Equipped Title
	local head = character:FindFirstChild("Head")
	if head and head:IsA("BasePart") then
		local parts: { string } = {}
		if profile.ClanTag and profile.ClanTag ~= "" then
			table.insert(parts, `[{profile.ClanTag}]`)
		end
		if profile.Equipped.Title then
			local titleItem = Cosmetics.GetItemById(profile.Equipped.Title)
			if titleItem then
				table.insert(parts, titleItem.Name)
			end
		end
		if #parts > 0 then
			local gui = Instance.new("BillboardGui")
			gui.Name = "OverheadTitleGui"
			gui.Size = UDim2.fromOffset(220, 30)
			gui.StudsOffset = Vector3.new(0, 2.5, 0)
			gui.MaxDistance = 75
			gui.Adornee = head
			gui.Parent = character

			local lbl = Instance.new("TextLabel")
			lbl.Size = UDim2.fromScale(1, 1)
			lbl.BackgroundTransparency = 1
			lbl.Font = Enum.Font.GothamBold
			lbl.TextColor3 = Color3.fromRGB(212, 175, 55)
			lbl.TextStrokeTransparency = 0.25
			lbl.TextScaled = true
			lbl.Text = table.concat(parts, " ")
			lbl.Parent = gui
		end
	end

	-- Apply functional Climber Gear (Kinetic Reel +3 JumpPower)
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if humanoid and profile.Equipped.Gear == "Gear_KineticReel" then
		humanoid.UseJumpPower = true
		humanoid.JumpPower = math.max(humanoid.JumpPower, 59)
	end
end

local function syncRetentionState(player: Player)
	local profile = DataService.GetProfile(player)
	if not profile or not player.Parent then
		return
	end
	local utcDay = getUtcDay()
	local canClaimDaily = profile.DailyStreak.LastClaimUtcDay < utcDay
	local elapsed = math.floor(os.clock() - (sessionJoinTime[player] or os.clock()))

	Net.GetEvent("RetentionStateSync"):FireClient(player, {
		Coins = profile.Coins,
		Prestige = profile.Prestige,
		Summits = profile.Summits,
		OwnedCosmetics = profile.OwnedCosmetics,
		Equipped = profile.Equipped,
		DailyStreakCount = profile.DailyStreak.Count,
		CanClaimDaily = canClaimDaily,
		SessionSeconds = elapsed,
		ClaimedChests = claimedChests[player] or {},
	})
end

function ShopAndRetentionService.SetHooks(h: RetentionHooks)
	hooks = h
end

function ShopAndRetentionService.RefreshPlayer(player: Player)
	local profile = DataService.GetProfile(player)
	if profile and hooks then
		hooks.SyncCoinsToTower(player, profile.Coins)
	end
	if player.Character then
		applyCharacterCosmetics(player, player.Character)
	end
	syncRetentionState(player)
end

function ShopAndRetentionService.GetEquippedRopeColors(player: Player): (Color3?, Color3?)
	local profile = DataService.GetProfile(player)
	if not profile or not profile.Equipped.RopeSkin then
		return nil, nil
	end
	local item = Cosmetics.GetItemById(profile.Equipped.RopeSkin)
	if item then
		return item.PrimaryColor, item.SecondaryColor
	end
	return nil, nil
end

local function onBuyOrEquipCosmetic(player: Player, itemId: unknown)
	if not Net.CheckRateLimit(player, "Cosmetic", 0.4) then
		return
	end
	if typeof(itemId) ~= "string" then
		return
	end
	local item = Cosmetics.GetItemById(itemId)
	local profile = DataService.GetProfile(player)
	if not (item and profile) then
		return
	end

	-- Purchase if not owned
	if not profile.OwnedCosmetics[item.Id] then
		if profile.Coins < item.PriceCoins then
			Net.GetEvent("ToastNotification")
				:FireClient(player, `Need {item.PriceCoins - profile.Coins} more Coins for {item.Name}.`, "Warn")
			return
		end
		profile.Coins -= item.PriceCoins
		profile.OwnedCosmetics[item.Id] = true
		if hooks then
			hooks.SyncCoinsToTower(player, profile.Coins)
		end
		AnalyticsService.LogCoinFlow(
			player,
			false,
			item.PriceCoins,
			profile.Coins,
			Enum.AnalyticsEconomyTransactionType.Shop,
			item.Id
		)
		Net.GetEvent("ToastNotification"):FireClient(player, `Unlocked {item.Name}!`, "Success")
	end

	-- Equip or Play Emote
	if item.Category == "Trail" then
		profile.Equipped.Trail = item.Id
	elseif item.Category == "RopeSkin" then
		profile.Equipped.RopeSkin = item.Id
		if hooks then
			hooks.OnRopeSkinChanged(player, item.PrimaryColor, item.SecondaryColor)
		end
	elseif item.Category == "Aura" then
		profile.Equipped.Aura = item.Id
	elseif item.Category == "Gear" then
		profile.Equipped.Gear = item.Id
	elseif item.Category == "Title" then
		profile.Equipped.Title = item.Id
	elseif item.Category == "Emote" then
		Net.GetEvent("PlayEmote"):FireClient(player, item.Id)
	end

	if player.Character then
		applyCharacterCosmetics(player, player.Character)
	end

	DataService.SyncToClient(player)
	syncRetentionState(player)
end

local function onClaimPlaytimeChest(player: Player, chestId: unknown)
	if not Net.CheckRateLimit(player, "ClaimChest", 0.8) then
		return
	end
	if typeof(chestId) ~= "string" then
		return
	end
	local profile = DataService.GetProfile(player)
	local claimed = claimedChests[player]
	if not (profile and claimed) or claimed[chestId] then
		return
	end

	local chestDef: Cosmetics.PlaytimeChestDef? = nil
	for _, def in ipairs(Cosmetics.PlaytimeChests) do
		if def.Id == chestId then
			chestDef = def
			break
		end
	end
	if not chestDef then
		return
	end

	local elapsed = os.clock() - (sessionJoinTime[player] or os.clock())
	if elapsed < chestDef.RequiredSeconds then
		local remaining = math.ceil(chestDef.RequiredSeconds - elapsed)
		Net.GetEvent("ToastNotification"):FireClient(player, `Chest unlocks in {remaining}s of active play!`, "Warn")
		return
	end

	claimed[chestId] = true
	profile.Coins += chestDef.Coins
	if chestDef.BonusSaveTokens > 0 then
		profile.InstantSaveTokens += chestDef.BonusSaveTokens
	end
	if hooks then
		hooks.SyncCoinsToTower(player, profile.Coins)
	end
	AnalyticsService.LogCoinFlow(
		player,
		true,
		chestDef.Coins,
		profile.Coins,
		Enum.AnalyticsEconomyTransactionType.TimedReward,
		chestId
	)

	DataService.SyncToClient(player)
	syncRetentionState(player)
	Net.GetEvent("ToastNotification")
		:FireClient(player, `Claimed {chestDef.Label}: +{chestDef.Coins} Coins!`, "Success")
end

local function onClaimDailyStreak(player: Player)
	if not Net.CheckRateLimit(player, "ClaimDaily", 1.0) then
		return
	end
	local profile = DataService.GetProfile(player)
	if not profile then
		return
	end

	local today = getUtcDay()
	if profile.DailyStreak.LastClaimUtcDay >= today then
		Net.GetEvent("ToastNotification"):FireClient(player, "Daily Streak already claimed today!", "Info")
		return
	end

	if profile.DailyStreak.LastClaimUtcDay == today - 1 then
		profile.DailyStreak.Count = (profile.DailyStreak.Count % 7) + 1
	else
		profile.DailyStreak.Count = 1
	end
	profile.DailyStreak.LastClaimUtcDay = today

	local reward = Cosmetics.DailyStreakRewards[profile.DailyStreak.Count] or Cosmetics.DailyStreakRewards[1]
	profile.Coins += reward.Coins
	if reward.SaveTokens > 0 then
		profile.InstantSaveTokens += reward.SaveTokens
	end
	if hooks then
		hooks.SyncCoinsToTower(player, profile.Coins)
	end
	AnalyticsService.LogCoinFlow(
		player,
		true,
		reward.Coins,
		profile.Coins,
		Enum.AnalyticsEconomyTransactionType.TimedReward,
		`DailyStreak_Day{profile.DailyStreak.Count}`
	)

	DataService.SyncToClient(player)
	syncRetentionState(player)
	Net.GetEvent("ToastNotification")
		:FireClient(player, `Day {profile.DailyStreak.Count} Streak Claimed: +{reward.Coins} Coins!`, "Success")
end

local function onRedeemCreatorCode(player: Player, rawCode: unknown)
	if not Net.CheckRateLimit(player, "RedeemCode", 1.0) then
		return
	end
	if typeof(rawCode) ~= "string" then
		return
	end
	local code = string.upper(string.gsub(rawCode, "%s+", ""))
	local reward = Cosmetics.CreatorCodes[code]
	if not reward then
		Net.GetEvent("ToastNotification"):FireClient(player, `Invalid creator code: "{code}".`, "Warn")
		return
	end

	local profile = DataService.GetProfile(player)
	if not profile then
		return
	end
	if profile.OwnedCosmetics[`__code_{code}`] then
		Net.GetEvent("ToastNotification"):FireClient(player, `You already redeemed code {code}!`, "Info")
		return
	end

	profile.OwnedCosmetics[`__code_{code}`] = true
	profile.Coins += reward.Coins
	if hooks then
		hooks.SyncCoinsToTower(player, profile.Coins)
	end
	AnalyticsService.LogCoinFlow(
		player,
		true,
		reward.Coins,
		profile.Coins,
		Enum.AnalyticsEconomyTransactionType.Gameplay,
		`Code_{code}`
	)

	DataService.SyncToClient(player)
	syncRetentionState(player)
	Net.GetEvent("ToastNotification")
		:FireClient(player, `Code {code} redeemed! +{reward.Coins} Coins ({reward.Label})`, "Success")
end

local function onRequestPrestige(player: Player)
	if not Net.CheckRateLimit(player, "Prestige", 2.0) then
		return
	end
	local profile = DataService.GetProfile(player)
	if not (profile and hooks) then
		return
	end
	if hooks.GetCurrentStage(player) < 50 then
		Net.GetEvent("ToastNotification")
			:FireClient(player, "Reach the 500m Summit (Stage 50) to Ascend Prestige!", "Warn")
		return
	end

	profile.Prestige += 1
	hooks.ResetClimbForPrestige(player)
	DataService.SyncToClient(player)
	syncRetentionState(player)
	Net.GetEvent("ToastNotification"):FireAllClients(
		`@{player.DisplayName} ASCENDED TO PRESTIGE {profile.Prestige} (+{profile.Prestige * 15}% Coins)!`,
		"Success"
	)
end

function ShopAndRetentionService.Init()
	Net.GetEvent("BuyOrEquipCosmetic").OnServerEvent:Connect(onBuyOrEquipCosmetic)
	Net.GetEvent("ClaimPlaytimeChest").OnServerEvent:Connect(onClaimPlaytimeChest)
	Net.GetEvent("ClaimDailyStreak").OnServerEvent:Connect(onClaimDailyStreak)
	Net.GetEvent("RedeemCreatorCode").OnServerEvent:Connect(onRedeemCreatorCode)
	Net.GetEvent("RequestPrestige").OnServerEvent:Connect(onRequestPrestige)
end

function ShopAndRetentionService.Start()
	local function setupPlayer(player: Player)
		sessionJoinTime[player] = os.clock()
		claimedChests[player] = {}

		player.CharacterAdded:Connect(function(character: Model)
			task.defer(applyCharacterCosmetics, player, character)
		end)

		task.spawn(function()
			local deadline = os.clock() + 10
			while not DataService.IsLoaded(player) and player.Parent and os.clock() < deadline do
				task.wait(0.1)
			end
			if player.Character then
				applyCharacterCosmetics(player, player.Character)
			end
			syncRetentionState(player)
		end)
	end

	Players.PlayerAdded:Connect(setupPlayer)
	Players.PlayerRemoving:Connect(function(player: Player)
		sessionJoinTime[player] = nil
		claimedChests[player] = nil
	end)
	for _, player in ipairs(Players:GetPlayers()) do
		setupPlayer(player)
	end
end

return ShopAndRetentionService
