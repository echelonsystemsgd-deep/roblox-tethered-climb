--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared.Config.GameConfig)
local Net = require(Shared.Net)

local localPlayer = Players.LocalPlayer

type PinEntry = {
	Frame: Frame,
	TargetMeters: number,
	CurrentMeters: number,
}

local HudController = {}

local screenGui: ScreenGui? = nil
local altitudeLabel: TextLabel? = nil
local stageLabel: TextLabel? = nil
local coinsLabel: TextLabel? = nil
local zoneLabel: TextLabel? = nil
local timerLabel: TextLabel? = nil
local railTrack: Frame? = nil
local railFill: Frame? = nil
local localPinBadge: TextLabel? = nil
local toastContainer: Frame? = nil
local topBar: Frame? = nil

local playerPins: { [string]: PinEntry } = {}
local partnerUserId: number? = nil
local partnerLine: Frame? = nil
local clipMode = false
local shiftLockOn = false
local crosshairDot: Frame? = nil
local runStartClock = os.clock()

local function addStroke(parent: GuiObject, color: Color3, transparency: number?, thickness: number?)
	local stroke = Instance.new("UIStroke")
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Color = color
	stroke.Transparency = transparency or 0.5
	stroke.Thickness = thickness or 1
	stroke.Parent = parent
end

local function addCorner(parent: GuiObject, radius: number)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, radius)
	corner.Parent = parent
end

local function getOrCreatePin(userIdStr: string): PinEntry?
	if not railTrack then
		return nil
	end
	local existing = playerPins[userIdStr]
	if existing then
		return existing
	end

	local isLocal = userIdStr == tostring(localPlayer.UserId)
	local pin = Instance.new("Frame")
	pin.Name = `Pin_{userIdStr}`
	pin.Size = if isLocal then UDim2.fromOffset(26, 26) else UDim2.fromOffset(20, 20)
	pin.AnchorPoint = Vector2.new(0.5, 0.5)
	pin.Position = UDim2.fromScale(0.5, 1)
	pin.BackgroundColor3 = GameConfig.Colors.Obsidian
	pin.ZIndex = if isLocal then 10 else 5
	pin.Parent = railTrack
	addCorner(pin, 99)
	addStroke(
		pin,
		if isLocal then GameConfig.Colors.ChampagneGold else GameConfig.Colors.SoftAmethyst,
		if isLocal then 0 else 0.35,
		if isLocal then 2 else 1.5
	)

	local img = Instance.new("ImageLabel")
	img.Size = UDim2.fromScale(1, 1)
	img.BackgroundTransparency = 1
	img.ZIndex = pin.ZIndex
	img.Parent = pin
	addCorner(img, 99)

	if isLocal then
		local badge = Instance.new("TextLabel")
		badge.Name = "LivePinMeters"
		badge.AnchorPoint = Vector2.new(1, 0.5)
		badge.Position = UDim2.new(0, -6, 0.5, 0)
		badge.Size = UDim2.fromOffset(42, 18)
		badge.BackgroundColor3 = GameConfig.Colors.Obsidian
		badge.BackgroundTransparency = 0.12
		badge.Font = Enum.Font.GothamBold
		badge.TextColor3 = GameConfig.Colors.ChampagneGold
		badge.TextSize = 10
		badge.Text = "0m"
		badge.ZIndex = 12
		badge.Parent = pin
		addCorner(badge, 4)
		addStroke(badge, GameConfig.Colors.ChampagneGold, 0.3, 1)
		localPinBadge = badge
	end

	local userIdNum = tonumber(userIdStr)
	if userIdNum and userIdNum > 0 then
		task.spawn(function()
			local ok, thumb = pcall(function()
				return Players:GetUserThumbnailAsync(
					userIdNum,
					Enum.ThumbnailType.HeadShot,
					Enum.ThumbnailSize.Size48x48
				)
			end)
			if ok and thumb and img.Parent then
				img.Image = thumb
			end
		end)
	end

	local entry: PinEntry = {
		Frame = pin,
		TargetMeters = 0,
		CurrentMeters = 0,
	}
	playerPins[userIdStr] = entry
	return entry
end

function HudController.ShowToast(message: string, kind: string?)
	if not toastContainer then
		return
	end

	local accent = GameConfig.Colors.SoftAmethyst
	if kind == "Success" then
		accent = GameConfig.Colors.ChampagneGold
	elseif kind == "Warn" then
		accent = GameConfig.Colors.DangerRed
	end

	local card = Instance.new("TextLabel")
	card.Size = UDim2.new(1, 0, 0, 34)
	card.BackgroundColor3 = GameConfig.Colors.Obsidian
	card.BackgroundTransparency = 0.12
	card.Font = Enum.Font.GothamBold
	card.TextColor3 = GameConfig.Colors.CrispWhite
	card.TextSize = 14
	card.Text = `  {message}  `
	card.TextTransparency = 1
	card.Parent = toastContainer
	addCorner(card, 6)
	addStroke(card, accent, 0.25, 1)

	TweenService:Create(
		card,
		TweenInfo.new(0.22, Enum.EasingStyle.Quart, Enum.EasingDirection.Out),
		{ TextTransparency = 0, BackgroundTransparency = 0.14 }
	):Play()

	task.delay(3.2, function()
		if not card.Parent then
			return
		end
		local fade = TweenService:Create(
			card,
			TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
			{ TextTransparency = 1, BackgroundTransparency = 1 }
		)
		fade:Play()
		fade.Completed:Connect(function()
			card:Destroy()
		end)
	end)
end

local function buildHud()
	local playerGui = localPlayer:WaitForChild("PlayerGui")
	local gui = Instance.new("ScreenGui")
	gui.Name = "TetheredHud"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Parent = playerGui
	screenGui = gui

	-- Top-Center Architectural Telemetry Bar
	local bar = Instance.new("Frame")
	bar.Name = "TelemetryBar"
	bar.AnchorPoint = Vector2.new(0.5, 0)
	bar.Position = UDim2.new(0.5, 0, 0, 14)
	bar.Size = UDim2.fromOffset(360, 56)
	bar.BackgroundColor3 = GameConfig.Colors.Obsidian
	bar.BackgroundTransparency = 0.16
	bar.Parent = gui
	addCorner(bar, 6)
	addStroke(bar, GameConfig.Colors.ChampagneGold, 0.45, 1)
	topBar = bar

	local alt = Instance.new("TextLabel")
	alt.Name = "AltitudeLabel"
	alt.Size = UDim2.new(0.36, 0, 0, 30)
	alt.Position = UDim2.fromOffset(12, 4)
	alt.BackgroundTransparency = 1
	alt.Font = Enum.Font.GothamBold
	alt.TextColor3 = GameConfig.Colors.CrispWhite
	alt.TextXAlignment = Enum.TextXAlignment.Left
	alt.TextSize = 22
	alt.Text = "0m"
	alt.Parent = bar
	altitudeLabel = alt

	local stg = Instance.new("TextLabel")
	stg.Name = "StageLabel"
	stg.Size = UDim2.new(0.34, 0, 0, 30)
	stg.Position = UDim2.new(0.34, 0, 0, 4)
	stg.BackgroundTransparency = 1
	stg.Font = Enum.Font.GothamBold
	stg.TextColor3 = GameConfig.Colors.SoftAmethyst
	stg.TextSize = 15
	stg.Text = "STAGE 0 / 50"
	stg.Parent = bar
	stageLabel = stg

	local coins = Instance.new("TextLabel")
	coins.Name = "CoinsLabel"
	coins.Size = UDim2.new(0.3, -12, 0, 30)
	coins.Position = UDim2.new(0.7, 0, 0, 4)
	coins.BackgroundTransparency = 1
	coins.Font = Enum.Font.GothamBold
	coins.TextColor3 = GameConfig.Colors.ChampagneGold
	coins.TextXAlignment = Enum.TextXAlignment.Right
	coins.TextSize = 16
	coins.Text = "0 COINS"
	coins.Parent = bar
	coinsLabel = coins

	local zLabel = Instance.new("TextLabel")
	zLabel.Name = "ZoneLabel"
	zLabel.Size = UDim2.new(0.68, -12, 0, 16)
	zLabel.Position = UDim2.fromOffset(12, 35)
	zLabel.BackgroundTransparency = 1
	zLabel.Font = Enum.Font.GothamMedium
	zLabel.TextColor3 = GameConfig.Colors.SoftAmethyst
	zLabel.TextXAlignment = Enum.TextXAlignment.Left
	zLabel.TextSize = 11
	zLabel.Text = "ZONE 1 · OBSIDIAN FOUNDRY"
	zLabel.Parent = bar
	zoneLabel = zLabel

	local tLabel = Instance.new("TextLabel")
	tLabel.Name = "RunTimerLabel"
	tLabel.Size = UDim2.new(0.32, -12, 0, 16)
	tLabel.Position = UDim2.new(0.68, 0, 0, 35)
	tLabel.BackgroundTransparency = 1
	tLabel.Font = Enum.Font.GothamBold
	tLabel.TextColor3 = GameConfig.Colors.CrispWhite
	tLabel.TextTransparency = 0.25
	tLabel.TextXAlignment = Enum.TextXAlignment.Right
	tLabel.TextSize = 11
	tLabel.Text = "00:00.0"
	tLabel.Parent = bar
	timerLabel = tLabel

	-- Right-Edge Live Vertical Altitude Rail (0m -> 500m)
	local railOuter = Instance.new("Frame")
	railOuter.Name = "AltitudeRail"
	railOuter.AnchorPoint = Vector2.new(1, 0.5)
	railOuter.Position = UDim2.new(1, -16, 0.5, 0)
	railOuter.Size = UDim2.new(0, 38, 0.62, 0)
	railOuter.BackgroundColor3 = GameConfig.Colors.Obsidian
	railOuter.BackgroundTransparency = 0.28
	railOuter.Parent = gui
	addCorner(railOuter, 6)
	addStroke(railOuter, GameConfig.Colors.SoftAmethyst, 0.55, 1)

	local summitBadge = Instance.new("TextLabel")
	summitBadge.Size = UDim2.new(1, 0, 0, 22)
	summitBadge.Position = UDim2.fromOffset(0, 2)
	summitBadge.BackgroundTransparency = 1
	summitBadge.Font = Enum.Font.GothamBold
	summitBadge.TextColor3 = GameConfig.Colors.ChampagneGold
	summitBadge.TextSize = 10
	summitBadge.Text = "500m"
	summitBadge.Parent = railOuter

	local baseBadge = Instance.new("TextLabel")
	baseBadge.Size = UDim2.new(1, 0, 0, 20)
	baseBadge.AnchorPoint = Vector2.new(0, 1)
	baseBadge.Position = UDim2.new(0, 0, 1, -2)
	baseBadge.BackgroundTransparency = 1
	baseBadge.Font = Enum.Font.GothamBold
	baseBadge.TextColor3 = GameConfig.Colors.CrispWhite
	baseBadge.TextTransparency = 0.35
	baseBadge.TextSize = 10
	baseBadge.Text = "0m"
	baseBadge.Parent = railOuter

	local track = Instance.new("Frame")
	track.Name = "Track"
	track.AnchorPoint = Vector2.new(0.5, 0.5)
	track.Position = UDim2.fromScale(0.5, 0.5)
	track.Size = UDim2.new(0, 4, 1, -54)
	track.BackgroundColor3 = GameConfig.Colors.MidnightPurple
	track.BorderSizePixel = 0
	track.Parent = railOuter
	addCorner(track, 2)
	railTrack = track

	-- Glowing Champagne Gold altitude progress fill rising up to the local player's pin
	local fill = Instance.new("Frame")
	fill.Name = "LocalProgressFill"
	fill.AnchorPoint = Vector2.new(0.5, 1)
	fill.Position = UDim2.fromScale(0.5, 1)
	fill.Size = UDim2.fromScale(1, 0)
	fill.BackgroundColor3 = GameConfig.Colors.ChampagneGold
	fill.BorderSizePixel = 0
	fill.ZIndex = 3
	fill.Parent = track
	addCorner(fill, 2)
	railFill = fill

	-- Zone 100m tick marks
	for m = 100, 400, 100 do
		local tick = Instance.new("Frame")
		tick.Size = UDim2.fromOffset(14, 1)
		tick.AnchorPoint = Vector2.new(0.5, 0.5)
		tick.Position = UDim2.fromScale(0.5, 1 - (m / GameConfig.Tower.MaxMeters))
		tick.BackgroundColor3 = GameConfig.Colors.ChampagneGold
		tick.BackgroundTransparency = 0.5
		tick.BorderSizePixel = 0
		tick.Parent = track
	end

	-- Partner link line inside track
	local pLine = Instance.new("Frame")
	pLine.Name = "PartnerTetherLine"
	pLine.AnchorPoint = Vector2.new(0.5, 0)
	pLine.Size = UDim2.fromOffset(3, 0)
	pLine.BackgroundColor3 = GameConfig.Colors.SoftAmethyst
	pLine.BorderSizePixel = 0
	pLine.Visible = false
	pLine.ZIndex = 4
	pLine.Parent = track
	partnerLine = pLine

	-- Toast notification stack
	local toasts = Instance.new("Frame")
	toasts.Name = "ToastStack"
	toasts.AnchorPoint = Vector2.new(0.5, 0)
	toasts.Position = UDim2.new(0.5, 0, 0, 78)
	toasts.Size = UDim2.fromOffset(380, 120)
	toasts.BackgroundTransparency = 1
	toasts.Parent = gui
	toastContainer = toasts

	local list = Instance.new("UIListLayout")
	list.Padding = UDim.new(0, 6)
	list.HorizontalAlignment = Enum.HorizontalAlignment.Center
	list.Parent = toasts

	-- Subtle Champagne Gold Center Crosshair when Built-In Shift Lock is active
	local dot = Instance.new("Frame")
	dot.Name = "ShiftLockCrosshair"
	dot.AnchorPoint = Vector2.new(0.5, 0.5)
	dot.Position = UDim2.fromScale(0.5, 0.5)
	dot.Size = UDim2.fromOffset(7, 7)
	dot.BackgroundColor3 = GameConfig.Colors.ChampagneGold
	dot.Visible = false
	dot.Parent = gui
	addCorner(dot, 99)
	addStroke(dot, GameConfig.Colors.Obsidian, 0, 1)
	crosshairDot = dot
end

function HudController.Init()
	-- Silky-smooth right-click camera sensitivity (never twitchy or overly fast!)
	UserInputService.MouseDeltaSensitivity = 0.25
	buildHud()
end

function HudController.Start()
	Net.GetEvent("PlayerProgressUpdated").OnClientEvent:Connect(function(data: {
		Stage: number,
		Coins: number,
		HighestMeters: number,
		TotalStages: number,
		CoinMultiplier: number?,
	})
		if data.Stage == 0 then
			runStartClock = os.clock()
		end
		if stageLabel then
			stageLabel.Text = `STAGE {data.Stage} / {data.TotalStages}`
		end
		if coinsLabel then
			local multText = if data.CoinMultiplier and data.CoinMultiplier > 1
				then ` ({string.format("%.2g", data.CoinMultiplier)}x)`
				else ""
			coinsLabel.Text = `{data.Coins} COINS{multText}`
		end
	end)

	Net.GetEvent("ToastNotification").OnClientEvent:Connect(function(message: string, kind: string?)
		HudController.ShowToast(message, kind)
	end)

	Net.GetEvent("TetherStateChanged").OnClientEvent:Connect(function(state: {
		Linked: boolean,
		PartnerUserId: number?,
	})
		partnerUserId = if state.Linked then state.PartnerUserId else nil
	end)

	Net.GetEvent("AltitudeSnapshot").OnClientEvent:Connect(function(snapshot: { [string]: number })
		local activeIds: { [string]: boolean } = {}
		for userIdStr, meters in pairs(snapshot) do
			activeIds[userIdStr] = true
			local pin = getOrCreatePin(userIdStr)
			if pin then
				pin.TargetMeters = meters
			end
		end
		-- Remove departed players
		for userIdStr, pin in pairs(playerPins) do
			if not activeIds[userIdStr] then
				pin.Frame:Destroy()
				playerPins[userIdStr] = nil
			end
		end
	end)

	-- Built-In Instant Shift Lock (Left Shift) + Clean Clip Mode (H)
	UserInputService.InputBegan:Connect(function(input: InputObject, processed: boolean)
		if processed then
			return
		end
		if input.KeyCode == Enum.KeyCode.LeftShift then
			shiftLockOn = not shiftLockOn
			UserInputService.MouseBehavior = if shiftLockOn
				then Enum.MouseBehavior.LockCenter
				else Enum.MouseBehavior.Default
			if crosshairDot then
				crosshairDot.Visible = shiftLockOn
			end
			HudController.ShowToast(if shiftLockOn then "Shift Lock ON" else "Shift Lock OFF", "Info")
		elseif input.KeyCode == Enum.KeyCode.H and topBar then
			clipMode = not clipMode
			topBar.Visible = not clipMode
			HudController.ShowToast(if clipMode then "Clip Mode ON (Press H to restore)" else "Clip Mode OFF", "Info")
		end
	end)

	RunService.RenderStepped:Connect(function(dt: number)
		-- Enforce smooth camera orbit speed & built-in Shift Lock orientation
		UserInputService.MouseDeltaSensitivity = 0.25
		local charNow = localPlayer.Character
		local humNow = if charNow then charNow:FindFirstChildOfClass("Humanoid") else nil
		local rootNow = if charNow then charNow:FindFirstChild("HumanoidRootPart") else nil
		local cam = workspace.CurrentCamera
		if shiftLockOn and humNow and rootNow and rootNow:IsA("BasePart") and cam then
			humNow.AutoRotate = false
			local lookFlat = Vector3.new(cam.CFrame.LookVector.X, 0, cam.CFrame.LookVector.Z)
			if lookFlat.Magnitude > 0.01 then
				rootNow.CFrame = CFrame.lookAt(rootNow.Position, rootNow.Position + lookFlat.Unit)
			end
		elseif humNow and not humNow.AutoRotate then
			humNow.AutoRotate = true
		end

		if timerLabel then
			local runElapsed = math.max(0, os.clock() - runStartClock)
			local mins = math.floor(runElapsed / 60)
			local secs = runElapsed % 60
			timerLabel.Text = string.format("%02d:%04.1f", mins, secs)
		end

		-- Update local altitude, zone readout, and local pin at 60 FPS
		local character = localPlayer.Character
		local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
		if root and root:IsA("BasePart") then
			local meters = GameConfig.StudsToMeters(root.Position.Y)
			local rounded = math.floor(meters)
			if altitudeLabel then
				altitudeLabel.Text = `{rounded}m`
			end
			if zoneLabel then
				local zone = GameConfig.GetZoneForMeters(meters)
				zoneLabel.Text = `ZONE {zone.Id} · {zone.Name}`
			end
			local localPin = getOrCreatePin(tostring(localPlayer.UserId))
			if localPin then
				localPin.TargetMeters = meters
			end
			if localPinBadge then
				localPinBadge.Text = `{rounded}m`
			end
			if railFill then
				local norm = math.clamp(meters / GameConfig.Tower.MaxMeters, 0, 1)
				railFill.Size = UDim2.fromScale(1, norm)
			end
		end

		-- Smoothly lerp all player avatar pins on the Altitude Rail
		local lerpAlpha = math.clamp(dt * 12, 0, 1)
		for _, pin in pairs(playerPins) do
			pin.CurrentMeters += (pin.TargetMeters - pin.CurrentMeters) * lerpAlpha
			local norm = math.clamp(pin.CurrentMeters / GameConfig.Tower.MaxMeters, 0, 1)
			pin.Frame.Position = UDim2.fromScale(0.5, 1 - norm)
		end

		-- Draw Soft Amethyst tether link between local player and partner on the rail
		if partnerLine then
			local localPin = playerPins[tostring(localPlayer.UserId)]
			local partnerPin = if partnerUserId then playerPins[tostring(partnerUserId)] else nil
			if localPin and partnerPin then
				local y1 = localPin.Frame.Position.Y.Scale
				local y2 = partnerPin.Frame.Position.Y.Scale
				local topY = math.min(y1, y2)
				local span = math.abs(y2 - y1)
				partnerLine.Visible = true
				partnerLine.Position = UDim2.fromScale(0.5, topY)
				partnerLine.Size = UDim2.new(0, 3, span, 0)
			else
				partnerLine.Visible = false
			end
		end
	end)
end

function HudController.GetScreenGui(): ScreenGui?
	return screenGui
end

return HudController
