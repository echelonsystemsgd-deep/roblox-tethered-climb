--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared.Config.GameConfig)
local Net = require(Shared.Net)

local localPlayer = Players.LocalPlayer

local ZONE_LORE = {
	[1] = "THE OBSIDIAN FOUNDRY · Forge your footing. Every legend begins at 0m.",
	[2] = "AMETHYST SPIRES · The wind rises. Trust your jumps — and your partner.",
	[3] = "MIDNIGHT WINDWAY · Crosswinds and pendulums separate climbers from survivors.",
	[4] = "VIOLET STRATOSPHERE · Thin air, slick ice, and synchronized conduits.",
	[5] = "CHAMPAGNE GOLD SUMMIT · 500m above the abyss. Claim the Sovereign Crown.",
}

local WARDEN_PAGES = {
	{
		Title = "I · THE LEGEND OF THE 500m CROWN",
		Body = "Five hundred meters above the Obsidian Foundry sits the Champagne Gold Sovereign Crown. Across five shifting altitude zones, the spire tests precision, nerve, and trust. Conquer all 50 stages to carve your name permanently into the Global Hall of Fame.",
	},
	{
		Title = "II · THE ELASTIC TETHER & ANCHOR CATCH",
		Body = "Click any climber — or press FIND PARTNER — to bind yourselves with an elastic energy tether. Linking with a Roblox Friend grants +25% Coins and the Duo Crown. When your partner slips over the abyss, hold [E] (or ANCHOR on Mobile) to lock your boots and catch them mid-air. Miss the catch, and momentum yanks both of you down together.",
	},
	{
		Title = "III · PRESTIGE, SKINS & CREATOR CODES",
		Body = "Earn Coins from every stage, Daily Login Streaks, and Timed Playtime Chests to unlock luminous Trails, Rope Skins, and Auras. Redeem code MERCIAN for +250 free Coins, and once you conquer 500m, Ascend Prestige for a permanent +15% Coin multiplier.",
	},
}

local StoryAndCinematicsController = {}

local bannerFrame: Frame? = nil
local bannerTitle: TextLabel? = nil
local bannerSub: TextLabel? = nil
local stagePopup: TextLabel? = nil
local wardenModal: Frame? = nil
local wardenPageTitle: TextLabel? = nil
local wardenPageBody: TextLabel? = nil
local wardenPageNum: TextLabel? = nil

local lastAnnouncedZone = 0
local currentWardenPage = 1
local bannerToken = 0

local function styleBox(frame: GuiObject, borderColor: Color3, radius: number?)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, radius or 6)
	corner.Parent = frame

	local stroke = Instance.new("UIStroke")
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Color = borderColor
	stroke.Transparency = 0.25
	stroke.Thickness = 1
	stroke.Parent = frame
end

local function showCinematicBanner(titleText: string, subText: string, duration: number?)
	if not (bannerFrame and bannerTitle and bannerSub) then
		return
	end
	bannerToken += 1
	local myToken = bannerToken

	bannerTitle.Text = titleText
	bannerSub.Text = subText
	bannerFrame.Visible = true
	bannerFrame.BackgroundTransparency = 1
	bannerTitle.TextTransparency = 1
	bannerSub.TextTransparency = 1

	TweenService:Create(bannerFrame, TweenInfo.new(0.45, Enum.EasingStyle.Quart), { BackgroundTransparency = 0.16 })
		:Play()
	TweenService:Create(bannerTitle, TweenInfo.new(0.45, Enum.EasingStyle.Quart), { TextTransparency = 0 }):Play()
	TweenService:Create(bannerSub, TweenInfo.new(0.55, Enum.EasingStyle.Quart), { TextTransparency = 0 }):Play()

	task.delay(duration or 3.4, function()
		if bannerToken ~= myToken or not bannerFrame then
			return
		end
		local out =
			TweenService:Create(bannerFrame, TweenInfo.new(0.5, Enum.EasingStyle.Quad), { BackgroundTransparency = 1 })
		TweenService:Create(bannerTitle, TweenInfo.new(0.45), { TextTransparency = 1 }):Play()
		TweenService:Create(bannerSub, TweenInfo.new(0.45), { TextTransparency = 1 }):Play()
		out:Play()
		out.Completed:Connect(function()
			if bannerToken == myToken and bannerFrame then
				bannerFrame.Visible = false
			end
		end)
	end)
end

local function showStageClearPopup(stageNum: number, coinsEarned: number, title: string)
	if not stagePopup then
		return
	end
	local rewardText = if coinsEarned > 0 then `  ·  +{coinsEarned} COINS` else ""
	stagePopup.Text = `STAGE {stageNum} CLEARED — {string.upper(title)}{rewardText}`
	stagePopup.Visible = true
	stagePopup.Position = UDim2.new(0.5, 0, 0.24, 12)
	stagePopup.TextTransparency = 1
	stagePopup.BackgroundTransparency = 1

	TweenService:Create(stagePopup, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
		Position = UDim2.new(0.5, 0, 0.24, 0),
		TextTransparency = 0,
		BackgroundTransparency = 0.12,
	}):Play()

	task.delay(2.3, function()
		if not stagePopup then
			return
		end
		local fadeOut = TweenService:Create(stagePopup, TweenInfo.new(0.35), {
			TextTransparency = 1,
			BackgroundTransparency = 1,
		})
		fadeOut:Play()
		fadeOut.Completed:Connect(function()
			if stagePopup and stagePopup.BackgroundTransparency >= 0.95 then
				stagePopup.Visible = false
			end
		end)
	end)
end

local function renderWardenPage()
	local page = WARDEN_PAGES[currentWardenPage]
	if not (page and wardenPageTitle and wardenPageBody and wardenPageNum) then
		return
	end
	wardenPageTitle.Text = page.Title
	wardenPageBody.Text = page.Body
	wardenPageNum.Text = `CHAPTER {currentWardenPage} / {#WARDEN_PAGES}`
end

local function buildUi()
	local playerGui = localPlayer:WaitForChild("PlayerGui")
	local gui = Instance.new("ScreenGui")
	gui.Name = "TetheredCinematicsUi"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Parent = playerGui

	-- Cinematic Full-Width Zone & Intro Title Banner (non-blocking)
	local banner = Instance.new("Frame")
	banner.Name = "CinematicBanner"
	banner.AnchorPoint = Vector2.new(0.5, 0)
	banner.Position = UDim2.new(0.5, 0, 0.13, 0)
	banner.Size = UDim2.new(0.62, 0, 0, 74)
	banner.BackgroundColor3 = GameConfig.Colors.Obsidian
	banner.BackgroundTransparency = 1
	banner.Visible = false
	banner.Parent = gui
	styleBox(banner, GameConfig.Colors.ChampagneGold, 8)
	bannerFrame = banner

	local bTitle = Instance.new("TextLabel")
	bTitle.Size = UDim2.new(1, -24, 0, 34)
	bTitle.Position = UDim2.fromOffset(12, 8)
	bTitle.BackgroundTransparency = 1
	bTitle.Font = Enum.Font.GothamBold
	bTitle.TextColor3 = GameConfig.Colors.ChampagneGold
	bTitle.TextSize = 24
	bTitle.Text = "TETHERED"
	bTitle.Parent = banner
	bannerTitle = bTitle

	local bSub = Instance.new("TextLabel")
	bSub.Size = UDim2.new(1, -24, 0, 22)
	bSub.Position = UDim2.fromOffset(12, 44)
	bSub.BackgroundTransparency = 1
	bSub.Font = Enum.Font.GothamMedium
	bSub.TextColor3 = GameConfig.Colors.CrispWhite
	bSub.TextSize = 13
	bSub.Text = ""
	bSub.Parent = banner
	bannerSub = bSub

	-- Crisp Stage Clear + Coins Popup
	local popup = Instance.new("TextLabel")
	popup.Name = "StageClearPopup"
	popup.AnchorPoint = Vector2.new(0.5, 0.5)
	popup.Position = UDim2.new(0.5, 0, 0.24, 0)
	popup.Size = UDim2.fromOffset(380, 36)
	popup.BackgroundColor3 = GameConfig.Colors.MidnightPurple
	popup.BackgroundTransparency = 1
	popup.Font = Enum.Font.GothamBold
	popup.TextColor3 = GameConfig.Colors.ChampagneGold
	popup.TextSize = 14
	popup.Text = ""
	popup.Visible = false
	popup.Parent = gui
	styleBox(popup, GameConfig.Colors.ChampagneGold, 6)
	stagePopup = popup

	-- Interactive Warden Story / Lore Dialogue Modal
	local modal = Instance.new("Frame")
	modal.Name = "WardenStoryModal"
	modal.AnchorPoint = Vector2.new(0.5, 0.5)
	modal.Position = UDim2.fromScale(0.5, 0.5)
	modal.Size = UDim2.fromOffset(520, 290)
	modal.BackgroundColor3 = GameConfig.Colors.Obsidian
	modal.BackgroundTransparency = 0.03
	modal.Visible = false
	modal.ZIndex = 25
	modal.Parent = gui
	styleBox(modal, GameConfig.Colors.ChampagneGold, 10)
	wardenModal = modal

	local eyebrow = Instance.new("TextLabel")
	eyebrow.Size = UDim2.new(1, -60, 0, 16)
	eyebrow.Position = UDim2.fromOffset(22, 14)
	eyebrow.BackgroundTransparency = 1
	eyebrow.Font = Enum.Font.GothamBold
	eyebrow.TextColor3 = GameConfig.Colors.SoftAmethyst
	eyebrow.TextXAlignment = Enum.TextXAlignment.Left
	eyebrow.TextSize = 11
	eyebrow.Text = "THE WARDEN OF THE SPIRE"
	eyebrow.Parent = modal

	local wTitle = Instance.new("TextLabel")
	wTitle.Size = UDim2.new(1, -72, 0, 28)
	wTitle.Position = UDim2.fromOffset(22, 32)
	wTitle.BackgroundTransparency = 1
	wTitle.Font = Enum.Font.GothamBold
	wTitle.TextColor3 = GameConfig.Colors.ChampagneGold
	wTitle.TextXAlignment = Enum.TextXAlignment.Left
	wTitle.TextSize = 18
	wTitle.Text = ""
	wTitle.Parent = modal
	wardenPageTitle = wTitle

	local closeBtn = Instance.new("TextButton")
	closeBtn.AnchorPoint = Vector2.new(1, 0)
	closeBtn.Position = UDim2.new(1, -16, 0, 16)
	closeBtn.Size = UDim2.fromOffset(34, 34)
	closeBtn.BackgroundColor3 = GameConfig.Colors.MidnightPurple
	closeBtn.Font = Enum.Font.GothamBold
	closeBtn.TextColor3 = GameConfig.Colors.CrispWhite
	closeBtn.TextSize = 15
	closeBtn.Text = "X"
	closeBtn.Parent = modal
	styleBox(closeBtn, GameConfig.Colors.SoftAmethyst, 6)
	closeBtn.Activated:Connect(function()
		modal.Visible = false
	end)

	local wBody = Instance.new("TextLabel")
	wBody.Size = UDim2.new(1, -44, 0, 140)
	wBody.Position = UDim2.fromOffset(22, 74)
	wBody.BackgroundTransparency = 1
	wBody.Font = Enum.Font.GothamMedium
	wBody.TextColor3 = GameConfig.Colors.CrispWhite
	wBody.TextXAlignment = Enum.TextXAlignment.Left
	wBody.TextYAlignment = Enum.TextYAlignment.Top
	wBody.TextWrapped = true
	wBody.TextSize = 14
	wBody.Text = ""
	wBody.Parent = modal
	wardenPageBody = wBody

	local pageNum = Instance.new("TextLabel")
	pageNum.AnchorPoint = Vector2.new(0, 1)
	pageNum.Position = UDim2.new(0, 22, 1, -22)
	pageNum.Size = UDim2.fromOffset(140, 28)
	pageNum.BackgroundTransparency = 1
	pageNum.Font = Enum.Font.GothamBold
	pageNum.TextColor3 = GameConfig.Colors.SoftAmethyst
	pageNum.TextXAlignment = Enum.TextXAlignment.Left
	pageNum.TextSize = 12
	pageNum.Text = "CHAPTER 1 / 3"
	pageNum.Parent = modal
	wardenPageNum = pageNum

	local nextBtn = Instance.new("TextButton")
	nextBtn.AnchorPoint = Vector2.new(1, 1)
	nextBtn.Position = UDim2.new(1, -22, 1, -18)
	nextBtn.Size = UDim2.fromOffset(136, 36)
	nextBtn.BackgroundColor3 = GameConfig.Colors.ChampagneGold
	nextBtn.Font = Enum.Font.GothamBold
	nextBtn.TextColor3 = GameConfig.Colors.Obsidian
	nextBtn.TextSize = 13
	nextBtn.Text = "NEXT CHAPTER"
	nextBtn.Parent = modal
	styleBox(nextBtn, GameConfig.Colors.ChampagneGold, 6)
	nextBtn.Activated:Connect(function()
		if currentWardenPage < #WARDEN_PAGES then
			currentWardenPage += 1
			renderWardenPage()
		else
			modal.Visible = false
			currentWardenPage = 1
		end
	end)

	renderWardenPage()
end

function StoryAndCinematicsController.Init()
	buildUi()
end

function StoryAndCinematicsController.Start()
	-- Show interactive Welcome Story & Controls Card cleanly after load settles (never missed!)
	task.delay(1.8, function()
		lastAnnouncedZone = 1
		showCinematicBanner(
			"TETHERED",
			"500m TO THE SOVEREIGN CROWN · [SHIFT] LOCK · [E] ANCHOR · CLICK NPCs FOR LORE",
			5.5
		)
	end)

	Net.GetEvent("OpenWardenStory").OnClientEvent:Connect(function()
		currentWardenPage = 1
		renderWardenPage()
		if wardenModal then
			wardenModal.Visible = true
		end
	end)

	Net.GetEvent("PlayJuiceEvent").OnClientEvent
		:Connect(function(eventKind: string, arg1: unknown, arg2: unknown, arg3: unknown)
			if eventKind == "Checkpoint" and typeof(arg1) == "number" then
				local coins = if typeof(arg2) == "number" then arg2 else 0
				local title = if typeof(arg3) == "string" then arg3 else "Checkpoint"
				showStageClearPopup(arg1, coins, title)
			end
		end)

	-- Zone Arrival Story Banner detector
	RunService.Heartbeat:Connect(function()
		local character = localPlayer.Character
		local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
		if not (root and root:IsA("BasePart")) then
			return
		end
		local meters = GameConfig.StudsToMeters(root.Position.Y)
		local zone = GameConfig.GetZoneForMeters(meters)
		if zone.Id > lastAnnouncedZone then
			lastAnnouncedZone = zone.Id
			showCinematicBanner(`ZONE {zone.Id} · {zone.Name}`, ZONE_LORE[zone.Id] or "", 3.5)
		end
	end)
end

return StoryAndCinematicsController
