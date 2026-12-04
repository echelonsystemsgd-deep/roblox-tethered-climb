--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared.Config.GameConfig)
local Products = require(Shared.Config.Products)
local Net = require(Shared.Net)

local localPlayer = Players.LocalPlayer

local MonetizationUiController = {}

local saveOverlay: Frame? = nil
local saveProgressFill: Frame? = nil
local saveTitle: TextLabel? = nil
local primarySaveBtn: TextButton? = nil
local duoRescueBtn: TextButton? = nil
local boostBanner: TextLabel? = nil
local modalBackdrop: Frame? = nil
local shopModal: Frame? = nil
local modalScale: UIScale? = nil
local starterModal: Frame? = nil
local coilToggleBtn: TextButton? = nil

local currentSaveUseFreeToken = false
local saveDismissId = 0

local function styleBox(frame: GuiObject, borderColor: Color3, radius: number?, transparency: number?)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, radius or 6)
	corner.Parent = frame

	local stroke = Instance.new("UIStroke")
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Color = borderColor
	stroke.Transparency = transparency or 0.35
	stroke.Thickness = 1
	stroke.Parent = frame
	return stroke
end

local function addGradient(parent: GuiObject, topColor: Color3, bottomColor: Color3, rotation: number?)
	local grad = Instance.new("UIGradient")
	grad.Color = ColorSequence.new(topColor, bottomColor)
	grad.Rotation = rotation or 90
	grad.Parent = parent
end

local function wireHover(btn: TextButton, baseColor: Color3, hoverColor: Color3)
	btn.MouseEnter:Connect(function()
		TweenService:Create(btn, TweenInfo.new(0.14, Enum.EasingStyle.Quad), { BackgroundColor3 = hoverColor }):Play()
	end)
	btn.MouseLeave:Connect(function()
		TweenService:Create(btn, TweenInfo.new(0.14, Enum.EasingStyle.Quad), { BackgroundColor3 = baseColor }):Play()
	end)
end

local function getResponsiveBaseScale(): number
	local cam = Workspace.CurrentCamera
	if cam then
		local minDim = math.min(cam.ViewportSize.X, cam.ViewportSize.Y)
		if minDim < 620 then
			return math.clamp(minDim / 620, 0.68, 1)
		end
	end
	return 1
end

local function setModalOpen(open: boolean)
	if not (modalBackdrop and shopModal and modalScale) then
		return
	end
	if open then
		modalBackdrop.Visible = true
		shopModal.Visible = true
		local targetScale = getResponsiveBaseScale()
		modalScale.Scale = targetScale * 0.92
		TweenService:Create(
			modalScale,
			TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
			{ Scale = targetScale }
		):Play()
	else
		modalBackdrop.Visible = false
		shopModal.Visible = false
	end
end

local function createHeroVipCard(parent: Instance, onClick: () -> ())
	local vip = Products.GamePasses.VIP_CROWN
	local hero = Instance.new("Frame")
	hero.Name = "HeroVipCard"
	hero.Size = UDim2.new(1, 0, 0, 108)
	hero.BackgroundColor3 = Color3.fromRGB(36, 24, 58)
	hero.Parent = parent
	styleBox(hero, GameConfig.Colors.ChampagneGold, 8, 0.1)
	addGradient(hero, Color3.fromRGB(48, 32, 72), Color3.fromRGB(22, 14, 38), 25)

	-- Gold left accent bar
	local accentBar = Instance.new("Frame")
	accentBar.Size = UDim2.new(0, 4, 1, -20)
	accentBar.Position = UDim2.fromOffset(12, 10)
	accentBar.BackgroundColor3 = GameConfig.Colors.ChampagneGold
	accentBar.BorderSizePixel = 0
	accentBar.Parent = hero
	styleBox(accentBar, GameConfig.Colors.ChampagneGold, 2, 0)

	local badge = Instance.new("TextLabel")
	badge.Size = UDim2.fromOffset(146, 20)
	badge.Position = UDim2.fromOffset(26, 12)
	badge.BackgroundColor3 = GameConfig.Colors.ChampagneGold
	badge.Font = Enum.Font.GothamBold
	badge.TextColor3 = GameConfig.Colors.Obsidian
	badge.TextSize = 10
	badge.Text = "MOST POPULAR · PERMANENT"
	badge.Parent = hero
	styleBox(badge, GameConfig.Colors.ChampagneGold, 4, 0)

	local title = Instance.new("TextLabel")
	title.Size = UDim2.new(0.66, -26, 0, 26)
	title.Position = UDim2.fromOffset(26, 36)
	title.BackgroundTransparency = 1
	title.Font = Enum.Font.GothamBold
	title.TextColor3 = GameConfig.Colors.CrispWhite
	title.TextXAlignment = Enum.TextXAlignment.Left
	title.TextSize = 18
	title.Text = vip.DisplayName
	title.Parent = hero

	local desc = Instance.new("TextLabel")
	desc.Size = UDim2.new(0.68, -26, 0, 34)
	desc.Position = UDim2.fromOffset(26, 64)
	desc.BackgroundTransparency = 1
	desc.Font = Enum.Font.GothamMedium
	desc.TextColor3 = Color3.fromRGB(218, 204, 245)
	desc.TextXAlignment = Enum.TextXAlignment.Left
	desc.TextYAlignment = Enum.TextYAlignment.Top
	desc.TextWrapped = true
	desc.TextSize = 12
	desc.Text = vip.Description
	desc.Parent = hero

	local buyBtn = Instance.new("TextButton")
	buyBtn.AnchorPoint = Vector2.new(1, 0.5)
	buyBtn.Position = UDim2.new(1, -16, 0.5, 0)
	buyBtn.Size = UDim2.fromOffset(132, 44)
	buyBtn.BackgroundColor3 = GameConfig.Colors.ChampagneGold
	buyBtn.Font = Enum.Font.GothamBold
	buyBtn.TextColor3 = GameConfig.Colors.Obsidian
	buyBtn.TextSize = 15
	buyBtn.Text = `{vip.PriceRobux} R$`
	buyBtn.Parent = hero
	styleBox(buyBtn, Color3.fromRGB(255, 236, 170), 6, 0.1)
	wireHover(buyBtn, GameConfig.Colors.ChampagneGold, Color3.fromRGB(238, 202, 82))
	buyBtn.Activated:Connect(onClick)
end

local function createGridCard(
	parent: Instance,
	badgeText: string,
	title: string,
	subtitle: string,
	priceText: string,
	accent: Color3,
	onClick: () -> ()
)
	local card = Instance.new("Frame")
	card.BackgroundColor3 = Color3.fromRGB(22, 16, 38)
	card.Parent = parent
	local stroke = styleBox(card, accent, 8, 0.52)
	addGradient(card, Color3.fromRGB(28, 20, 48), Color3.fromRGB(16, 12, 28), 90)

	local tag = Instance.new("TextLabel")
	tag.Size = UDim2.new(1, -24, 0, 16)
	tag.Position = UDim2.fromOffset(12, 10)
	tag.BackgroundTransparency = 1
	tag.Font = Enum.Font.GothamBold
	tag.TextColor3 = accent
	tag.TextXAlignment = Enum.TextXAlignment.Left
	tag.TextSize = 10
	tag.Text = badgeText
	tag.Parent = card

	local nameLbl = Instance.new("TextLabel")
	nameLbl.Size = UDim2.new(1, -24, 0, 22)
	nameLbl.Position = UDim2.fromOffset(12, 26)
	nameLbl.BackgroundTransparency = 1
	nameLbl.Font = Enum.Font.GothamBold
	nameLbl.TextColor3 = GameConfig.Colors.CrispWhite
	nameLbl.TextXAlignment = Enum.TextXAlignment.Left
	nameLbl.TextSize = 14
	nameLbl.Text = title
	nameLbl.Parent = card

	local descLbl = Instance.new("TextLabel")
	descLbl.Size = UDim2.new(1, -24, 0, 34)
	descLbl.Position = UDim2.fromOffset(12, 50)
	descLbl.BackgroundTransparency = 1
	descLbl.Font = Enum.Font.GothamMedium
	descLbl.TextColor3 = Color3.fromRGB(190, 180, 214)
	descLbl.TextXAlignment = Enum.TextXAlignment.Left
	descLbl.TextYAlignment = Enum.TextYAlignment.Top
	descLbl.TextWrapped = true
	descLbl.TextSize = 11
	descLbl.Text = subtitle
	descLbl.Parent = card

	local buyBtn = Instance.new("TextButton")
	buyBtn.AnchorPoint = Vector2.new(0.5, 1)
	buyBtn.Position = UDim2.new(0.5, 0, 1, -12)
	buyBtn.Size = UDim2.new(1, -24, 0, 34)
	buyBtn.BackgroundColor3 = accent
	buyBtn.Font = Enum.Font.GothamBold
	buyBtn.TextColor3 = GameConfig.Colors.Obsidian
	buyBtn.TextSize = 13
	buyBtn.Text = priceText
	buyBtn.Parent = card
	styleBox(buyBtn, accent, 5, 0.15)

	local brighter = accent:Lerp(Color3.new(1, 1, 1), 0.18)
	wireHover(buyBtn, accent, brighter)

	card.MouseEnter:Connect(function()
		TweenService:Create(stroke, TweenInfo.new(0.15), { Transparency = 0.1 }):Play()
	end)
	card.MouseLeave:Connect(function()
		TweenService:Create(stroke, TweenInfo.new(0.15), { Transparency = 0.52 }):Play()
	end)

	buyBtn.Activated:Connect(onClick)
end

local function buildUi()
	local playerGui = localPlayer:WaitForChild("PlayerGui")
	local gui = Instance.new("ScreenGui")
	gui.Name = "TetheredMonetizationUi"
	gui.DisplayOrder = 25
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Parent = playerGui

	-- Global Active Server Boost Banner (below Telemetry Bar)
	local banner = Instance.new("TextLabel")
	banner.Name = "ServerBoostBanner"
	banner.AnchorPoint = Vector2.new(0.5, 0)
	banner.Position = UDim2.new(0.5, 0, 0, 74)
	banner.Size = UDim2.fromOffset(360, 26)
	banner.BackgroundColor3 = GameConfig.Colors.MidnightPurple
	banner.BackgroundTransparency = 0.14
	banner.Font = Enum.Font.GothamBold
	banner.TextColor3 = GameConfig.Colors.ChampagneGold
	banner.TextSize = 12
	banner.Text = ""
	banner.Visible = false
	banner.Parent = gui
	styleBox(banner, GameConfig.Colors.ChampagneGold, 5)
	boostBanner = banner

	-- Left-side compact Store / Boosts + Skip buttons
	local actionRow = Instance.new("Frame")
	actionRow.Name = "StoreQuickRail"
	actionRow.AnchorPoint = Vector2.new(0, 0.5)
	actionRow.Position = UDim2.new(0, 16, 0.5, 96)
	actionRow.Size = UDim2.fromOffset(232, 40)
	actionRow.BackgroundTransparency = 1
	actionRow.Parent = gui

	local storeBtn = Instance.new("TextButton")
	storeBtn.Size = UDim2.new(0.56, -4, 1, 0)
	storeBtn.BackgroundColor3 = GameConfig.Colors.Obsidian
	storeBtn.BackgroundTransparency = 0.12
	storeBtn.Font = Enum.Font.GothamBold
	storeBtn.TextColor3 = GameConfig.Colors.ChampagneGold
	storeBtn.TextSize = 13
	storeBtn.Text = "PASSES & BOOSTS"
	storeBtn.Parent = actionRow
	styleBox(storeBtn, GameConfig.Colors.ChampagneGold, 6)

	local skipBtn = Instance.new("TextButton")
	skipBtn.Position = UDim2.new(0.58, 0, 0, 0)
	skipBtn.Size = UDim2.new(0.42, 0, 1, 0)
	skipBtn.BackgroundColor3 = GameConfig.Colors.Obsidian
	skipBtn.BackgroundTransparency = 0.12
	skipBtn.Font = Enum.Font.GothamBold
	skipBtn.TextColor3 = GameConfig.Colors.SoftAmethyst
	skipBtn.TextSize = 12
	skipBtn.Text = "SKIP (49 R$)"
	skipBtn.Parent = actionRow
	styleBox(skipBtn, GameConfig.Colors.SoftAmethyst, 6)

	skipBtn.Activated:Connect(function()
		Net.GetEvent("RequestBuyProduct"):FireServer("SKIP_STAGE")
	end)

	-- Optional Gravity Coil toggle button (visible when owned, cleanly below Clans & Duels button)
	local coilBtn = Instance.new("TextButton")
	coilBtn.Name = "CoilToggleBtn"
	coilBtn.AnchorPoint = Vector2.new(0, 0.5)
	coilBtn.Position = UDim2.new(0, 16, 0.5, 230)
	coilBtn.Size = UDim2.fromOffset(232, 32)
	coilBtn.BackgroundColor3 = GameConfig.Colors.MidnightPurple
	coilBtn.Font = Enum.Font.GothamBold
	coilBtn.TextColor3 = GameConfig.Colors.SuccessMint
	coilBtn.TextSize = 12
	coilBtn.Text = "TOGGLE GRAVITY COIL"
	coilBtn.Visible = false
	coilBtn.Parent = gui
	styleBox(coilBtn, GameConfig.Colors.SuccessMint, 5)
	coilToggleBtn = coilBtn

	coilBtn.Activated:Connect(function()
		Net.GetEvent("ToggleCoil"):FireServer()
	end)

	-- 4-Second Mid-Fall INSTANT SAVE / DUO RESCUE Overlay
	local save = Instance.new("Frame")
	save.Name = "InstantSaveOverlay"
	save.AnchorPoint = Vector2.new(0.5, 0.5)
	save.Position = UDim2.new(0.5, 0, 0.72, 0)
	save.Size = UDim2.fromOffset(340, 126)
	save.BackgroundColor3 = GameConfig.Colors.Obsidian
	save.BackgroundTransparency = 0.05
	save.Visible = false
	save.Parent = gui
	styleBox(save, GameConfig.Colors.ChampagneGold, 8, 0.15)
	addGradient(save, Color3.fromRGB(22, 15, 38), Color3.fromRGB(10, 8, 18), 90)
	saveOverlay = save

	local sTitle = Instance.new("TextLabel")
	sTitle.Size = UDim2.new(1, -20, 0, 26)
	sTitle.Position = UDim2.fromOffset(10, 8)
	sTitle.BackgroundTransparency = 1
	sTitle.Font = Enum.Font.GothamBold
	sTitle.TextColor3 = GameConfig.Colors.ChampagneGold
	sTitle.TextSize = 15
	sTitle.Text = "FALLING! REWIND TO SAFETY?"
	sTitle.Parent = save
	saveTitle = sTitle

	local pBtn = Instance.new("TextButton")
	pBtn.Size = UDim2.new(1, -20, 0, 36)
	pBtn.Position = UDim2.fromOffset(10, 38)
	pBtn.BackgroundColor3 = GameConfig.Colors.ChampagneGold
	pBtn.Font = Enum.Font.GothamBold
	pBtn.TextColor3 = GameConfig.Colors.Obsidian
	pBtn.TextSize = 14
	pBtn.Text = "INSTANT SAVE (39 R$)"
	pBtn.Parent = save
	styleBox(pBtn, GameConfig.Colors.ChampagneGold, 5)
	primarySaveBtn = pBtn

	pBtn.Activated:Connect(function()
		save.Visible = false
		if currentSaveUseFreeToken then
			Net.GetEvent("UseInstantSaveToken"):FireServer(false)
		else
			Net.GetEvent("RequestBuyProduct"):FireServer("INSTANT_SAVE")
		end
	end)

	local dBtn = Instance.new("TextButton")
	dBtn.Size = UDim2.new(1, -20, 0, 28)
	dBtn.Position = UDim2.fromOffset(10, 80)
	dBtn.BackgroundColor3 = GameConfig.Colors.MidnightPurple
	dBtn.Font = Enum.Font.GothamBold
	dBtn.TextColor3 = GameConfig.Colors.SoftAmethyst
	dBtn.TextSize = 12
	dBtn.Text = "DUO RESCUE — SAVE BOTH (59 R$)"
	dBtn.Visible = false
	dBtn.Parent = save
	styleBox(dBtn, GameConfig.Colors.SoftAmethyst, 5)
	duoRescueBtn = dBtn

	dBtn.Activated:Connect(function()
		save.Visible = false
		if dBtn.Text:find("DUO RESCUE") then
			Net.GetEvent("RequestBuyProduct"):FireServer("DUO_RESCUE")
		elseif Products.DevProducts.SAVE_TOKEN_PACK_3.ProductId > 0 then
			Net.GetEvent("RequestBuyProduct"):FireServer("SAVE_TOKEN_PACK_3")
		end
	end)

	local timerBg = Instance.new("Frame")
	timerBg.AnchorPoint = Vector2.new(0, 1)
	timerBg.Position = UDim2.new(0, 0, 1, 0)
	timerBg.Size = UDim2.new(1, 0, 0, 4)
	timerBg.BackgroundColor3 = GameConfig.Colors.MidnightPurple
	timerBg.BorderSizePixel = 0
	timerBg.Parent = save

	local timerFill = Instance.new("Frame")
	timerFill.Size = UDim2.fromScale(1, 1)
	timerFill.BackgroundColor3 = GameConfig.Colors.ChampagneGold
	timerFill.BorderSizePixel = 0
	timerFill.Parent = timerBg
	saveProgressFill = timerFill

	-- Full-screen dark vignette backdrop for Passes & Boosts Storefront
	local backdrop = Instance.new("Frame")
	backdrop.Name = "StoreBackdrop"
	backdrop.Size = UDim2.fromScale(1, 1)
	backdrop.BackgroundColor3 = Color3.fromRGB(4, 3, 8)
	backdrop.BackgroundTransparency = 0.36
	backdrop.BorderSizePixel = 0
	backdrop.Visible = false
	backdrop.ZIndex = 20
	backdrop.Parent = gui
	modalBackdrop = backdrop

	-- AAA Dark-Luxury Bento Storefront Modal
	local modal = Instance.new("Frame")
	modal.Name = "MonetizationShopModal"
	modal.AnchorPoint = Vector2.new(0.5, 0.5)
	modal.Position = UDim2.fromScale(0.5, 0.5)
	modal.Size = UDim2.fromOffset(620, 500)
	modal.BackgroundColor3 = GameConfig.Colors.Obsidian
	modal.BackgroundTransparency = 0.02
	modal.Visible = false
	modal.ZIndex = 22
	modal.Parent = gui
	styleBox(modal, GameConfig.Colors.ChampagneGold, 10, 0.2)
	addGradient(modal, Color3.fromRGB(16, 11, 28), Color3.fromRGB(8, 6, 15), 115)
	shopModal = modal

	local sc = Instance.new("UIScale")
	sc.Scale = getResponsiveBaseScale()
	sc.Parent = modal
	modalScale = sc

	-- Header Bar
	local eyebrow = Instance.new("TextLabel")
	eyebrow.Size = UDim2.new(1, -80, 0, 14)
	eyebrow.Position = UDim2.fromOffset(22, 12)
	eyebrow.BackgroundTransparency = 1
	eyebrow.Font = Enum.Font.GothamBold
	eyebrow.TextColor3 = GameConfig.Colors.SoftAmethyst
	eyebrow.TextXAlignment = Enum.TextXAlignment.Left
	eyebrow.TextSize = 10
	eyebrow.Text = "MERCIAN WEALTH · TETHERED STOREFRONT"
	eyebrow.Parent = modal

	local header = Instance.new("TextLabel")
	header.Size = UDim2.new(1, -80, 0, 28)
	header.Position = UDim2.fromOffset(22, 26)
	header.BackgroundTransparency = 1
	header.Font = Enum.Font.GothamBold
	header.TextColor3 = GameConfig.Colors.ChampagneGold
	header.TextXAlignment = Enum.TextXAlignment.Left
	header.TextSize = 21
	header.Text = "PASSES & SERVER BOOSTS"
	header.Parent = modal

	local closeBtn = Instance.new("TextButton")
	closeBtn.AnchorPoint = Vector2.new(1, 0)
	closeBtn.Position = UDim2.new(1, -18, 0, 16)
	closeBtn.Size = UDim2.fromOffset(36, 36)
	closeBtn.BackgroundColor3 = GameConfig.Colors.MidnightPurple
	closeBtn.Font = Enum.Font.GothamBold
	closeBtn.TextColor3 = GameConfig.Colors.CrispWhite
	closeBtn.TextSize = 16
	closeBtn.Text = "X"
	closeBtn.Parent = modal
	styleBox(closeBtn, GameConfig.Colors.SoftAmethyst, 6, 0.35)
	wireHover(closeBtn, GameConfig.Colors.MidnightPurple, GameConfig.Colors.DangerRed)

	closeBtn.Activated:Connect(function()
		setModalOpen(false)
	end)

	storeBtn.Activated:Connect(function()
		setModalOpen(not modal.Visible)
	end)

	-- Gold Architectural Hairline Divider
	local divider = Instance.new("Frame")
	divider.Position = UDim2.fromOffset(22, 64)
	divider.Size = UDim2.new(1, -44, 0, 1)
	divider.BackgroundColor3 = GameConfig.Colors.ChampagneGold
	divider.BackgroundTransparency = 0.5
	divider.BorderSizePixel = 0
	divider.Parent = modal

	local scroll = Instance.new("ScrollingFrame")
	scroll.Position = UDim2.fromOffset(20, 74)
	scroll.Size = UDim2.new(1, -34, 1, -90)
	scroll.BackgroundTransparency = 1
	scroll.ScrollBarThickness = 4
	scroll.ScrollBarImageColor3 = GameConfig.Colors.ChampagneGold
	scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	scroll.CanvasSize = UDim2.new(0, 0, 0, 0)
	scroll.Parent = modal

	local pad = Instance.new("UIPadding")
	pad.PaddingRight = UDim.new(0, 10)
	pad.PaddingBottom = UDim.new(0, 12)
	pad.Parent = scroll

	local stack = Instance.new("UIListLayout")
	stack.Padding = UDim.new(0, 14)
	stack.Parent = scroll

	-- 1. Hero VIP Spotlight Card
	createHeroVipCard(scroll, function()
		Net.GetEvent("RequestBuyPass"):FireServer("VIP_CROWN")
	end)

	-- 2. 2-Column Architectural Bento Grid for Passes & Server Boosts
	local gridWrap = Instance.new("Frame")
	gridWrap.Size = UDim2.new(1, 0, 0, 0)
	gridWrap.AutomaticSize = Enum.AutomaticSize.Y
	gridWrap.BackgroundTransparency = 1
	gridWrap.Parent = scroll

	local grid = Instance.new("UIGridLayout")
	grid.CellSize = UDim2.new(0.5, -6, 0, 134)
	grid.CellPadding = UDim2.fromOffset(12, 12)
	grid.SortOrder = Enum.SortOrder.LayoutOrder
	grid.Parent = gridWrap

	local cardDefs = {
		{
			Kind = "Pass",
			Key = "CHECKPOINT_LOCK",
			Badge = "PERMANENT PASS",
			Accent = GameConfig.Colors.ChampagneGold,
		},
		{
			Kind = "Pass",
			Key = "GRAVITY_COIL",
			Badge = "PERMANENT PASS",
			Accent = GameConfig.Colors.ChampagneGold,
		},
		{
			Kind = "Product",
			Key = "SERVER_LOW_GRAVITY",
			Badge = "GLOBAL SERVER EVENT",
			Accent = GameConfig.Colors.SoftAmethyst,
		},
		{
			Kind = "Product",
			Key = "SERVER_DOUBLE_COINS",
			Badge = "GLOBAL SERVER EVENT",
			Accent = GameConfig.Colors.SoftAmethyst,
		},
		{
			Kind = "Product",
			Key = "HOST_TOURNAMENT",
			Badge = "LIVE COMPETITION",
			Accent = GameConfig.Colors.SuccessMint,
		},
		{
			Kind = "Product",
			Key = "SKIP_STAGE",
			Badge = "INSTANT ADVANCE",
			Accent = GameConfig.Colors.ChampagneGold,
		},
		{
			Kind = "Product",
			Key = "MYTHIC_TETHER_BUNDLE",
			Badge = "MYTHIC BUNDLE",
			Accent = GameConfig.Colors.ChampagneGold,
		},
		{
			Kind = "Product",
			Key = "COINS_500",
			Badge = "COIN PACK",
			Accent = GameConfig.Colors.ChampagneGold,
		},
		{
			Kind = "Product",
			Key = "COINS_1500",
			Badge = "COIN PACK",
			Accent = GameConfig.Colors.ChampagneGold,
		},
		{
			Kind = "Product",
			Key = "COINS_5000",
			Badge = "POPULAR COIN VAULT",
			Accent = GameConfig.Colors.ChampagneGold,
		},
		{
			Kind = "Product",
			Key = "COINS_15000",
			Badge = "BEST VALUE HOARD",
			Accent = GameConfig.Colors.ChampagneGold,
		},
	}

	for _, entry in ipairs(cardDefs) do
		if entry.Kind == "Pass" then
			local pass = Products.GamePasses[entry.Key]
			if pass then
				createGridCard(
					gridWrap,
					entry.Badge,
					pass.DisplayName,
					pass.Description,
					`{pass.PriceRobux} R$`,
					entry.Accent,
					function()
						Net.GetEvent("RequestBuyPass"):FireServer(pass.Key)
					end
				)
			end
		else
			local prod = Products.DevProducts[entry.Key]
			if prod then
				createGridCard(
					gridWrap,
					entry.Badge,
					prod.DisplayName,
					prod.Description,
					`{prod.PriceRobux} R$`,
					entry.Accent,
					function()
						Net.GetEvent("RequestBuyProduct"):FireServer(prod.Key)
					end
				)
			end
		end
	end

	-- One-Time Starter Climb Pack Offer Card
	local starter = Instance.new("Frame")
	starter.Name = "StarterPackModal"
	starter.AnchorPoint = Vector2.new(0.5, 0.5)
	starter.Position = UDim2.fromScale(0.5, 0.5)
	starter.Size = UDim2.fromOffset(390, 196)
	starter.BackgroundColor3 = GameConfig.Colors.Obsidian
	starter.BackgroundTransparency = 0.02
	starter.Visible = false
	starter.ZIndex = 24
	starter.Parent = gui
	styleBox(starter, GameConfig.Colors.ChampagneGold, 10, 0.15)
	addGradient(starter, Color3.fromRGB(36, 24, 58), Color3.fromRGB(10, 8, 18), 90)
	starterModal = starter

	local stHeader = Instance.new("TextLabel")
	stHeader.Size = UDim2.new(1, -24, 0, 32)
	stHeader.Position = UDim2.fromOffset(12, 14)
	stHeader.BackgroundTransparency = 1
	stHeader.Font = Enum.Font.GothamBold
	stHeader.TextColor3 = GameConfig.Colors.ChampagneGold
	stHeader.TextSize = 18
	stHeader.Text = "STARTER CLIMB PACK · ONE-TIME OFFER"
	stHeader.Parent = starter

	local stDesc = Instance.new("TextLabel")
	stDesc.Size = UDim2.new(1, -32, 0, 62)
	stDesc.Position = UDim2.fromOffset(16, 52)
	stDesc.BackgroundTransparency = 1
	stDesc.Font = Enum.Font.GothamMedium
	stDesc.TextColor3 = GameConfig.Colors.CrispWhite
	stDesc.TextWrapped = true
	stDesc.TextSize = 13
	stDesc.Text = Products.DevProducts.STARTER_PACK.Description
	stDesc.Parent = starter

	local stBuy = Instance.new("TextButton")
	stBuy.Size = UDim2.new(0.58, 0, 0, 40)
	stBuy.Position = UDim2.fromOffset(16, 136)
	stBuy.BackgroundColor3 = GameConfig.Colors.ChampagneGold
	stBuy.Font = Enum.Font.GothamBold
	stBuy.TextColor3 = GameConfig.Colors.Obsidian
	stBuy.TextSize = 14
	stBuy.Text = "UNLOCK (79 R$)"
	stBuy.Parent = starter
	styleBox(stBuy, GameConfig.Colors.ChampagneGold, 6)
	wireHover(stBuy, GameConfig.Colors.ChampagneGold, Color3.fromRGB(238, 202, 82))

	stBuy.Activated:Connect(function()
		starter.Visible = false
		Net.GetEvent("RequestBuyProduct"):FireServer("STARTER_PACK")
	end)

	local stDismiss = Instance.new("TextButton")
	stDismiss.Size = UDim2.new(0.32, 0, 0, 40)
	stDismiss.Position = UDim2.new(0.65, 0, 0, 136)
	stDismiss.BackgroundColor3 = GameConfig.Colors.MidnightPurple
	stDismiss.Font = Enum.Font.GothamBold
	stDismiss.TextColor3 = GameConfig.Colors.CrispWhite
	stDismiss.TextSize = 13
	stDismiss.Text = "LATER"
	stDismiss.Parent = starter
	styleBox(stDismiss, GameConfig.Colors.SoftAmethyst, 6)

	stDismiss.Activated:Connect(function()
		starter.Visible = false
	end)
end

function MonetizationUiController.Init()
	buildUi()
end

function MonetizationUiController.Start()
	local function refreshPassButtons()
		if coilToggleBtn then
			coilToggleBtn.Visible = localPlayer:GetAttribute("OwnsGravityCoil") == true
		end
	end

	localPlayer:GetAttributeChangedSignal("OwnsGravityCoil"):Connect(refreshPassButtons)
	refreshPassButtons()

	Net.GetEvent("ShowInstantSavePrompt").OnClientEvent:Connect(function(payload: {
		FreeTokens: number,
		Meters: number,
		ShowDuoRescue: boolean,
		PartnerName: string?,
	})
		if not (saveOverlay and saveProgressFill and saveTitle and primarySaveBtn and duoRescueBtn) then
			return
		end

		saveDismissId += 1
		local thisId = saveDismissId

		currentSaveUseFreeToken = payload.FreeTokens > 0
		saveTitle.Text = `FALLING AT {payload.Meters}m! REWIND TO SAFETY?`

		if currentSaveUseFreeToken then
			primarySaveBtn.Text = `USE FREE SAVE TOKEN ({payload.FreeTokens} LEFT)`
		else
			primarySaveBtn.Text = `INSTANT SAVE ({Products.DevProducts.INSTANT_SAVE.PriceRobux} R$)`
		end

		if payload.ShowDuoRescue then
			duoRescueBtn.Text = `DUO RESCUE — SAVE BOTH ({Products.DevProducts.DUO_RESCUE.PriceRobux} R$)`
			duoRescueBtn.Visible = true
		elseif not currentSaveUseFreeToken and Products.DevProducts.SAVE_TOKEN_PACK_3.ProductId > 0 then
			duoRescueBtn.Text = `BUY 3x SAVE TOKENS ({Products.DevProducts.SAVE_TOKEN_PACK_3.PriceRobux} R$)`
			duoRescueBtn.Visible = true
		else
			duoRescueBtn.Visible = false
		end
		saveOverlay.Size = if duoRescueBtn.Visible then UDim2.fromOffset(340, 126) else UDim2.fromOffset(340, 92)
		saveOverlay.Visible = true

		saveProgressFill.Size = UDim2.fromScale(1, 1)
		TweenService
			:Create(saveProgressFill, TweenInfo.new(4.0, Enum.EasingStyle.Linear), { Size = UDim2.fromScale(0, 1) })
			:Play()

		task.delay(4.0, function()
			if saveDismissId == thisId and saveOverlay then
				saveOverlay.Visible = false
			end
		end)
	end)

	Net.GetEvent("ServerBoostUpdated").OnClientEvent:Connect(function(data: {
		LowGravitySeconds: number,
		DoubleCoinsSeconds: number,
	})
		if not boostBanner then
			return
		end
		local parts: { string } = {}
		if data.LowGravitySeconds > 0 then
			table.insert(parts, `LOW GRAVITY {data.LowGravitySeconds}s`)
		end
		if data.DoubleCoinsSeconds > 0 then
			table.insert(parts, `2x COINS {data.DoubleCoinsSeconds}s`)
		end
		if #parts > 0 then
			boostBanner.Text = table.concat(parts, "   ·   ")
			boostBanner.Visible = true
		else
			boostBanner.Visible = false
		end
	end)

	Net.GetEvent("OfferStarterPack").OnClientEvent:Connect(function()
		if starterModal and (not shopModal or not shopModal.Visible) then
			starterModal.Visible = true
		end
	end)
end

return MonetizationUiController
