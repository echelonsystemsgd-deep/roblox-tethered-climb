--!strict

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared.Config.GameConfig)
local Products = require(Shared.Config.Products)
local Net = require(Shared.Net)

local Services = script.Parent
local DataService = require(Services.DataService)
local AnalyticsService = require(Services.AnalyticsService)

export type TowerHooks = {
	GetLastSafeCFrame: (Player) -> CFrame,
	GetCurrentStage: (Player) -> number,
	GetMaxStage: () -> number,
	ForceAdvanceStage: (Player) -> boolean,
	RewindPlayerToSafe: (Player) -> boolean,
	GetPartner: (Player) -> Player?,
	IsPartnerFalling: (Player) -> boolean,
	OnCosmeticsGranted: ((Player) -> ())?,
	OnHostTournament: ((Player) -> ())?,
	OnCreateClanInstant: ((Player) -> ())?,
	HasClanBonus: ((Player) -> boolean)?,
}

local DEFAULT_GRAVITY = 196.2
local LOW_GRAVITY_VALUE = 112.0
local LOW_GRAVITY_DURATION = 180 -- 3 minutes
local DOUBLE_COINS_DURATION = 600 -- 10 minutes
local SAVE_PROMPT_COOLDOWN = 15

local MonetizationService = {}

local towerHooks: TowerHooks? = nil
local passCache: { [Player]: { [string]: boolean } } = {}
local coilEnabled: { [Player]: boolean } = {}
local lastSavePromptAt: { [Player]: number } = {}

local lowGravityEndsAt = 0
local doubleCoinsEndsAt = 0

local function broadcastBoosts()
	local now = os.clock()
	local lowGravLeft = math.max(0, math.ceil(lowGravityEndsAt - now))
	local doubleCoinsLeft = math.max(0, math.ceil(doubleCoinsEndsAt - now))

	Workspace.Gravity = if lowGravLeft > 0 then LOW_GRAVITY_VALUE else DEFAULT_GRAVITY

	Net.GetEvent("ServerBoostUpdated"):FireAllClients({
		LowGravitySeconds = lowGravLeft,
		DoubleCoinsSeconds = doubleCoinsLeft,
	})
end

local function applyCharacterPerks(player: Player, character: Model)
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if not humanoid then
		return
	end

	local ownsCoil = MonetizationService.OwnsPass(player, "GRAVITY_COIL")
	if ownsCoil and coilEnabled[player] then
		humanoid.WalkSpeed = 20
		humanoid.UseJumpPower = true
		humanoid.JumpPower = 66
	else
		humanoid.WalkSpeed = 15
		humanoid.UseJumpPower = true
		humanoid.JumpPower = 56
	end

	-- Floating VIP Champagne Gold Crown
	if MonetizationService.OwnsPass(player, "VIP_CROWN") then
		local head = character:FindFirstChild("Head")
		if head and head:IsA("BasePart") and not character:FindFirstChild("VipGoldCrown") then
			local crown = Instance.new("Part")
			crown.Name = "VipGoldCrown"
			crown.Size = Vector3.new(1.5, 0.4, 1.5)
			crown.Shape = Enum.PartType.Cylinder
			crown.Material = Enum.Material.Neon
			crown.Color = GameConfig.Colors.ChampagneGold
			crown.CanCollide = false
			crown.Massless = true
			crown.CFrame = head.CFrame * CFrame.new(0, 1.55, 0) * CFrame.Angles(0, 0, math.rad(90))
			crown.Parent = character

			local weld = Instance.new("WeldConstraint")
			weld.Part0 = head
			weld.Part1 = crown
			weld.Parent = crown
		end
	end
end

function MonetizationService.SetTowerHooks(hooks: TowerHooks)
	towerHooks = hooks
end

function MonetizationService.OwnsPass(player: Player, passKey: string): boolean
	local cache = passCache[player]
	return cache ~= nil and cache[passKey] == true
end

function MonetizationService.GetCoinMultiplier(player: Player, isFriendTethered: boolean): number
	local mult = 1.0
	if MonetizationService.OwnsPass(player, "VIP_CROWN") then
		mult *= 2.0
	end
	if os.clock() < doubleCoinsEndsAt then
		mult *= 2.0
	end
	if isFriendTethered then
		mult *= GameConfig.Tether.FriendCoinMultiplier
	end
	if towerHooks and towerHooks.HasClanBonus and towerHooks.HasClanBonus(player) then
		mult *= 1.1
	end
	local profile = DataService.GetProfile(player)
	if profile and profile.Prestige > 0 then
		mult *= (1 + profile.Prestige * 0.15)
	end
	return mult
end

function MonetizationService.NotifyMidFall(player: Player, currentMeters: number)
	local now = os.clock()
	local lastAt = lastSavePromptAt[player] or 0
	if (now - lastAt) < SAVE_PROMPT_COOLDOWN then
		return
	end
	lastSavePromptAt[player] = now

	local profile = DataService.GetProfile(player)
	local freeTokens = if profile then profile.InstantSaveTokens else 0
	local partner = if towerHooks then towerHooks.GetPartner(player) else nil
	local bothFalling = partner ~= nil and towerHooks ~= nil and towerHooks.IsPartnerFalling(player)

	AnalyticsService.LogFunnelStep(player, "FirstFallDetected")
	AnalyticsService.LogFunnelStep(player, "FirstSavePromptShown")

	Net.GetEvent("ShowInstantSavePrompt"):FireClient(player, {
		FreeTokens = freeTokens,
		Meters = math.floor(currentMeters),
		ShowDuoRescue = bothFalling,
		PartnerName = if partner then partner.DisplayName else nil,
	})
end

local function grantDevProductEffect(player: Player, productKey: string): boolean
	local profile = DataService.GetProfile(player)
	if not profile then
		return false
	end

	if productKey == "INSTANT_SAVE" then
		if towerHooks then
			towerHooks.RewindPlayerToSafe(player)
			Net.GetEvent("ToastNotification"):FireClient(player, "INSTANT SAVE! Rewound to safety.", "Success")
		end
		return true
	elseif productKey == "DUO_RESCUE" then
		if towerHooks then
			towerHooks.RewindPlayerToSafe(player)
			local partner = towerHooks.GetPartner(player)
			if partner then
				towerHooks.RewindPlayerToSafe(partner)
				Net.GetEvent("ToastNotification")
					:FireAllClients(`@{player.DisplayName} RESCUED @{partner.DisplayName} mid-fall!`, "Success")
			else
				Net.GetEvent("ToastNotification"):FireClient(player, "Rewound to safety!", "Success")
			end
		end
		return true
	elseif productKey == "SKIP_STAGE" then
		if towerHooks and towerHooks.ForceAdvanceStage(player) then
			Net.GetEvent("ToastNotification"):FireClient(player, "Skipped to next stage checkpoint!", "Success")
			return true
		end
		return false
	elseif productKey == "SAVE_TOKEN_PACK_3" then
		profile.InstantSaveTokens += 3
		DataService.SyncToClient(player)
		Net.GetEvent("ToastNotification"):FireClient(player, "+3 Instant Save Tokens added!", "Success")
		return true
	elseif productKey == "SERVER_LOW_GRAVITY" then
		local now = os.clock()
		lowGravityEndsAt = math.max(lowGravityEndsAt, now) + LOW_GRAVITY_DURATION
		broadcastBoosts()
		Net.GetEvent("ToastNotification")
			:FireAllClients(`@{player.DisplayName} activated LOW GRAVITY for the entire server!`, "Success")
		return true
	elseif productKey == "SERVER_DOUBLE_COINS" then
		local now = os.clock()
		doubleCoinsEndsAt = math.max(doubleCoinsEndsAt, now) + DOUBLE_COINS_DURATION
		broadcastBoosts()
		Net.GetEvent("ToastNotification")
			:FireAllClients(`@{player.DisplayName} activated 2x COINS for the entire server!`, "Success")
		return true
	elseif productKey == "STARTER_PACK" then
		if profile.StarterPackPurchased then
			return true
		end
		profile.StarterPackPurchased = true
		profile.InstantSaveTokens += 1
		profile.OwnedCosmetics["Trail_ChampagneGold"] = true
		profile.Equipped.Trail = "Trail_ChampagneGold"
		DataService.SyncToClient(player)
		if towerHooks and towerHooks.OnCosmeticsGranted then
			towerHooks.OnCosmeticsGranted(player)
		end
		Net.GetEvent("ToastNotification")
			:FireClient(player, "Starter Climb Pack unlocked! (+1 Save Token + Champagne Trail)", "Success")
		return true
	elseif productKey == "MYTHIC_TETHER_BUNDLE" then
		profile.InstantSaveTokens += 5
		profile.OwnedCosmetics["Rope_Lightning"] = true
		profile.OwnedCosmetics["Rope_MoltenGold"] = true
		profile.OwnedCosmetics["Aura_Void"] = true
		DataService.SyncToClient(player)
		if towerHooks and towerHooks.OnCosmeticsGranted then
			towerHooks.OnCosmeticsGranted(player)
		end
		Net.GetEvent("ToastNotification")
			:FireClient(player, "Mythic Tether Bundle unlocked! (+5 Save Tokens + Mythic Skins)", "Success")
		return true
	elseif productKey == "HOST_TOURNAMENT" then
		if towerHooks and towerHooks.OnHostTournament then
			towerHooks.OnHostTournament(player)
		end
		return true
	elseif productKey == "CREATE_CLAN" then
		if towerHooks and towerHooks.OnCreateClanInstant then
			towerHooks.OnCreateClanInstant(player)
		end
		return true
	elseif productKey == "CLAN_SLOT_EXPANSION" then
		Net.GetEvent("ToastNotification"):FireClient(player, "Clan capacity expanded by +10 slots!", "Success")
		return true
	elseif
		productKey == "COINS_500"
		or productKey == "COINS_1500"
		or productKey == "COINS_5000"
		or productKey == "COINS_15000"
	then
		local grantMap: { [string]: number } = {
			COINS_500 = 500,
			COINS_1500 = 1500,
			COINS_5000 = 5000,
			COINS_15000 = 15000,
		}
		local amount = grantMap[productKey] or 500
		profile.Coins += amount
		DataService.SyncToClient(player)
		if towerHooks and towerHooks.OnCosmeticsGranted then
			towerHooks.OnCosmeticsGranted(player)
		end
		AnalyticsService.LogCoinFlow(
			player,
			true,
			amount,
			profile.Coins,
			Enum.AnalyticsEconomyTransactionType.IAP,
			productKey
		)
		Net.GetEvent("ToastNotification"):FireClient(player, `+{amount} Coins added to your balance!`, "Success")
		return true
	end

	return false
end

-- Strict idempotent MarketplaceService.ProcessReceipt
local function processReceipt(receiptInfo: {
	PurchaseId: string,
	PlayerId: number,
	ProductId: number,
	CurrencySpent: number,
}): Enum.ProductPurchaseDecision
	local player = Players:GetPlayerByUserId(receiptInfo.PlayerId)
	if not player then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end

	if not DataService.IsLoaded(player) then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end

	-- Idempotency: already processed -> grant cleanly without double-applying
	if DataService.HasProcessedReceipt(player, receiptInfo.PurchaseId) then
		return Enum.ProductPurchaseDecision.PurchaseGranted
	end

	local productInfo = Products.GetDevProductById(receiptInfo.ProductId)
	if not productInfo then
		warn(`[TETHERED][Monetization] Unknown ProductId in receipt: {receiptInfo.ProductId}`)
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end

	local ok, granted = pcall(grantDevProductEffect, player, productInfo.Key)
	if not ok or not granted then
		warn(`[TETHERED][Monetization] Failed to apply product {productInfo.Key}: {tostring(granted)}`)
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end

	DataService.RecordReceipt(player, receiptInfo.PurchaseId)
	local saved = DataService.SaveAsync(player, false)
	if not saved then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end

	AnalyticsService.LogFunnelStep(player, "FirstPurchaseCompleted")
	return Enum.ProductPurchaseDecision.PurchaseGranted
end

local function loadPlayerPasses(player: Player)
	local cache: { [string]: boolean } = {}
	passCache[player] = cache
	coilEnabled[player] = true

	for key, passInfo in pairs(Products.GamePasses) do
		if passInfo.PassId > 0 then
			local ok, owns = pcall(function()
				return MarketplaceService:UserOwnsGamePassAsync(player.UserId, passInfo.PassId)
			end)
			if ok and owns then
				cache[key] = true
			end
		end
	end

	player:SetAttribute("OwnsGravityCoil", cache["GRAVITY_COIL"] == true)
	player:SetAttribute("OwnsCheckpointLock", cache["CHECKPOINT_LOCK"] == true)
	player:SetAttribute("OwnsVipCrown", cache["VIP_CROWN"] == true)

	if player.Character then
		applyCharacterPerks(player, player.Character)
	end
end

local function onUseInstantSaveToken(player: Player, isDuo: unknown)
	if not Net.CheckRateLimit(player, "UseSaveToken", 1.5) then
		return
	end
	local profile = DataService.GetProfile(player)
	if not profile or profile.InstantSaveTokens <= 0 then
		Net.GetEvent("ToastNotification"):FireClient(player, "No free Instant Save tokens remaining.", "Warn")
		return
	end

	profile.InstantSaveTokens -= 1
	DataService.SyncToClient(player)

	if towerHooks then
		towerHooks.RewindPlayerToSafe(player)
		if isDuo == true then
			local partner = towerHooks.GetPartner(player)
			if partner then
				towerHooks.RewindPlayerToSafe(partner)
			end
		end
	end
	Net.GetEvent("ToastNotification")
		:FireClient(player, `Used Free Save Token! ({profile.InstantSaveTokens} left)`, "Success")
end

local function onRequestBuyProduct(player: Player, productKey: unknown)
	if not Net.CheckRateLimit(player, "BuyProduct", 0.8) then
		return
	end
	if typeof(productKey) ~= "string" then
		return
	end
	local info = Products.DevProducts[productKey]
	if not info then
		return
	end

	-- Hard-block Skip Stage on Stage 50 to protect Summit leaderboard integrity
	if productKey == "SKIP_STAGE" and towerHooks then
		if towerHooks.GetCurrentStage(player) >= towerHooks.GetMaxStage() - 1 then
			Net.GetEvent("ToastNotification")
				:FireClient(player, "Skip Stage is disabled on the final Summit stage!", "Warn")
			return
		end
	end

	if productKey == "STARTER_PACK" then
		local profile = DataService.GetProfile(player)
		if profile and profile.StarterPackPurchased then
			Net.GetEvent("ToastNotification"):FireClient(player, "You already own the Starter Climb Pack!", "Info")
			return
		end
	end

	if info.ProductId <= 0 then
		if RunService:IsStudio() then
			-- Studio preview test mode so you can test every product before creating Creator Hub IDs
			grantDevProductEffect(player, productKey)
			Net.GetEvent("ToastNotification")
				:FireClient(player, `[Studio Test] Simulated {info.DisplayName} ({info.PriceRobux} R$)`, "Info")
		else
			Net.GetEvent("ToastNotification"):FireClient(player, "Product not configured yet.", "Warn")
		end
		return
	end

	MarketplaceService:PromptProductPurchase(player, info.ProductId)
end

local function onRequestBuyPass(player: Player, passKey: unknown)
	if not Net.CheckRateLimit(player, "BuyPass", 0.8) then
		return
	end
	if typeof(passKey) ~= "string" then
		return
	end
	local info = Products.GamePasses[passKey]
	if not info then
		return
	end
	if MonetizationService.OwnsPass(player, passKey) then
		Net.GetEvent("ToastNotification"):FireClient(player, `You already own {info.DisplayName}!`, "Info")
		return
	end

	if info.PassId <= 0 then
		if RunService:IsStudio() then
			local cache = passCache[player]
			if cache then
				cache[passKey] = true
			end
			player:SetAttribute(`Owns{passKey}`, true)
			if passKey == "GRAVITY_COIL" then
				player:SetAttribute("OwnsGravityCoil", true)
			elseif passKey == "CHECKPOINT_LOCK" then
				player:SetAttribute("OwnsCheckpointLock", true)
			elseif passKey == "VIP_CROWN" then
				player:SetAttribute("OwnsVipCrown", true)
			end
			if player.Character then
				applyCharacterPerks(player, player.Character)
			end
			Net.GetEvent("ToastNotification")
				:FireClient(player, `[Studio Test] Unlocked {info.DisplayName} ({info.PriceRobux} R$)`, "Success")
		end
		return
	end

	MarketplaceService:PromptGamePassPurchase(player, info.PassId)
end

local function onToggleCoil(player: Player)
	if not Net.CheckRateLimit(player, "ToggleCoil", 0.4) then
		return
	end
	if not MonetizationService.OwnsPass(player, "GRAVITY_COIL") then
		return
	end
	coilEnabled[player] = not coilEnabled[player]
	if player.Character then
		applyCharacterPerks(player, player.Character)
	end
	Net.GetEvent("ToastNotification")
		:FireClient(player, if coilEnabled[player] then "Gravity Coil ON" else "Gravity Coil OFF (Pure Skill)", "Info")
end

function MonetizationService.Init()
	MarketplaceService.ProcessReceipt = processReceipt

	MarketplaceService.PromptGamePassPurchaseFinished:Connect(
		function(player: Player, passId: number, purchased: boolean)
			if not purchased then
				return
			end
			local info = Products.GetGamePassById(passId)
			if not info then
				return
			end
			local cache = passCache[player]
			if cache then
				cache[info.Key] = true
			end
			if info.Key == "GRAVITY_COIL" then
				player:SetAttribute("OwnsGravityCoil", true)
			elseif info.Key == "CHECKPOINT_LOCK" then
				player:SetAttribute("OwnsCheckpointLock", true)
			elseif info.Key == "VIP_CROWN" then
				player:SetAttribute("OwnsVipCrown", true)
			end
			if player.Character then
				applyCharacterPerks(player, player.Character)
			end
			AnalyticsService.LogFunnelStep(player, "FirstPurchaseCompleted")
			Net.GetEvent("ToastNotification"):FireClient(player, `{info.DisplayName} unlocked permanently!`, "Success")
		end
	)

	Net.GetEvent("UseInstantSaveToken").OnServerEvent:Connect(onUseInstantSaveToken)
	Net.GetEvent("RequestBuyProduct").OnServerEvent:Connect(onRequestBuyProduct)
	Net.GetEvent("RequestBuyPass").OnServerEvent:Connect(onRequestBuyPass)
	Net.GetEvent("ToggleCoil").OnServerEvent:Connect(onToggleCoil)
end

function MonetizationService.Start()
	local function setupPlayer(player: Player)
		task.spawn(loadPlayerPasses, player)
		player.CharacterAdded:Connect(function(character: Model)
			task.defer(applyCharacterPerks, player, character)
		end)

		-- One-time Starter Climb Pack offer after 4 minutes of active play
		task.delay(240, function()
			if not player.Parent then
				return
			end
			local profile = DataService.GetProfile(player)
			if profile and not profile.StarterPackPurchased then
				Net.GetEvent("OfferStarterPack"):FireClient(player)
			end
		end)
	end

	Players.PlayerAdded:Connect(setupPlayer)
	Players.PlayerRemoving:Connect(function(player: Player)
		passCache[player] = nil
		coilEnabled[player] = nil
		lastSavePromptAt[player] = nil
	end)

	for _, player in ipairs(Players:GetPlayers()) do
		setupPlayer(player)
	end

	-- Tick server boosts every 1 second
	task.spawn(function()
		while true do
			task.wait(1)
			local now = os.clock()
			if lowGravityEndsAt > 0 or doubleCoinsEndsAt > 0 then
				if now >= lowGravityEndsAt then
					lowGravityEndsAt = 0
				end
				if now >= doubleCoinsEndsAt then
					doubleCoinsEndsAt = 0
				end
				broadcastBoosts()
			end
		end
	end)
end

return MonetizationService
