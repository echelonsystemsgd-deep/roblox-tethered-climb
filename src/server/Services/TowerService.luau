--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared.Config.GameConfig)
local Net = require(Shared.Net)
local Trove = require(Shared.Trove)
local StageTypes = require(Shared.Stages.StageTypes)
local Zone1 = require(Shared.Stages.Zone1)
local Zone2 = require(Shared.Stages.Zone2)
local Zone3 = require(Shared.Stages.Zone3)
local Zone4 = require(Shared.Stages.Zone4)
local Zone5 = require(Shared.Stages.Zone5)

local Services = script.Parent
local DataService = require(Services.DataService)
local AnalyticsService = require(Services.AnalyticsService)

type StageDef = StageTypes.StageDef
type ObstacleDef = StageTypes.ObstacleDef

export type PlayerTowerState = {
	Stage: number,
	Coins: number,
	HighestMeters: number,
	LastSafeCFrame: CFrame,
	RewindTargetCFrame: CFrame?,
	RewindExpiresAt: number,
	LastBounceTime: number,
	FallNotified: boolean,
	RunStartTime: number,
}

type MovingPlatformRuntime = {
	Part: BasePart,
	Origin: CFrame,
	Offset: Vector3,
	Period: number,
}

type SpinningBeamRuntime = {
	Part: BasePart,
	Pivot: CFrame,
	Speed: number,
}

type PendulumRuntime = {
	Pivot: CFrame,
	ArmLength: number,
	SwingAngleRad: number,
	Period: number,
	Bob: BasePart,
	Rod: BasePart,
}

local TowerService = {}

local towerFolder: Folder? = nil
local stages: { StageDef } = {}
local checkpointCFrames: { [number]: CFrame } = {}
local playerStates: { [Player]: PlayerTowerState } = {}
local playerTroves: { [Player]: Trove.Trove } = {}

local movingPlatforms: { MovingPlatformRuntime } = {}
local spinningBeams: { SpinningBeamRuntime } = {}
local pendulums: { PendulumRuntime } = {}

local coinMultiplierProvider: ((Player) -> number)? = nil
local checkpointLockProvider: ((Player) -> boolean)? = nil
local midFallCallback: ((Player, number) -> ())? = nil
local tetherCheckProvider: ((Player) -> boolean)? = nil
local summitCallback: ((Player, number, number) -> ())? = nil
local teleportGraceCallback: ((Player, number) -> ())? = nil

local DCO_TIERS = {
	{ MaxStage = 5, Name = "EFFORTLESS", Color = Color3.fromRGB(110, 231, 183) },
	{ MaxStage = 10, Name = "EASY", Color = Color3.fromRGB(162, 230, 120) },
	{ MaxStage = 15, Name = "MEDIUM", Color = Color3.fromRGB(245, 224, 102) },
	{ MaxStage = 20, Name = "HARD", Color = Color3.fromRGB(245, 175, 72) },
	{ MaxStage = 25, Name = "DIFFICULT", Color = Color3.fromRGB(240, 120, 72) },
	{ MaxStage = 30, Name = "CHALLENGING", Color = Color3.fromRGB(235, 87, 108) },
	{ MaxStage = 35, Name = "INTENSE", Color = Color3.fromRGB(205, 92, 224) },
	{ MaxStage = 44, Name = "REMORSELESS", Color = Color3.fromRGB(183, 148, 246) },
	{ MaxStage = 50, Name = "SOVEREIGN", Color = Color3.fromRGB(212, 175, 55) },
}

local function getDcoTier(stageNum: number): (string, Color3)
	for _, tier in ipairs(DCO_TIERS) do
		if stageNum <= tier.MaxStage then
			return tier.Name, tier.Color
		end
	end
	return "SOVEREIGN", GameConfig.Colors.ChampagneGold
end

local function applyTrim(parent: BasePart, trimColor: Color3)
	local trim = Instance.new("Part")
	trim.Name = "GoldTrim"
	trim.Anchored = true
	trim.CanCollide = false
	trim.Material = Enum.Material.Neon
	trim.Color = trimColor
	trim.Size = Vector3.new(parent.Size.X + 0.16, 0.22, parent.Size.Z + 0.16)
	trim.CFrame = parent.CFrame * CFrame.new(0, (parent.Size.Y * 0.5) - 0.12, 0)
	trim.Parent = parent

	local weld = Instance.new("WeldConstraint")
	weld.Part0 = parent
	weld.Part1 = trim
	weld.Parent = trim
	trim.Anchored = parent.Anchored
end

local function eliminateCharacter(character: Model)
	-- Respect 1.5s protection ForceField after Instant Save rewind
	if character:FindFirstChildOfClass("ForceField") then
		return
	end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local root = character:FindFirstChild("HumanoidRootPart")
	if not (humanoid and humanoid.Health > 0) then
		return
	end
	local player = Players:GetPlayerFromCharacter(character)
	humanoid.Health = 0
	if player and root and root:IsA("BasePart") then
		Net.GetEvent("PlayJuiceEvent"):FireClient(player, "HitHazard", root.Position)
	end
end

local function createArchitecturalPart(
	name: string,
	size: Vector3,
	cframe: CFrame,
	color: Color3,
	material: Enum.Material,
	parent: Instance
): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored = true
	part.CanCollide = true
	part.Size = size
	part.CFrame = cframe
	part.Color = color
	part.Material = material
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Parent = parent
	return part
end

local function buildObsidianBase(root: Folder)
	local baseFolder = Instance.new("Folder")
	baseFolder.Name = "ObsidianBase"
	baseFolder.Parent = root

	local baseY = GameConfig.Tower.BaseY

	local deck = createArchitecturalPart(
		"ObsidianDeck",
		Vector3.new(92, 4, 92),
		CFrame.new(0, baseY - 2, 0),
		Color3.fromRGB(36, 30, 52),
		Enum.Material.Slate,
		baseFolder
	)
	deck:SetAttribute("SafeLedge", true)
	applyTrim(deck, GameConfig.Colors.ChampagneGold)

	local baseLight = Instance.new("PointLight")
	baseLight.Color = GameConfig.Colors.SoftAmethyst
	baseLight.Brightness = 2.2
	baseLight.Range = 60
	baseLight.Parent = deck

	-- Full 500m Central Sky Beacon Spire (1,780 studs tall!)
	local spireHeight = 1780
	local spire = createArchitecturalPart(
		"CentralSpire",
		Vector3.new(10, spireHeight, 10),
		CFrame.new(0, baseY + (spireHeight * 0.5) - 4, 0),
		Color3.fromRGB(40, 28, 66),
		Enum.Material.SmoothPlastic,
		baseFolder
	)
	spire.CanCollide = true

	local core = createArchitecturalPart(
		"SpireEnergyCore",
		Vector3.new(2.2, spireHeight + 40, 2.2),
		CFrame.new(0, baseY + (spireHeight * 0.5) + 16, 0),
		GameConfig.Colors.SoftAmethyst,
		Enum.Material.Neon,
		baseFolder
	)
	core.CanCollide = false

	-- Architectural Champagne Gold Ring Accents every 105 studs (30m) up to 500m
	for y = 35, 1740, 105 do
		local ring = createArchitecturalPart(
			`SpireRing_{y}`,
			Vector3.new(14, 1.4, 14),
			CFrame.new(0, baseY + y, 0),
			GameConfig.Colors.ChampagneGold,
			Enum.Material.Neon,
			baseFolder
		)
		ring.CanCollide = false
	end

	local existingBaseplate = Workspace:FindFirstChild("Baseplate")
	if existingBaseplate and existingBaseplate:IsA("BasePart") then
		existingBaseplate:Destroy()
	end

	for _, child in ipairs(Workspace:GetChildren()) do
		if child:IsA("SpawnLocation") then
			child:Destroy()
		end
	end

	local spawnPos = Vector3.new(34, baseY + 0.5, -12)
	local lookTarget = Vector3.new(24, baseY + 8, 18)

	local spawnLoc = Instance.new("SpawnLocation")
	spawnLoc.Name = "ObsidianSpawn"
	spawnLoc.Anchored = true
	spawnLoc.CanCollide = true
	spawnLoc.Size = Vector3.new(12, 1, 12)
	spawnLoc.Color = Color3.fromRGB(48, 36, 76)
	spawnLoc.Material = Enum.Material.SmoothPlastic
	spawnLoc.Neutral = true
	spawnLoc.Duration = 0
	spawnLoc.CFrame = CFrame.lookAt(spawnPos, lookTarget)
	spawnLoc.Parent = baseFolder
	applyTrim(spawnLoc, GameConfig.Colors.ChampagneGold)

	local spawnLight = Instance.new("PointLight")
	spawnLight.Color = GameConfig.Colors.ChampagneGold
	spawnLight.Brightness = 2.0
	spawnLight.Range = 36
	spawnLight.Parent = spawnLoc

	checkpointCFrames[0] = CFrame.lookAt(Vector3.new(34, baseY + 4, -12), Vector3.new(24, baseY + 6, 18))
end

local function buildObstacle(def: ObstacleDef, zoneId: number, parent: Instance)
	local zoneTheme = GameConfig.Zones[zoneId] or GameConfig.Zones[1]
	local rotY = math.rad(def.RotationY or 0)
	local cf = CFrame.new(def.Position) * CFrame.Angles(0, rotY, 0)

	if def.Kind == "StaticLedge" then
		local part =
			createArchitecturalPart("StaticLedge", def.Size, cf, zoneTheme.PrimaryColor, Enum.Material.Slate, parent)
		part:SetAttribute("SafeLedge", true)
		applyTrim(part, zoneTheme.TrimColor)
	elseif def.Kind == "IceLedge" then
		local part =
			createArchitecturalPart("IceLedge", def.Size, cf, Color3.fromRGB(148, 188, 245), Enum.Material.Ice, parent)
		part.CustomPhysicalProperties = PhysicalProperties.new(0.7, 0.04, 0.1, 100, 1)
		part:SetAttribute("SafeLedge", true)
		applyTrim(part, GameConfig.Colors.SoftAmethyst)
	elseif def.Kind == "MovingPlatform" then
		local part = createArchitecturalPart(
			"MovingPlatform",
			def.Size,
			cf,
			GameConfig.Colors.MidnightPurple,
			Enum.Material.SmoothPlastic,
			parent
		)
		applyTrim(part, GameConfig.Colors.SoftAmethyst)
		table.insert(movingPlatforms, {
			Part = part,
			Origin = cf,
			Offset = def.MoveOffset or Vector3.new(0, 0, 10),
			Period = def.MovePeriod or 4.0,
		})
	elseif def.Kind == "BouncePad" then
		local part = createArchitecturalPart(
			"BouncePad",
			def.Size,
			cf,
			Color3.fromRGB(122, 82, 214),
			Enum.Material.SmoothPlastic,
			parent
		)
		part:SetAttribute("SafeLedge", true)
		applyTrim(part, GameConfig.Colors.ChampagneGold)

		local padGlow = createArchitecturalPart(
			"BouncePadCore",
			Vector3.new(def.Size.X * 0.55, 0.25, def.Size.Z * 0.55),
			cf * CFrame.new(0, def.Size.Y * 0.5 + 0.08, 0),
			GameConfig.Colors.SoftAmethyst,
			Enum.Material.Neon,
			part
		)
		padGlow.CanCollide = false

		local bouncePower = def.BouncePower or 85
		local cooldowns: { [Player]: number } = {}
		part.Touched:Connect(function(hit: BasePart)
			local character = hit.Parent
			if not character then
				return
			end
			local player = Players:GetPlayerFromCharacter(character)
			if not player then
				return
			end
			local now = os.clock()
			if cooldowns[player] and (now - cooldowns[player]) < 0.45 then
				return
			end
			local root = character:FindFirstChild("HumanoidRootPart")
			if root and root:IsA("BasePart") then
				cooldowns[player] = now
				local state = playerStates[player]
				if state then
					state.LastBounceTime = now
				end
				-- Client owns character physics: deliver authoritative bounce power to client for instant launch
				Net.GetEvent("PlayJuiceEvent"):FireClient(player, "Bounce", part.Position, bouncePower)
			end
		end)
	elseif def.Kind == "SpinningBeam" then
		local part = createArchitecturalPart(
			"SpinningBeam",
			def.Size,
			cf,
			GameConfig.Colors.DangerRed,
			Enum.Material.Neon,
			parent
		)
		part.CanCollide = false
		table.insert(spinningBeams, {
			Part = part,
			Pivot = cf,
			Speed = def.SpinSpeed or 1.4,
		})

		part.Touched:Connect(function(hit: BasePart)
			local character = hit.Parent
			if character and character:IsA("Model") and Players:GetPlayerFromCharacter(character) then
				eliminateCharacter(character)
			end
		end)
	elseif def.Kind == "DisappearingTile" then
		local part = createArchitecturalPart(
			"DisappearingTile",
			def.Size,
			cf,
			GameConfig.Colors.SoftAmethyst,
			Enum.Material.Glass,
			parent
		)
		part.Transparency = 0.25
		local fadeDelay = def.FadeDelay or 0.6
		local respawnDelay = def.RespawnDelay or 2.5
		local active = false

		part.Touched:Connect(function(hit: BasePart)
			if active then
				return
			end
			local character = hit.Parent
			if not character or not Players:GetPlayerFromCharacter(character) then
				return
			end
			active = true
			part.Color = GameConfig.Colors.DangerRed
			task.delay(fadeDelay, function()
				if not part.Parent then
					return
				end
				part.CanCollide = false
				part.Transparency = 0.88
				task.delay(respawnDelay, function()
					if not part.Parent then
						return
					end
					part.Color = GameConfig.Colors.SoftAmethyst
					part.Transparency = 0.25
					part.CanCollide = true
					active = false
				end)
			end)
		end)
	elseif def.Kind == "PendulumHazard" then
		local armLength = def.ArmLength or 12
		local rod = createArchitecturalPart(
			"PendulumRod",
			Vector3.new(0.45, armLength, 0.45),
			cf * CFrame.new(0, -armLength * 0.5, 0),
			GameConfig.Colors.ChampagneGold,
			Enum.Material.Metal,
			parent
		)
		rod.CanCollide = false

		local bob = createArchitecturalPart(
			"PendulumBob",
			def.Size,
			cf * CFrame.new(0, -armLength, 0),
			GameConfig.Colors.DangerRed,
			Enum.Material.Neon,
			parent
		)
		bob.Shape = Enum.PartType.Ball
		bob.CanCollide = false

		table.insert(pendulums, {
			Pivot = cf,
			ArmLength = armLength,
			SwingAngleRad = math.rad(def.SwingAngleDeg or 42),
			Period = def.SwingPeriod or 2.5,
			Bob = bob,
			Rod = rod,
		})

		bob.Touched:Connect(function(hit: BasePart)
			local character = hit.Parent
			if character and character:IsA("Model") and Players:GetPlayerFromCharacter(character) then
				eliminateCharacter(character)
			end
		end)
	elseif def.Kind == "WindZone" then
		local windForce = def.WindForce or Vector3.new(25, 0, 0)
		local zone = createArchitecturalPart(
			"WindZone",
			def.Size,
			cf,
			Color3.fromRGB(144, 196, 255),
			Enum.Material.SmoothPlastic,
			parent
		)
		zone.CanCollide = false
		zone.Transparency = 0.88
		-- Tag for client-side network-owned wind physics
		zone:SetAttribute("IsWindZone", true)
		zone:SetAttribute("WindForce", windForce)

		local emitter = Instance.new("ParticleEmitter")
		emitter.Color = ColorSequence.new(Color3.fromRGB(185, 220, 255))
		emitter.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.35),
			NumberSequenceKeypoint.new(1, 1),
		})
		emitter.Size = NumberSequence.new(0.25)
		emitter.Lifetime = NumberRange.new(0.45, 0.8)
		emitter.Rate = 24
		emitter.Speed = NumberRange.new(16, 26)
		emitter.Parent = zone
	elseif def.Kind == "DuoSwitchBridge" then
		-- Base platform with two Duo pads + automatic Solo bypass pad so solo players are never soft-locked
		local basePad =
			createArchitecturalPart("DuoBridgeDeck", def.Size, cf, zoneTheme.PrimaryColor, Enum.Material.Slate, parent)
		basePad:SetAttribute("SafeLedge", true)
		applyTrim(basePad, GameConfig.Colors.ChampagneGold)

		local switchPad = createArchitecturalPart(
			"DuoSwitchPad",
			Vector3.new(4, 0.4, 4),
			cf * CFrame.new(0, def.Size.Y * 0.5 + 0.2, 0),
			GameConfig.Colors.SoftAmethyst,
			Enum.Material.Neon,
			parent
		)
		switchPad.CanCollide = false

		local bridge = createArchitecturalPart(
			"EnergyBridge",
			Vector3.new(5, 0.6, 12),
			cf * CFrame.new(0, 0.2, 10),
			GameConfig.Colors.ChampagneGold,
			Enum.Material.Neon,
			parent
		)
		bridge.Transparency = 0.78
		bridge.CanCollide = false

		local bridgeActive = false
		switchPad.Touched:Connect(function(hit: BasePart)
			if bridgeActive then
				return
			end
			local character = hit.Parent
			if not character then
				return
			end
			local player = Players:GetPlayerFromCharacter(character)
			if not player then
				return
			end
			bridgeActive = true
			local isSolo = tetherCheckProvider == nil or not tetherCheckProvider(player)
			switchPad.Color = GameConfig.Colors.SuccessMint
			bridge.Transparency = 0.12
			bridge.CanCollide = true
			-- Solo bypass stays open slightly longer (6s) for fair solo climbing
			task.delay(if isSolo then 6.0 else 4.5, function()
				if bridge.Parent then
					bridge.Transparency = 0.78
					bridge.CanCollide = false
					switchPad.Color = GameConfig.Colors.SoftAmethyst
					bridgeActive = false
				end
			end)
		end)
	elseif def.Kind == "WraparoundWall" then
		-- Classic DCO skill obstacle: narrow platform with a vertical glass wall to Shift-Lock wrap around!
		local ledge = createArchitecturalPart(
			"WraparoundLedge",
			def.Size,
			cf,
			zoneTheme.PrimaryColor,
			Enum.Material.Slate,
			parent
		)
		ledge:SetAttribute("SafeLedge", true)
		applyTrim(ledge, zoneTheme.TrimColor)

		local wall = createArchitecturalPart(
			"WraparoundBlocker",
			Vector3.new(def.Size.X * 0.72, 9.5, 1.4),
			cf * CFrame.new(0, 5.5, 0),
			GameConfig.Colors.SoftAmethyst,
			Enum.Material.Glass,
			parent
		)
		wall.Transparency = 0.25
		applyTrim(wall, GameConfig.Colors.ChampagneGold)
	elseif def.Kind == "Headhitter" then
		-- Classic DCO timed jump under a low architectural obsidian beam
		local ledge = createArchitecturalPart(
			"HeadhitterLedge",
			def.Size,
			cf,
			zoneTheme.PrimaryColor,
			Enum.Material.Slate,
			parent
		)
		ledge:SetAttribute("SafeLedge", true)
		applyTrim(ledge, zoneTheme.TrimColor)

		local beam = createArchitecturalPart(
			"HeadhitterBeam",
			Vector3.new(def.Size.X, 1.4, 3.2),
			cf * CFrame.new(0, 6.4, 0),
			GameConfig.Colors.Obsidian,
			Enum.Material.SmoothPlastic,
			parent
		)
		applyTrim(beam, GameConfig.Colors.DangerRed)
	elseif def.Kind == "TrussClimb" then
		-- Glowing gilded climbable TrussPart vertical ascent
		local truss = Instance.new("TrussPart")
		truss.Name = "GildedTruss"
		truss.Anchored = true
		truss.CanCollide = true
		truss.Size = Vector3.new(2, def.Size.Y, 2)
		truss.CFrame = cf
		truss.Color = GameConfig.Colors.ChampagneGold
		truss.Material = Enum.Material.Metal
		truss.Parent = parent
	end
end

local function buildStageCheckpoint(stage: StageDef, parent: Instance)
	local zoneTheme = GameConfig.Zones[stage.ZoneId] or GameConfig.Zones[1]
	local cf = CFrame.new(stage.CheckpointPosition)
	local pad = createArchitecturalPart(
		`Checkpoint_{stage.StageNumber}`,
		stage.CheckpointSize,
		cf,
		if stage.IsSummit then Color3.fromRGB(58, 42, 78) else GameConfig.Colors.MidnightPurple,
		Enum.Material.Slate,
		parent
	)
	pad:SetAttribute("SafeLedge", true)
	pad:SetAttribute("CheckpointStage", stage.StageNumber)
	applyTrim(pad, zoneTheme.TrimColor)

	if stage.IsSummit then
		-- 500m Champagne Gold Summit Crown Pedestal!
		local pedestal = createArchitecturalPart(
			"SummitCrownPedestal",
			Vector3.new(8, 5, 8),
			cf * CFrame.new(0, 4, 0),
			GameConfig.Colors.Obsidian,
			Enum.Material.Slate,
			parent
		)
		applyTrim(pedestal, GameConfig.Colors.ChampagneGold)

		local crown = createArchitecturalPart(
			"SummitCrown",
			Vector3.new(4, 1.4, 4),
			cf * CFrame.new(0, 8.2, 0) * CFrame.Angles(0, 0, math.rad(90)),
			GameConfig.Colors.ChampagneGold,
			Enum.Material.Neon,
			parent
		)
		crown.Shape = Enum.PartType.Cylinder
		crown.CanCollide = false

		local summitLight = Instance.new("PointLight")
		summitLight.Color = GameConfig.Colors.ChampagneGold
		summitLight.Brightness = 4
		summitLight.Range = 60
		summitLight.Parent = crown
	end

	local billboard = Instance.new("BillboardGui")
	billboard.Name = "StageSign"
	billboard.Size = if stage.IsSummit then UDim2.fromOffset(250, 52) else UDim2.fromOffset(136, 34)
	billboard.StudsOffset = if stage.IsSummit then Vector3.new(0, 12, 0) else Vector3.new(0, 5.2, 0)
	billboard.AlwaysOnTop = false
	billboard.MaxDistance = 85
	billboard.Parent = pad

	local tierName, tierColor = getDcoTier(stage.StageNumber)
	local label = Instance.new("TextLabel")
	label.BackgroundColor3 = GameConfig.Colors.Obsidian
	label.BackgroundTransparency = 0.16
	label.Size = UDim2.fromScale(1, 1)
	label.Font = Enum.Font.GothamBold
	label.TextColor3 = tierColor
	label.TextScaled = true
	label.Text = if stage.IsSummit then "500m CHAMPAGNE SUMMIT" else `STAGE {stage.StageNumber} · {tierName}`
	label.Parent = billboard

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 6)
	corner.Parent = label

	local stroke = Instance.new("UIStroke")
	stroke.Color = GameConfig.Colors.ChampagneGold
	stroke.Transparency = 0.4
	stroke.Thickness = 1
	stroke.Parent = label

	checkpointCFrames[stage.StageNumber] = cf * CFrame.new(0, 4.5, 0)

	pad.Touched:Connect(function(hit: BasePart)
		local character = hit.Parent
		if not character then
			return
		end
		local player = Players:GetPlayerFromCharacter(character)
		if not player then
			return
		end
		TowerService.TryReachStage(player, stage.StageNumber, stage.Title)
	end)
end

local function buildTower()
	local existing = Workspace:FindFirstChild("TetheredTower")
	if existing then
		existing:Destroy()
	end

	local root = Instance.new("Folder")
	root.Name = "TetheredTower"
	root.Parent = Workspace
	towerFolder = root

	buildObsidianBase(root)

	for _, stage in ipairs(stages) do
		local stageFolder = Instance.new("Folder")
		stageFolder.Name = `Stage_{string.format("%02d", stage.StageNumber)}`
		stageFolder.Parent = root

		for _, obstacle in ipairs(stage.Obstacles) do
			buildObstacle(obstacle, stage.ZoneId, stageFolder)
		end
		buildStageCheckpoint(stage, stageFolder)
	end
end

local function sendProgress(player: Player)
	local state = playerStates[player]
	if not state then
		return
	end
	local mult = if coinMultiplierProvider then coinMultiplierProvider(player) else 1
	Net.GetEvent("PlayerProgressUpdated"):FireClient(player, {
		Stage = state.Stage,
		Coins = state.Coins,
		HighestMeters = math.floor(state.HighestMeters),
		TotalStages = #stages,
		CoinMultiplier = mult,
	})
end

function TowerService.SetCoinMultiplierProvider(fn: (Player) -> number)
	coinMultiplierProvider = fn
end

function TowerService.SetCheckpointLockProvider(fn: (Player) -> boolean)
	checkpointLockProvider = fn
end

function TowerService.SetMidFallCallback(fn: (Player, number) -> ())
	midFallCallback = fn
end

function TowerService.SetTetherCheckProvider(fn: (Player) -> boolean)
	tetherCheckProvider = fn
end

function TowerService.SetSummitCallback(fn: (Player, number, number) -> ())
	summitCallback = fn
end

function TowerService.SetTeleportGraceCallback(fn: (Player, number) -> ())
	teleportGraceCallback = fn
end

function TowerService.SyncCoins(player: Player, newCoins: number)
	local state = playerStates[player]
	if state then
		state.Coins = newCoins
		sendProgress(player)
	end
end

function TowerService.GetLastBounceTime(player: Player): number
	local state = playerStates[player]
	return if state then state.LastBounceTime else 0
end

function TowerService.ResetClimb(player: Player)
	local state = playerStates[player]
	if not state then
		return
	end
	state.Stage = 0
	state.RunStartTime = os.clock()
	state.LastSafeCFrame = checkpointCFrames[0]
	state.FallNotified = false
	if teleportGraceCallback then
		teleportGraceCallback(player, 2.5)
	end
	local character = player.Character
	local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
	if root and root:IsA("BasePart") then
		root.AssemblyLinearVelocity = Vector3.zero
		root.CFrame = checkpointCFrames[0]
	end
	sendProgress(player)
end

function TowerService.GetPlayerState(player: Player): PlayerTowerState?
	return playerStates[player]
end

function TowerService.GetCurrentStage(player: Player): number
	local state = playerStates[player]
	return if state then state.Stage else 0
end

function TowerService.GetMaxStage(): number
	return #stages
end

function TowerService.GetLastSafeCFrame(player: Player): CFrame
	local state = playerStates[player]
	if state then
		return state.LastSafeCFrame
	end
	return checkpointCFrames[0]
end

function TowerService.IsPlayerFalling(player: Player): boolean
	local state = playerStates[player]
	return state ~= nil and state.FallNotified == true
end

function TowerService.RewindPlayerToSafe(player: Player): boolean
	local state = playerStates[player]
	local character = player.Character
	if not (state and character) then
		return false
	end
	local root = character:FindFirstChild("HumanoidRootPart")
	if not (root and root:IsA("BasePart")) then
		return false
	end

	-- Use the locked high-altitude fall origin so touching the ground before clicking Save never overwrites it!
	local targetCF = if state.RewindTargetCFrame and os.clock() <= state.RewindExpiresAt
		then state.RewindTargetCFrame
		else state.LastSafeCFrame
	local destCF = targetCF * CFrame.new(0, 2.5, 0)

	if teleportGraceCallback then
		teleportGraceCallback(player, 2.5)
	end
	root.AssemblyLinearVelocity = Vector3.zero
	character:PivotTo(destCF)
	state.LastSafeCFrame = targetCF
	state.RewindTargetCFrame = nil
	state.RewindExpiresAt = 0
	state.FallNotified = false

	-- 1.5s protection forcefield on rewind
	local ff = Instance.new("ForceField")
	ff.Visible = false
	ff.Parent = character
	task.delay(1.5, function()
		if ff.Parent then
			ff:Destroy()
		end
	end)

	-- Tell client to zero velocity immediately on client-owned HumanoidRootPart
	Net.GetEvent("PlayJuiceEvent"):FireClient(player, "Rewind", destCF)
	return true
end

function TowerService.ForceAdvanceStage(player: Player): boolean
	local state = playerStates[player]
	if not state or state.Stage >= #stages - 1 then
		return false
	end
	local nextStage = state.Stage + 1
	local cf = checkpointCFrames[nextStage]
	if not cf then
		return false
	end

	state.Stage = nextStage
	state.LastSafeCFrame = cf
	state.FallNotified = false

	local profile = DataService.GetProfile(player)
	if profile and nextStage > profile.HighestStage then
		profile.HighestStage = nextStage
		DataService.SyncToClient(player)
	end

	if teleportGraceCallback then
		teleportGraceCallback(player, 2.5)
	end
	local character = player.Character
	local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
	if root and root:IsA("BasePart") then
		root.AssemblyLinearVelocity = Vector3.zero
		root.CFrame = cf
	end

	sendProgress(player)
	return true
end

function TowerService.TryReachStage(player: Player, targetStage: number, title: string)
	local state = playerStates[player]
	if not state then
		return
	end
	if targetStage ~= state.Stage + 1 then
		return
	end

	state.Stage = targetStage
	state.LastSafeCFrame = checkpointCFrames[targetStage] or state.LastSafeCFrame

	local baseReward = GameConfig.Economy.CheckpointBaseCoins + (targetStage * GameConfig.Economy.StageCoinScale)
	if targetStage == #stages then
		baseReward += 500 -- Summit Clear Bonus!
	end

	local mult = if coinMultiplierProvider then coinMultiplierProvider(player) else 1
	local earned = math.floor(baseReward * mult)
	state.Coins += earned

	local profile = DataService.GetProfile(player)
	if profile then
		profile.Coins = state.Coins
		if targetStage > profile.HighestStage then
			profile.HighestStage = targetStage
		end
		if targetStage == #stages then
			profile.Summits += 1
			local runDuration = math.floor((os.clock() - state.RunStartTime) * 10) / 10
			if profile.BestSummitSeconds == nil or runDuration < profile.BestSummitSeconds then
				profile.BestSummitSeconds = runDuration
			end
			AnalyticsService.LogFunnelStep(player, "SummitReached")
			if summitCallback then
				summitCallback(player, profile.Summits, runDuration)
			end
			Net.GetEvent("ToastNotification")
				:FireAllClients(`@{player.DisplayName} CONQUERED THE 500m SUMMIT in {runDuration}s!`, "Success")
		end
		DataService.SyncToClient(player)
	end

	AnalyticsService.LogCoinFlow(
		player,
		true,
		earned,
		state.Coins,
		Enum.AnalyticsEconomyTransactionType.Gameplay,
		`Stage_{targetStage}`
	)

	if targetStage == 1 then
		AnalyticsService.LogFunnelStep(player, "Stage1Reached")
	elseif targetStage == 10 then
		AnalyticsService.LogFunnelStep(player, "Stage10Reached")
	end

	sendProgress(player)
	Net.GetEvent("PlayJuiceEvent"):FireClient(player, "Checkpoint", targetStage, earned, title)
end

local function setupCharacter(player: Player, character: Model)
	local root = character:WaitForChild("HumanoidRootPart", 10)
	local humanoid = character:WaitForChild("Humanoid", 10)
	if not (root and root:IsA("BasePart")) then
		return
	end
	if humanoid and humanoid:IsA("Humanoid") then
		-- Snappy, forgiving R6/R15 platforming feel (~8 studs max jump height for 5.8-stud steps)
		humanoid.WalkSpeed = 15
		humanoid.UseJumpPower = true
		humanoid.JumpPower = 56
	end

	local state = playerStates[player]
	if not state then
		return
	end

	local spawnCF = checkpointCFrames[state.Stage] or checkpointCFrames[0]
	task.defer(function()
		if root.Parent then
			root.CFrame = spawnCF
			state.LastSafeCFrame = spawnCF
		end
	end)
end

local function onPlayerAdded(player: Player)
	local trove = Trove.new()
	playerTroves[player] = trove

	playerStates[player] = {
		Stage = 0,
		Coins = 0,
		HighestMeters = 0,
		LastSafeCFrame = checkpointCFrames[0] or CFrame.new(34, GameConfig.Tower.BaseY + 4, -12),
		RewindTargetCFrame = nil,
		RewindExpiresAt = 0,
		LastBounceTime = 0,
		FallNotified = false,
		RunStartTime = os.clock(),
	}

	-- Hydrate persisted Coins and optional Checkpoint Lock stage once DataService finishes loading
	task.spawn(function()
		local deadline = os.clock() + 10
		while not DataService.IsLoaded(player) and player.Parent and os.clock() < deadline do
			task.wait(0.1)
		end
		local profile = DataService.GetProfile(player)
		local state = playerStates[player]
		if profile and state then
			state.Coins = profile.Coins
			if checkpointLockProvider and checkpointLockProvider(player) and profile.HighestStage > 0 then
				state.Stage = math.min(profile.HighestStage, #stages)
				local lockedCF = checkpointCFrames[state.Stage]
				if lockedCF then
					state.LastSafeCFrame = lockedCF
					local character = player.Character
					local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
					if root and root:IsA("BasePart") then
						root.CFrame = lockedCF
					end
				end
			end
			sendProgress(player)
		end
	end)

	trove:Connect(player.CharacterAdded, function(character: Model)
		setupCharacter(player, character)
	end)

	if player.Character then
		setupCharacter(player, player.Character)
	end

	task.defer(function()
		sendProgress(player)
	end)
end

local function onPlayerRemoving(player: Player)
	local trove = playerTroves[player]
	if trove then
		trove:Clean()
		playerTroves[player] = nil
	end
	playerStates[player] = nil
	Net.ClearPlayer(player)
end

function TowerService.Init()
	table.clear(stages)
	for _, list in ipairs({ Zone1, Zone2, Zone3, Zone4, Zone5 }) do
		for _, stage in ipairs(list) do
			table.insert(stages, stage)
		end
	end
	buildTower()

	Net.GetEvent("RestartClimb").OnServerEvent:Connect(function(player: Player)
		if not Net.CheckRateLimit(player, "RestartClimb", 2.0) then
			return
		end
		local state = playerStates[player]
		if not state then
			return
		end
		state.Stage = 0
		state.RunStartTime = os.clock()
		state.LastSafeCFrame = checkpointCFrames[0]
		state.FallNotified = false
		local character = player.Character
		local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
		if root and root:IsA("BasePart") then
			root.AssemblyLinearVelocity = Vector3.zero
			root.CFrame = checkpointCFrames[0]
		end
		sendProgress(player)
		Net.GetEvent("ToastNotification"):FireClient(player, "Climb reset to 0m — Speedrun Timer started!", "Info")
	end)
end

function TowerService.Start()
	Players.PlayerAdded:Connect(onPlayerAdded)
	Players.PlayerRemoving:Connect(onPlayerRemoving)
	for _, player in ipairs(Players:GetPlayers()) do
		onPlayerAdded(player)
	end

	local elapsed = 0
	local snapshotAccum = 0

	RunService.Heartbeat:Connect(function(dt: number)
		elapsed += dt
		snapshotAccum += dt

		-- Animate moving platforms
		for _, mp in ipairs(movingPlatforms) do
			if mp.Part.Parent then
				local prevPos = mp.Part.Position
				local alpha = math.sin((elapsed / mp.Period) * math.pi * 2) * 0.5 + 0.5
				local targetCF = mp.Origin * CFrame.new(mp.Offset * (alpha - 0.5) * 2)
				mp.Part.CFrame = targetCF
				if dt > 0 then
					mp.Part.AssemblyLinearVelocity = (targetCF.Position - prevPos) / dt
				end
			end
		end

		-- Animate spinning sweeper lasers + guaranteed spatial kill check (Anchored CFrame moves can skip .Touched)
		for _, sb in ipairs(spinningBeams) do
			if sb.Part.Parent then
				sb.Part.CFrame = sb.Pivot * CFrame.Angles(0, elapsed * sb.Speed, 0)
			end
		end

		-- Animate swinging pendulum hazards
		for _, pend in ipairs(pendulums) do
			if pend.Bob.Parent and pend.Rod.Parent then
				local angle = math.sin((elapsed / pend.Period) * math.pi * 2) * pend.SwingAngleRad
				local swingCF = pend.Pivot * CFrame.Angles(0, 0, angle)
				pend.Rod.CFrame = swingCF * CFrame.new(0, -pend.ArmLength * 0.5, 0)
				pend.Bob.CFrame = swingCF * CFrame.new(0, -pend.ArmLength, 0)
			end
		end

		-- Guaranteed spatial overlap check for lethal lasers & pendulums against every alive player
		for player in pairs(playerStates) do
			local character = player.Character
			if not character or character:FindFirstChildOfClass("ForceField") then
				continue
			end
			local root = character:FindFirstChild("HumanoidRootPart")
			local humanoid = character:FindFirstChildOfClass("Humanoid")
			if not (root and root:IsA("BasePart") and humanoid and humanoid.Health > 0) then
				continue
			end

			for _, sb in ipairs(spinningBeams) do
				if sb.Part.Parent and (sb.Part.Position - root.Position).Magnitude < 16 then
					local rel = sb.Part.CFrame:PointToObjectSpace(root.Position)
					local half = sb.Part.Size * 0.5 + Vector3.new(1.1, 2.2, 1.1)
					if math.abs(rel.X) <= half.X and math.abs(rel.Y) <= half.Y and math.abs(rel.Z) <= half.Z then
						eliminateCharacter(character)
						break
					end
				end
			end

			if humanoid.Health > 0 then
				for _, pend in ipairs(pendulums) do
					if
						pend.Bob.Parent
						and (pend.Bob.Position - root.Position).Magnitude <= (pend.Bob.Size.X * 0.5 + 1.8)
					then
						eliminateCharacter(character)
						break
					end
				end
			end
		end

		-- Track safe ledges, lateral wind gusts, mid-fall Instant Save trigger, and void respawn
		for player, state in pairs(playerStates) do
			local character = player.Character
			if not character then
				continue
			end
			local root = character:FindFirstChild("HumanoidRootPart")
			local humanoid = character:FindFirstChildOfClass("Humanoid")
			if not (root and root:IsA("BasePart") and humanoid and humanoid.Health > 0) then
				continue
			end

			local meters = GameConfig.StudsToMeters(root.Position.Y)
			if meters > state.HighestMeters then
				state.HighestMeters = meters
			end

			if humanoid.FloorMaterial ~= Enum.Material.Air and math.abs(root.AssemblyLinearVelocity.Y) < 2 then
				local rayParams = RaycastParams.new()
				rayParams.FilterType = Enum.RaycastFilterType.Include
				if towerFolder then
					rayParams.FilterDescendantsInstances = { towerFolder }
				end
				local result = Workspace:Raycast(root.Position, Vector3.new(0, -6, 0), rayParams)
				if result and result.Instance:GetAttribute("SafeLedge") == true then
					state.LastSafeCFrame = root.CFrame
					state.FallNotified = false
				end
			elseif
				not state.FallNotified
				and state.LastSafeCFrame.Position.Y > (GameConfig.Tower.BaseY + 25)
				and (state.LastSafeCFrame.Position.Y - root.Position.Y) > GameConfig.Tower.FallSaveTriggerStuds
			then
				state.FallNotified = true
				-- Lock the high ledge CFrame for 6s so hitting the ground during the 4s Save prompt never overwrites it
				state.RewindTargetCFrame = state.LastSafeCFrame
				state.RewindExpiresAt = os.clock() + 6.0
				Net.GetEvent("PlayJuiceEvent"):FireClient(player, "BigFall", meters)
				if midFallCallback then
					midFallCallback(player, meters)
				end
			end

			if root.Position.Y < GameConfig.Tower.VoidRespawnY then
				local respawnCF = checkpointCFrames[state.Stage] or checkpointCFrames[0]
				root.AssemblyLinearVelocity = Vector3.zero
				root.CFrame = respawnCF
				state.LastSafeCFrame = respawnCF
				state.FallNotified = false
			end
		end

		if snapshotAccum >= 0.1 then
			snapshotAccum = 0
			local snapshot: { [string]: number } = {}
			for _, player in ipairs(Players:GetPlayers()) do
				local character = player.Character
				local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
				if root and root:IsA("BasePart") then
					snapshot[tostring(player.UserId)] = math.floor(GameConfig.StudsToMeters(root.Position.Y) * 10) / 10
				end
			end
			Net.GetEvent("AltitudeSnapshot"):FireAllClients(snapshot)
		end
	end)
end

return TowerService
