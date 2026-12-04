--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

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
local shopModal: Frame? = nil
local starterModal: Frame? = nil
local coilToggleBtn: TextButton? = nil

local currentSaveUseFreeToken = false
local saveDismissId = 0

local function styleBox(frame: GuiObject, borderColor: Color3, radius: number?)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, radius or 6)
	corner.Parent = frame

	local stroke = Instance.new("UIStroke")
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Color = borderColor
	stroke.Transparency = 0.35
	stroke.Thickness = 1
	stroke.Parent = frame
end

local function createProductRow(
	parent: Instance,
	title: string,
	subtitle: string,
	priceText: string,
	accent: Color3,
	onClick: () -> ()
)
	local row = Instance.new("Frame")
	row.Size = UDim2.new(1, 0, 0, 56)
	row.BackgroundColor3 = GameConfig.Colors.MidnightPurple
	row.BackgroundTransparency = 0.15
	row.Parent = parent
	styleBox(row, accent, 5)

	local nameLbl = Instance.new("TextLabel")
	nameLbl.Size = UDim2.new(0.68, -12, 0, 22)
	nameLbl.Position = UDim2.fromOffset(10, 6)
	nameLbl.BackgroundTransparency = 1
	nameLbl.Font = Enum.Font.GothamBold
	nameLbl.TextColor3 = GameConfig.Colors.CrispWhite
	nameLbl.TextXAlignment = Enum.TextXAlignment.Left
	nameLbl.TextSize = 14
	nameLbl.Text = title
	nameLbl.Parent = row

	local descLbl = Instance.new("TextLabel")
	descLbl.Size = UDim2.new(0.68, -12, 0, 22)
	descLbl.Position = UDim2.fromOffset(10, 28)
	descLbl.BackgroundTransparency = 1
	descLbl.Font = Enum.Font.GothamMedium
	descLbl.TextColor3 = GameConfig.Colors.SoftAmethyst
	descLbl.TextXAlignment = Enum.TextXAlignment.Left
	descLbl.TextSize = 11
	descLbl.TextTruncate = Enum.TextTruncate.AtEnd
	descLbl.Text = subtitle
	descLbl.Parent = row

	local buyBtn = Instance.new("TextButton")
	buyBtn.AnchorPoint = Vector2.new(1, 0.5)
	buyBtn.Position = UDim2.new(1, -10, 0.5, 0)
	buyBtn.Size = UDim2.fromOffset(108, 34)
	buyBtn.BackgroundColor3 = accent
	buyBtn.Font = Enum.Font.GothamBold
	buyBtn.TextColor3 = GameConfig.Colors.Obsidian
	buyBtn.TextSize = 13
	buyBtn.Text = priceText
	buyBtn.Parent = row
	styleBox(buyBtn, accent, 5)

	buyBtn.Activated:Connect(onClick)
end

local function buildUi()
	local playerGui = localPlayer:WaitForChild("PlayerGui")
	local gui = Instance.new("ScreenGui")
	gui.Name = "TetheredMonetizationUi"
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

	-- Left-side compact Store / Boosts + Skip + Coil buttons (sits cleanly below TetherCard)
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

	-- Optional Gravity Coil toggle button (visible when owned, cleanly below Shop button)
	local coilBtn = Instance.new("TextButton")
	coilBtn.Name = "CoilToggleBtn"
	coilBtn.AnchorPoint = Vector2.new(0, 0.5)
	coilBtn.Position = UDim2.new(0, 16, 0.5, 188)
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

	-- 4-Second Mid-Fall INSTANT SAVE / DUO RESCUE Overlay (emotional-spike conversion UX)
	local save = Instance.new("Frame")
	save.Name = "InstantSaveOverlay"
	save.AnchorPoint = Vector2.new(0.5, 0.5)
	save.Position = UDim2.new(0.5, 0, 0.72, 0)
	save.Size = UDim2.fromOffset(330, 122)
	save.BackgroundColor3 = GameConfig.Colors.Obsidian
	save.BackgroundTransparency = 0.08
	save.Visible = false
	save.Parent = gui
	styleBox(save, GameConfig.Colors.ChampagneGold, 6)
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
		Net.GetEvent("RequestBuyProduct"):FireServer("DUO_RESCUE")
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

	-- Passes & Server Boosts Modal
	local modal = Instance.new("Frame")
	modal.Name = "MonetizationShopModal"
	modal.AnchorPoint = Vector2.new(0.5, 0.5)
	modal.Position = UDim2.fromScale(0.5, 0.5)
	modal.Size = UDim2.fromOffset(480, 440)
	modal.BackgroundColor3 = GameConfig.Colors.Obsidian
	modal.BackgroundTransparency = 0.04
	modal.Visible = false
	modal.Parent = gui
	styleBox(modal, GameConfig.Colors.ChampagneGold, 8)
	shopModal = modal

	local header = Instance.new("TextLabel")
	header.Size = UDim2.new(1, -56, 0, 42)
	header.Position = UDim2.fromOffset(16, 6)
	header.BackgroundTransparency = 1
	header.Font = Enum.Font.GothamBold
	header.TextColor3 = GameConfig.Colors.ChampagneGold
	header.TextXAlignment = Enum.TextXAlignment.Left
	header.TextSize = 18
	header.Text = "TETHERED · PASSES & SERVER BOOSTS"
	header.Parent = modal

	local closeBtn = Instance.new("TextButton")
	closeBtn.AnchorPoint = Vector2.new(1, 0)
	closeBtn.Position = UDim2.new(1, -12, 0, 10)
	closeBtn.Size = UDim2.fromOffset(32, 32)
	closeBtn.BackgroundColor3 = GameConfig.Colors.MidnightPurple
	closeBtn.Font = Enum.Font.GothamBold
	closeBtn.TextColor3 = GameConfig.Colors.CrispWhite
	closeBtn.TextSize = 15
	closeBtn.Text = "X"
	closeBtn.Parent = modal
	styleBox(closeBtn, GameConfig.Colors.SoftAmethyst, 5)

	closeBtn.Activated:Connect(function()
		modal.Visible = false
	end)

	storeBtn.Activated:Connect(function()
		modal.Visible = not modal.Visible
	end)

	local scroll = Instance.new("ScrollingFrame")
	scroll.Position = UDim2.fromOffset(14, 54)
	scroll.Size = UDim2.new(1, -28, 1, -68)
	scroll.BackgroundTransparency = 1
	scroll.ScrollBarThickness = 4
	scroll.ScrollBarImageColor3 = GameConfig.Colors.ChampagneGold
	scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	scroll.CanvasSize = UDim2.new(0, 0, 0, 0)
	scroll.Parent = modal

	local list = Instance.new("UIListLayout")
	list.Padding = UDim.new(0, 8)
	list.Parent = scroll

	-- Populate Game Passes
	for _, key in ipairs({ "VIP_CROWN", "CHECKPOINT_LOCK", "GRAVITY_COIL" }) do
		local pass = Products.GamePasses[key]
		if pass then
			createProductRow(
				scroll,
				pass.DisplayName,
				pass.Description,
				`{pass.PriceRobux} R$`,
				GameConfig.Colors.ChampagneGold,
				function()
					Net.GetEvent("RequestBuyPass"):FireServer(pass.Key)
				end
			)
		end
	end

	-- Populate Repeatable Server Boosts & Packs
	for _, key in ipairs({ "SERVER_LOW_GRAVITY", "SERVER_DOUBLE_COINS", "SAVE_TOKEN_PACK_3", "MYTHIC_TETHER_BUNDLE" }) do
		local prod = Products.DevProducts[key]
		if prod then
			createProductRow(
				scroll,
				prod.DisplayName,
				prod.Description,
				`{prod.PriceRobux} R$`,
				GameConfig.Colors.SoftAmethyst,
				function()
					Net.GetEvent("RequestBuyProduct"):FireServer(prod.Key)
				end
			)
		end
	end

	-- One-Time Starter Climb Pack Offer Card (triggered at 4m active play)
	local starter = Instance.new("Frame")
	starter.Name = "StarterPackModal"
	starter.AnchorPoint = Vector2.new(0.5, 0.5)
	starter.Position = UDim2.fromScale(0.5, 0.5)
	starter.Size = UDim2.fromOffset(360, 180)
	starter.BackgroundColor3 = GameConfig.Colors.Obsidian
	starter.BackgroundTransparency = 0.04
	starter.Visible = false
	starter.Parent = gui
	styleBox(starter, GameConfig.Colors.ChampagneGold, 8)
	starterModal = starter

	local stHeader = Instance.new("TextLabel")
	stHeader.Size = UDim2.new(1, -24, 0, 32)
	stHeader.Position = UDim2.fromOffset(12, 12)
	stHeader.BackgroundTransparency = 1
	stHeader.Font = Enum.Font.GothamBold
	stHeader.TextColor3 = GameConfig.Colors.ChampagneGold
	stHeader.TextSize = 17
	stHeader.Text = "STARTER CLIMB PACK · ONE-TIME OFFER"
	stHeader.Parent = starter

	local stDesc = Instance.new("TextLabel")
	stDesc.Size = UDim2.new(1, -24, 0, 56)
	stDesc.Position = UDim2.fromOffset(12, 48)
	stDesc.BackgroundTransparency = 1
	stDesc.Font = Enum.Font.GothamMedium
	stDesc.TextColor3 = GameConfig.Colors.CrispWhite
	stDesc.TextWrapped = true
	stDesc.TextSize = 13
	stDesc.Text = Products.DevProducts.STARTER_PACK.Description
	stDesc.Parent = starter

	local stBuy = Instance.new("TextButton")
	stBuy.Size = UDim2.new(0.58, 0, 0, 38)
	stBuy.Position = UDim2.fromOffset(12, 124)
	stBuy.BackgroundColor3 = GameConfig.Colors.ChampagneGold
	stBuy.Font = Enum.Font.GothamBold
	stBuy.TextColor3 = GameConfig.Colors.Obsidian
	stBuy.TextSize = 14
	stBuy.Text = "UNLOCK (79 R$)"
	stBuy.Parent = starter
	styleBox(stBuy, GameConfig.Colors.ChampagneGold, 5)

	stBuy.Activated:Connect(function()
		starter.Visible = false
		Net.GetEvent("RequestBuyProduct"):FireServer("STARTER_PACK")
	end)

	local stDismiss = Instance.new("TextButton")
	stDismiss.Size = UDim2.new(0.34, 0, 0, 38)
	stDismiss.Position = UDim2.new(0.64, 0, 0, 124)
	stDismiss.BackgroundColor3 = GameConfig.Colors.MidnightPurple
	stDismiss.Font = Enum.Font.GothamBold
	stDismiss.TextColor3 = GameConfig.Colors.CrispWhite
	stDismiss.TextSize = 13
	stDismiss.Text = "LATER"
	stDismiss.Parent = starter
	styleBox(stDismiss, GameConfig.Colors.SoftAmethyst, 5)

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

		duoRescueBtn.Visible = payload.ShowDuoRescue
		saveOverlay.Size = if payload.ShowDuoRescue then UDim2.fromOffset(330, 122) else UDim2.fromOffset(330, 88)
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
