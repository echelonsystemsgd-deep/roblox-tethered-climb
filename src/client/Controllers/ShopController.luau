--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared.Config.GameConfig)
local Cosmetics = require(Shared.Config.Cosmetics)
local Net = require(Shared.Net)

local localPlayer = Players.LocalPlayer

type RetentionSnapshot = {
	Coins: number,
	Prestige: number,
	Summits: number,
	OwnedCosmetics: { [string]: boolean },
	Equipped: { Trail: string?, RopeSkin: string?, Aura: string?, Gear: string?, Title: string? },
	DailyStreakCount: number,
	CanClaimDaily: boolean,
	SessionSeconds: number,
	ClaimedChests: { [string]: boolean },
}

local ShopController = {}

local backdropFrame: Frame? = nil
local shopModal: Frame? = nil
local modalScale: UIScale? = nil
local contentScroll: ScrollingFrame? = nil
local notifyDot: Frame? = nil
local coinBalanceLabel: TextLabel? = nil
local currentTab: string = "Cosmetics"
local latestState: RetentionSnapshot? = nil
local syncedAtClock = os.clock()
local chestButtons: { [string]: TextButton } = {}
local dailyClaimBtn: TextButton? = nil

local function formatMMSS(totalSeconds: number): string
	local secs = math.max(0, math.ceil(totalSeconds))
	local m = math.floor(secs / 60)
	local s = secs % 60
	return string.format("%02d:%02d", m, s)
end

local function formatHHMMSS(totalSeconds: number): string
	local secs = math.max(0, math.ceil(totalSeconds))
	local h = math.floor(secs / 3600)
	local m = math.floor((secs % 3600) / 60)
	local s = secs % 60
	return string.format("%02d:%02d:%02d", h, m, s)
end

local function getLiveSessionSeconds(): number
	local base = if latestState then latestState.SessionSeconds else 0
	return base + math.max(0, os.clock() - syncedAtClock)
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

local function setModalOpen(open: boolean)
	if not (backdropFrame and shopModal and modalScale) then
		return
	end
	if open then
		backdropFrame.Visible = true
		shopModal.Visible = true
		local target = getResponsiveBaseScale()
		modalScale.Scale = target * 0.92
		TweenService
			:Create(
				modalScale,
				TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
				{ Scale = target }
			)
			:Play()
	else
		backdropFrame.Visible = false
		shopModal.Visible = false
	end
end

local function clearContent()
	if not contentScroll then
		return
	end
	for _, child in ipairs(contentScroll:GetChildren()) do
		if not child:IsA("UIListLayout") and not child:IsA("UIPadding") then
			child:Destroy()
		end
	end
end

local function updateLiveTimers()
	local state = latestState
	local elapsed = getLiveSessionSeconds()
	local anyReady = state ~= nil and state.CanClaimDaily

	if coinBalanceLabel and state then
		coinBalanceLabel.Text = `{state.Coins} COINS`
	end

	for _, chest in ipairs(Cosmetics.PlaytimeChests) do
		local claimed = state ~= nil and state.ClaimedChests[chest.Id] == true
		local remaining = chest.RequiredSeconds - elapsed
		if not claimed and remaining <= 0 then
			anyReady = true
		end

		local btn = chestButtons[chest.Id]
		if btn and btn.Parent then
			if claimed then
				btn.BackgroundColor3 = GameConfig.Colors.SlateDark
				btn.TextColor3 = GameConfig.Colors.CrispWhite
				btn.Text = "CLAIMED"
			elseif remaining <= 0 then
				btn.BackgroundColor3 = GameConfig.Colors.ChampagneGold
				btn.TextColor3 = GameConfig.Colors.Obsidian
				btn.Text = "CLAIM NOW!"
			else
				btn.BackgroundColor3 = GameConfig.Colors.MidnightPurple
				btn.TextColor3 = GameConfig.Colors.SoftAmethyst
				btn.Text = formatMMSS(remaining)
			end
		end
	end

	if dailyClaimBtn and dailyClaimBtn.Parent then
		local canDaily = state == nil or state.CanClaimDaily
		if canDaily then
			dailyClaimBtn.BackgroundColor3 = GameConfig.Colors.ChampagneGold
			dailyClaimBtn.TextColor3 = GameConfig.Colors.Obsidian
			dailyClaimBtn.Text = "CLAIM DAILY"
		else
			local secsUntilMidnight = 86400 - (os.time() % 86400)
			dailyClaimBtn.BackgroundColor3 = GameConfig.Colors.SlateDark
			dailyClaimBtn.TextColor3 = GameConfig.Colors.SoftAmethyst
			dailyClaimBtn.Text = formatHHMMSS(secsUntilMidnight)
		end
	end

	if notifyDot then
		notifyDot.Visible = anyReady
	end
end

local function renderCosmeticsTab()
	if not contentScroll then
		return
	end
	clearContent()

	local gridWrap = Instance.new("Frame")
	gridWrap.Size = UDim2.new(1, 0, 0, 0)
	gridWrap.AutomaticSize = Enum.AutomaticSize.Y
	gridWrap.BackgroundTransparency = 1
	gridWrap.Parent = contentScroll

	local grid = Instance.new("UIGridLayout")
	grid.CellSize = UDim2.new(0.5, -6, 0, 124)
	grid.CellPadding = UDim2.fromOffset(12, 12)
	grid.SortOrder = Enum.SortOrder.LayoutOrder
	grid.Parent = gridWrap

	local state = latestState
	for _, item in ipairs(Cosmetics.Items) do
		local owned = state ~= nil and state.OwnedCosmetics[item.Id] == true
		local equipped = state ~= nil
			and (
				(item.Category == "Trail" and state.Equipped.Trail == item.Id)
				or (item.Category == "RopeSkin" and state.Equipped.RopeSkin == item.Id)
				or (item.Category == "Aura" and state.Equipped.Aura == item.Id)
				or (item.Category == "Gear" and state.Equipped.Gear == item.Id)
				or (item.Category == "Title" and state.Equipped.Title == item.Id)
			)

		local card = Instance.new("Frame")
		card.BackgroundColor3 = Color3.fromRGB(22, 16, 38)
		card.Parent = gridWrap
		local stroke = styleBox(card, item.PrimaryColor, 8, if equipped then 0.05 else 0.5)
		addGradient(card, Color3.fromRGB(30, 22, 50), Color3.fromRGB(14, 10, 24), 90)

		-- Luminous dual-color swatch ribbon at top
		local swatch = Instance.new("Frame")
		swatch.Size = UDim2.new(1, -24, 0, 5)
		swatch.Position = UDim2.fromOffset(12, 10)
		swatch.BackgroundColor3 = Color3.new(1, 1, 1)
		swatch.BorderSizePixel = 0
		swatch.Parent = card
		styleBox(swatch, item.PrimaryColor, 3, 0.2)
		addGradient(swatch, item.PrimaryColor, item.SecondaryColor, 0)

		local tag = Instance.new("TextLabel")
		tag.Size = UDim2.new(1, -24, 0, 14)
		tag.Position = UDim2.fromOffset(12, 20)
		tag.BackgroundTransparency = 1
		tag.Font = Enum.Font.GothamBold
		tag.TextColor3 = item.PrimaryColor
		tag.TextXAlignment = Enum.TextXAlignment.Left
		tag.TextSize = 10
		tag.Text = string.upper(item.Category)
		tag.Parent = card

		local title = Instance.new("TextLabel")
		title.Size = UDim2.new(1, -24, 0, 20)
		title.Position = UDim2.fromOffset(12, 34)
		title.BackgroundTransparency = 1
		title.Font = Enum.Font.GothamBold
		title.TextColor3 = GameConfig.Colors.CrispWhite
		title.TextXAlignment = Enum.TextXAlignment.Left
		title.TextSize = 14
		title.Text = item.Name
		title.Parent = card

		local desc = Instance.new("TextLabel")
		desc.Size = UDim2.new(1, -24, 0, 26)
		desc.Position = UDim2.fromOffset(12, 54)
		desc.BackgroundTransparency = 1
		desc.Font = Enum.Font.GothamMedium
		desc.TextColor3 = Color3.fromRGB(190, 180, 214)
		desc.TextXAlignment = Enum.TextXAlignment.Left
		desc.TextYAlignment = Enum.TextYAlignment.Top
		desc.TextWrapped = true
		desc.TextSize = 11
		desc.Text = item.Description
		desc.Parent = card

		local btn = Instance.new("TextButton")
		btn.AnchorPoint = Vector2.new(0.5, 1)
		btn.Position = UDim2.new(0.5, 0, 1, -10)
		btn.Size = UDim2.new(1, -24, 0, 30)
		btn.Font = Enum.Font.GothamBold
		btn.TextSize = 12
		local baseBg = GameConfig.Colors.ChampagneGold
		if equipped then
			baseBg = GameConfig.Colors.SuccessMint
			btn.TextColor3 = GameConfig.Colors.Obsidian
			btn.Text = "EQUIPPED"
		elseif owned then
			baseBg = GameConfig.Colors.SoftAmethyst
			btn.TextColor3 = GameConfig.Colors.Obsidian
			btn.Text = if item.Category == "Emote" then "PLAY EMOTE" else "EQUIP"
		else
			baseBg = GameConfig.Colors.ChampagneGold
			btn.TextColor3 = GameConfig.Colors.Obsidian
			btn.Text = `{item.PriceCoins} COINS`
		end
		btn.BackgroundColor3 = baseBg
		btn.Parent = card
		styleBox(btn, baseBg, 5, 0.15)
		wireHover(btn, baseBg, baseBg:Lerp(Color3.new(1, 1, 1), 0.18))

		card.MouseEnter:Connect(function()
			TweenService:Create(stroke, TweenInfo.new(0.15), { Transparency = 0.05 }):Play()
		end)
		card.MouseLeave:Connect(function()
			TweenService:Create(stroke, TweenInfo.new(0.15), { Transparency = if equipped then 0.05 else 0.5 }):Play()
		end)

		btn.Activated:Connect(function()
			Net.GetEvent("BuyOrEquipCosmetic"):FireServer(item.Id)
		end)
	end
end

local function renderRewardsTab()
	if not contentScroll then
		return
	end
	clearContent()
	table.clear(chestButtons)
	dailyClaimBtn = nil

	local state = latestState

	-- 1. Hero Daily Login Streak Card
	local dailyRow = Instance.new("Frame")
	dailyRow.Size = UDim2.new(1, 0, 0, 74)
	dailyRow.BackgroundColor3 = Color3.fromRGB(36, 24, 58)
	dailyRow.Parent = contentScroll
	styleBox(dailyRow, GameConfig.Colors.ChampagneGold, 8, 0.18)
	addGradient(dailyRow, Color3.fromRGB(46, 30, 70), Color3.fromRGB(20, 14, 34), 25)

	local dailyTitle = Instance.new("TextLabel")
	dailyTitle.Size = UDim2.new(0.68, 0, 0, 26)
	dailyTitle.Position = UDim2.fromOffset(16, 12)
	dailyTitle.BackgroundTransparency = 1
	dailyTitle.Font = Enum.Font.GothamBold
	dailyTitle.TextColor3 = GameConfig.Colors.ChampagneGold
	dailyTitle.TextXAlignment = Enum.TextXAlignment.Left
	dailyTitle.TextSize = 15
	dailyTitle.Text = `DAILY LOGIN STREAK  ·  DAY {if state then state.DailyStreakCount else 0} / 7`
	dailyTitle.Parent = dailyRow

	local dailySub = Instance.new("TextLabel")
	dailySub.Size = UDim2.new(0.68, 0, 0, 22)
	dailySub.Position = UDim2.fromOffset(16, 40)
	dailySub.BackgroundTransparency = 1
	dailySub.Font = Enum.Font.GothamMedium
	dailySub.TextColor3 = Color3.fromRGB(215, 206, 238)
	dailySub.TextXAlignment = Enum.TextXAlignment.Left
	dailySub.TextSize = 12
	dailySub.Text = "Escalating Coins daily + Free Instant Save Token on Day 7!"
	dailySub.Parent = dailyRow

	local dailyBtn = Instance.new("TextButton")
	dailyBtn.AnchorPoint = Vector2.new(1, 0.5)
	dailyBtn.Position = UDim2.new(1, -14, 0.5, 0)
	dailyBtn.Size = UDim2.fromOffset(130, 38)
	dailyBtn.Font = Enum.Font.GothamBold
	dailyBtn.TextSize = 13
	dailyBtn.Parent = dailyRow
	styleBox(dailyBtn, GameConfig.Colors.ChampagneGold, 6, 0.15)
	dailyClaimBtn = dailyBtn
	dailyBtn.Activated:Connect(function()
		Net.GetEvent("ClaimDailyStreak"):FireServer()
	end)

	-- 2. 3-Column Playtime Chests Grid (5m / 15m / 30m)
	local chestGridWrap = Instance.new("Frame")
	chestGridWrap.Size = UDim2.new(1, 0, 0, 108)
	chestGridWrap.BackgroundTransparency = 1
	chestGridWrap.Parent = contentScroll

	local chestGrid = Instance.new("UIGridLayout")
	chestGrid.CellSize = UDim2.new(1 / 3, -7, 1, 0)
	chestGrid.CellPadding = UDim2.fromOffset(10, 0)
	chestGrid.Parent = chestGridWrap

	for _, chest in ipairs(Cosmetics.PlaytimeChests) do
		local card = Instance.new("Frame")
		card.BackgroundColor3 = Color3.fromRGB(22, 16, 38)
		card.Parent = chestGridWrap
		styleBox(card, GameConfig.Colors.SoftAmethyst, 8, 0.45)
		addGradient(card, Color3.fromRGB(30, 22, 50), Color3.fromRGB(14, 10, 26), 90)

		local cTitle = Instance.new("TextLabel")
		cTitle.Size = UDim2.new(1, -16, 0, 20)
		cTitle.Position = UDim2.fromOffset(8, 10)
		cTitle.BackgroundTransparency = 1
		cTitle.Font = Enum.Font.GothamBold
		cTitle.TextColor3 = GameConfig.Colors.ChampagneGold
		cTitle.TextSize = 12
		cTitle.Text = chest.Label
		cTitle.Parent = card

		local cReward = Instance.new("TextLabel")
		cReward.Size = UDim2.new(1, -16, 0, 26)
		cReward.Position = UDim2.fromOffset(8, 30)
		cReward.BackgroundTransparency = 1
		cReward.Font = Enum.Font.GothamMedium
		cReward.TextColor3 = GameConfig.Colors.CrispWhite
		cReward.TextWrapped = true
		cReward.TextSize = 11
		local bonus = if chest.BonusSaveTokens > 0 then ` + {chest.BonusSaveTokens} Save` else ""
		cReward.Text = `+{chest.Coins} Coins{bonus}`
		cReward.Parent = card

		local cBtn = Instance.new("TextButton")
		cBtn.AnchorPoint = Vector2.new(0.5, 1)
		cBtn.Position = UDim2.new(0.5, 0, 1, -10)
		cBtn.Size = UDim2.new(1, -18, 0, 32)
		cBtn.Font = Enum.Font.GothamBold
		cBtn.TextSize = 12
		cBtn.Parent = card
		styleBox(cBtn, GameConfig.Colors.SoftAmethyst, 5, 0.25)
		chestButtons[chest.Id] = cBtn
		cBtn.Activated:Connect(function()
			Net.GetEvent("ClaimPlaytimeChest"):FireServer(chest.Id)
		end)
	end

	-- 3. Creator Codes Bar
	local codeRow = Instance.new("Frame")
	codeRow.Size = UDim2.new(1, 0, 0, 62)
	codeRow.BackgroundColor3 = Color3.fromRGB(16, 12, 28)
	codeRow.Parent = contentScroll
	styleBox(codeRow, GameConfig.Colors.ChampagneGold, 8, 0.4)

	local codeBox = Instance.new("TextBox")
	codeBox.Size = UDim2.new(0.72, -20, 0, 38)
	codeBox.Position = UDim2.fromOffset(12, 12)
	codeBox.BackgroundColor3 = GameConfig.Colors.MidnightPurple
	codeBox.Font = Enum.Font.GothamBold
	codeBox.TextColor3 = GameConfig.Colors.CrispWhite
	codeBox.PlaceholderColor3 = GameConfig.Colors.SoftAmethyst
	codeBox.PlaceholderText = "ENTER CREATOR CODE (e.g. MERCIAN)"
	codeBox.Text = ""
	codeBox.TextSize = 13
	codeBox.ClearTextOnFocus = false
	codeBox.Parent = codeRow
	styleBox(codeBox, GameConfig.Colors.SoftAmethyst, 5, 0.4)

	local redeemBtn = Instance.new("TextButton")
	redeemBtn.AnchorPoint = Vector2.new(1, 0.5)
	redeemBtn.Position = UDim2.new(1, -12, 0.5, 0)
	redeemBtn.Size = UDim2.new(0.26, 0, 0, 38)
	redeemBtn.BackgroundColor3 = GameConfig.Colors.ChampagneGold
	redeemBtn.Font = Enum.Font.GothamBold
	redeemBtn.TextColor3 = GameConfig.Colors.Obsidian
	redeemBtn.TextSize = 13
	redeemBtn.Text = "REDEEM"
	redeemBtn.Parent = codeRow
	styleBox(redeemBtn, GameConfig.Colors.ChampagneGold, 5, 0.15)
	wireHover(redeemBtn, GameConfig.Colors.ChampagneGold, Color3.fromRGB(238, 202, 82))
	redeemBtn.Activated:Connect(function()
		if codeBox.Text ~= "" then
			Net.GetEvent("RedeemCreatorCode"):FireServer(codeBox.Text)
			codeBox.Text = ""
		end
	end)

	-- 4. 500m Summit Prestige / Rebirth + Speedrun Reset Row
	local prestigeRow = Instance.new("Frame")
	prestigeRow.Size = UDim2.new(1, 0, 0, 62)
	prestigeRow.BackgroundColor3 = Color3.fromRGB(24, 16, 42)
	prestigeRow.Parent = contentScroll
	styleBox(prestigeRow, GameConfig.Colors.ChampagneGold, 8, 0.35)

	local pLbl = Instance.new("TextLabel")
	pLbl.Size = UDim2.new(0.5, 0, 1, 0)
	pLbl.Position = UDim2.fromOffset(14, 0)
	pLbl.BackgroundTransparency = 1
	pLbl.Font = Enum.Font.GothamBold
	pLbl.TextColor3 = GameConfig.Colors.ChampagneGold
	pLbl.TextXAlignment = Enum.TextXAlignment.Left
	pLbl.TextSize = 13
	local pLevel = if state then state.Prestige else 0
	pLbl.Text = `PRESTIGE {pLevel}  ·  +{pLevel * 15}% COINS`
	pLbl.Parent = prestigeRow

	local resetBtn = Instance.new("TextButton")
	resetBtn.AnchorPoint = Vector2.new(1, 0.5)
	resetBtn.Position = UDim2.new(1, -152, 0.5, 0)
	resetBtn.Size = UDim2.fromOffset(112, 36)
	resetBtn.BackgroundColor3 = GameConfig.Colors.Obsidian
	resetBtn.Font = Enum.Font.GothamBold
	resetBtn.TextColor3 = GameConfig.Colors.CrispWhite
	resetBtn.TextSize = 12
	resetBtn.Text = "RESTART 0m"
	resetBtn.Parent = prestigeRow
	styleBox(resetBtn, GameConfig.Colors.SoftAmethyst, 5, 0.35)
	resetBtn.Activated:Connect(function()
		Net.GetEvent("RestartClimb"):FireServer()
		setModalOpen(false)
	end)

	local pBtn = Instance.new("TextButton")
	pBtn.AnchorPoint = Vector2.new(1, 0.5)
	pBtn.Position = UDim2.new(1, -12, 0.5, 0)
	pBtn.Size = UDim2.fromOffset(130, 36)
	pBtn.BackgroundColor3 = GameConfig.Colors.ChampagneGold
	pBtn.Font = Enum.Font.GothamBold
	pBtn.TextColor3 = GameConfig.Colors.Obsidian
	pBtn.TextSize = 12
	pBtn.Text = "ASCEND (500m)"
	pBtn.Parent = prestigeRow
	styleBox(pBtn, GameConfig.Colors.ChampagneGold, 5, 0.15)
	wireHover(pBtn, GameConfig.Colors.ChampagneGold, Color3.fromRGB(238, 202, 82))
	pBtn.Activated:Connect(function()
		Net.GetEvent("RequestPrestige"):FireServer()
	end)

	updateLiveTimers()
end

local function refreshCurrentTab()
	if currentTab == "Cosmetics" then
		renderCosmeticsTab()
	else
		renderRewardsTab()
	end
end

local function buildUi()
	local playerGui = localPlayer:WaitForChild("PlayerGui")
	local gui = Instance.new("ScreenGui")
	gui.Name = "TetheredShopUi"
	gui.DisplayOrder = 25
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Parent = playerGui

	-- Compact Left-Rail CUSTOMIZE & REWARDS Button
	local openBtn = Instance.new("TextButton")
	openBtn.Name = "OpenShopBtn"
	openBtn.AnchorPoint = Vector2.new(0, 0.5)
	openBtn.Position = UDim2.new(0, 16, 0.5, 144)
	openBtn.Size = UDim2.fromOffset(232, 36)
	openBtn.BackgroundColor3 = GameConfig.Colors.Obsidian
	openBtn.BackgroundTransparency = 0.12
	openBtn.Font = Enum.Font.GothamBold
	openBtn.TextColor3 = GameConfig.Colors.CrispWhite
	openBtn.TextSize = 13
	openBtn.Text = "CUSTOMIZE & REWARDS"
	openBtn.Parent = gui
	styleBox(openBtn, GameConfig.Colors.SoftAmethyst, 6)

	local dot = Instance.new("Frame")
	dot.Size = UDim2.fromOffset(10, 10)
	dot.AnchorPoint = Vector2.new(1, 0)
	dot.Position = UDim2.new(1, -6, 0, 6)
	dot.BackgroundColor3 = GameConfig.Colors.ChampagneGold
	dot.Visible = false
	dot.Parent = openBtn
	styleBox(dot, GameConfig.Colors.ChampagneGold, 99, 0)
	notifyDot = dot

	-- Full-screen dark vignette backdrop
	local backdrop = Instance.new("Frame")
	backdrop.Name = "ShopBackdrop"
	backdrop.Size = UDim2.fromScale(1, 1)
	backdrop.BackgroundColor3 = Color3.fromRGB(4, 3, 8)
	backdrop.BackgroundTransparency = 0.36
	backdrop.BorderSizePixel = 0
	backdrop.Visible = false
	backdrop.ZIndex = 20
	backdrop.Parent = gui
	backdropFrame = backdrop

	-- AAA Dark-Luxury Bento Modal
	local modal = Instance.new("Frame")
	modal.Name = "ShopModal"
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

	-- Header
	local eyebrow = Instance.new("TextLabel")
	eyebrow.Size = UDim2.new(0.65, 0, 0, 14)
	eyebrow.Position = UDim2.fromOffset(22, 12)
	eyebrow.BackgroundTransparency = 1
	eyebrow.Font = Enum.Font.GothamBold
	eyebrow.TextColor3 = GameConfig.Colors.SoftAmethyst
	eyebrow.TextXAlignment = Enum.TextXAlignment.Left
	eyebrow.TextSize = 10
	eyebrow.Text = "TETHERED · COSMETICS & RETENTION"
	eyebrow.Parent = modal

	local title = Instance.new("TextLabel")
	title.Size = UDim2.new(0.5, 0, 0, 26)
	title.Position = UDim2.fromOffset(22, 26)
	title.BackgroundTransparency = 1
	title.Font = Enum.Font.GothamBold
	title.TextColor3 = GameConfig.Colors.ChampagneGold
	title.TextXAlignment = Enum.TextXAlignment.Left
	title.TextSize = 20
	title.Text = "CUSTOMIZER & VAULT"
	title.Parent = modal

	-- Quick +500 COINS Purchase Button right inside the Customizer header!
	local buyCoinsBtn = Instance.new("TextButton")
	buyCoinsBtn.AnchorPoint = Vector2.new(1, 0)
	buyCoinsBtn.Position = UDim2.new(1, -196, 0, 18)
	buyCoinsBtn.Size = UDim2.fromOffset(108, 32)
	buyCoinsBtn.BackgroundColor3 = GameConfig.Colors.ChampagneGold
	buyCoinsBtn.Font = Enum.Font.GothamBold
	buyCoinsBtn.TextColor3 = GameConfig.Colors.Obsidian
	buyCoinsBtn.TextSize = 11
	buyCoinsBtn.Text = "+ BUY COINS"
	buyCoinsBtn.Parent = modal
	styleBox(buyCoinsBtn, GameConfig.Colors.ChampagneGold, 6, 0.1)
	wireHover(buyCoinsBtn, GameConfig.Colors.ChampagneGold, Color3.fromRGB(238, 202, 82))
	buyCoinsBtn.Activated:Connect(function()
		Net.GetEvent("RequestBuyProduct"):FireServer("COINS_500")
	end)

	-- Live Coin Pill in Modal Header
	local coinPill = Instance.new("TextLabel")
	coinPill.AnchorPoint = Vector2.new(1, 0)
	coinPill.Position = UDim2.new(1, -64, 0, 18)
	coinPill.Size = UDim2.fromOffset(124, 32)
	coinPill.BackgroundColor3 = GameConfig.Colors.MidnightPurple
	coinPill.Font = Enum.Font.GothamBold
	coinPill.TextColor3 = GameConfig.Colors.ChampagneGold
	coinPill.TextSize = 13
	coinPill.Text = "0 COINS"
	coinPill.Parent = modal
	styleBox(coinPill, GameConfig.Colors.ChampagneGold, 6, 0.35)
	coinBalanceLabel = coinPill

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

	-- Gold Hairline
	local divider = Instance.new("Frame")
	divider.Position = UDim2.fromOffset(22, 62)
	divider.Size = UDim2.new(1, -44, 0, 1)
	divider.BackgroundColor3 = GameConfig.Colors.ChampagneGold
	divider.BackgroundTransparency = 0.5
	divider.BorderSizePixel = 0
	divider.Parent = modal

	-- Segmented Pill Tabs
	local tabCosmetics = Instance.new("TextButton")
	tabCosmetics.Size = UDim2.new(0.48, -6, 0, 36)
	tabCosmetics.Position = UDim2.fromOffset(22, 72)
	tabCosmetics.BackgroundColor3 = GameConfig.Colors.ChampagneGold
	tabCosmetics.Font = Enum.Font.GothamBold
	tabCosmetics.TextColor3 = GameConfig.Colors.Obsidian
	tabCosmetics.TextSize = 13
	tabCosmetics.Text = "TRAILS, ROPES & AURAS"
	tabCosmetics.Parent = modal
	styleBox(tabCosmetics, GameConfig.Colors.ChampagneGold, 6, 0.2)

	local tabRewards = Instance.new("TextButton")
	tabRewards.Size = UDim2.new(0.48, -6, 0, 36)
	tabRewards.Position = UDim2.new(0.52, -16, 0, 72)
	tabRewards.BackgroundColor3 = GameConfig.Colors.MidnightPurple
	tabRewards.Font = Enum.Font.GothamBold
	tabRewards.TextColor3 = GameConfig.Colors.CrispWhite
	tabRewards.TextSize = 13
	tabRewards.Text = "CHESTS, DAILY & CODES"
	tabRewards.Parent = modal
	styleBox(tabRewards, GameConfig.Colors.SoftAmethyst, 6, 0.35)

	local scroll = Instance.new("ScrollingFrame")
	scroll.Position = UDim2.fromOffset(20, 118)
	scroll.Size = UDim2.new(1, -34, 1, -132)
	scroll.BackgroundTransparency = 1
	scroll.ScrollBarThickness = 4
	scroll.ScrollBarImageColor3 = GameConfig.Colors.ChampagneGold
	scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	scroll.CanvasSize = UDim2.new(0, 0, 0, 0)
	scroll.Parent = modal
	contentScroll = scroll

	local pad = Instance.new("UIPadding")
	pad.PaddingRight = UDim.new(0, 10)
	pad.PaddingBottom = UDim.new(0, 12)
	pad.Parent = scroll

	local list = Instance.new("UIListLayout")
	list.Padding = UDim.new(0, 12)
	list.Parent = scroll

	local function selectTab(name: string)
		currentTab = name
		local isCos = name == "Cosmetics"
		tabCosmetics.BackgroundColor3 = if isCos
			then GameConfig.Colors.ChampagneGold
			else GameConfig.Colors.MidnightPurple
		tabCosmetics.TextColor3 = if isCos then GameConfig.Colors.Obsidian else GameConfig.Colors.CrispWhite
		tabRewards.BackgroundColor3 = if not isCos
			then GameConfig.Colors.ChampagneGold
			else GameConfig.Colors.MidnightPurple
		tabRewards.TextColor3 = if not isCos then GameConfig.Colors.Obsidian else GameConfig.Colors.CrispWhite
		refreshCurrentTab()
	end

	tabCosmetics.Activated:Connect(function()
		selectTab("Cosmetics")
	end)
	tabRewards.Activated:Connect(function()
		selectTab("Rewards")
	end)

	openBtn.Activated:Connect(function()
		local nextOpen = not modal.Visible
		setModalOpen(nextOpen)
		if nextOpen then
			refreshCurrentTab()
		end
	end)

	selectTab("Cosmetics")
end

function ShopController.Init()
	buildUi()
end

function ShopController.Start()
	Net.GetEvent("OpenShopModal").OnClientEvent:Connect(function()
		setModalOpen(true)
		refreshCurrentTab()
	end)

	Net.GetEvent("RetentionStateSync").OnClientEvent:Connect(function(snapshot: RetentionSnapshot)
		latestState = snapshot
		syncedAtClock = os.clock()
		if shopModal and shopModal.Visible then
			refreshCurrentTab()
		else
			updateLiveTimers()
		end
	end)

	task.spawn(function()
		while true do
			task.wait(1)
			updateLiveTimers()
		end
	end)
end

return ShopController
