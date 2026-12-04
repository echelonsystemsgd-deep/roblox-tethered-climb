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

type StageDef = StageTypes.StageDef
type ObstacleDef = StageTypes.ObstacleDef

export type PlayerTowerState = {
	Stage: number,
	Coins: number,
	HighestMeters: number,
	LastSafeCFrame: CFrame,
	LastBounceTime: number,
	FallNotified: boolean,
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

local TowerService = {}

local towerFolder: Folder? = nil
local stages: { StageDef } = {}
local checkpointCFrames: { [number]: CFrame } = {}
local playerStates: { [Player]: PlayerTowerState } = {}
local playerTroves: { [Player]: Trove.Trove } = {}

local movingPlatforms: { MovingPlatformRuntime } = {}
local spinningBeams: { SpinningBeamRuntime } = {}
local coinMultiplierProvider: ((Player) -> number)? = nil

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

	-- Main Obsidian Courtyard Deck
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

	-- Warm architectural uplift light at the base courtyard
	local baseLight = Instance.new("PointLight")
	baseLight.Color = GameConfig.Colors.SoftAmethyst
	baseLight.Brightness = 2.2
	baseLight.Range = 60
	baseLight.Parent = deck

	-- Central Sky Beacon Spire (draws the player's eye straight up the 500m tower)
	local spireHeight = 560
	local spire = createArchitecturalPart(
		"CentralSpire",
		Vector3.new(10, spireHeight, 10),
		CFrame.new(0, baseY + (spireHeight * 0.5) - 4, 0),
		Color3.fromRGB(40, 28, 66),
		Enum.Material.SmoothPlastic,
		baseFolder
	)
	spire.CanCollide = true

	-- Glowing Amethyst Energy Core inside Spire
	local core = createArchitecturalPart(
		"SpireEnergyCore",
		Vector3.new(2.2, spireHeight + 40, 2.2),
		CFrame.new(0, baseY + (spireHeight * 0.5) + 16, 0),
		GameConfig.Colors.SoftAmethyst,
		Enum.Material.Neon,
		baseFolder
	)
	core.CanCollide = false

	-- Architectural Ring Accents every 70 studs up the Central Spire
	for y = 35, 525, 70 do
		local ring = createArchitecturalPart(
			`SpireRing_{y}`,
			Vector3.new(14, 1.2, 14),
			CFrame.new(0, baseY + y, 0),
			GameConfig.Colors.ChampagneGold,
			Enum.Material.Neon,
			baseFolder
		)
		ring.CanCollide = false
		local ringLight = Instance.new("PointLight")
		ringLight.Color = GameConfig.Colors.ChampagneGold
		ringLight.Brightness = 1.6
		ringLight.Range = 48
		ringLight.Parent = ring
	end

	-- Remove default Baseplate if present so the abyss below feels dramatic
	local existingBaseplate = Workspace:FindFirstChild("Baseplate")
	if existingBaseplate and existingBaseplate:IsA("BasePart") then
		existingBaseplate:Destroy()
	end

	-- Remove default SpawnLocation and place ours facing Stage 1's first jump & the Spire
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
			GameConfig.Colors.SoftAmethyst,
			Enum.Material.Neon,
			parent
		)
		part:SetAttribute("SafeLedge", true)
		applyTrim(part, GameConfig.Colors.ChampagneGold)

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
				local vel = root.AssemblyLinearVelocity
				root.AssemblyLinearVelocity = Vector3.new(vel.X, bouncePower, vel.Z)

				local state = playerStates[player]
				if state then
					state.LastBounceTime = now
				end
				Net.GetEvent("PlayJuiceEvent"):FireClient(player, "Bounce", part.Position)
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
		table.insert(spinningBeams, {
			Part = part,
			Pivot = cf,
			Speed = def.SpinSpeed or 1.4,
		})

		local hitDebounce: { [Player]: number } = {}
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
			if hitDebounce[player] and (now - hitDebounce[player]) < 0.55 then
				return
			end
			local root = character:FindFirstChild("HumanoidRootPart")
			if root and root:IsA("BasePart") then
				hitDebounce[player] = now
				local pushDir = (root.Position - part.Position)
				local flatDir = Vector3.new(pushDir.X, 0, pushDir.Z)
				if flatDir.Magnitude < 0.1 then
					flatDir = Vector3.new(1, 0, 0)
				end
				root.AssemblyLinearVelocity = flatDir.Unit * 42 + Vector3.new(0, 18, 0)
				Net.GetEvent("PlayJuiceEvent"):FireClient(player, "HitHazard", root.Position)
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
	end
end

local function buildStageCheckpoint(stage: StageDef, parent: Instance)
	local zoneTheme = GameConfig.Zones[stage.ZoneId] or GameConfig.Zones[1]
	local cf = CFrame.new(stage.CheckpointPosition)
	local pad = createArchitecturalPart(
		`Checkpoint_{stage.StageNumber}`,
		stage.CheckpointSize,
		cf,
		GameConfig.Colors.MidnightPurple,
		Enum.Material.Slate,
		parent
	)
	pad:SetAttribute("SafeLedge", true)
	pad:SetAttribute("CheckpointStage", stage.StageNumber)
	applyTrim(pad, zoneTheme.TrimColor)

	-- Floating architectural stage marker
	local billboard = Instance.new("BillboardGui")
	billboard.Name = "StageSign"
	billboard.Size = UDim2.fromOffset(160, 44)
	billboard.StudsOffset = Vector3.new(0, 6.5, 0)
	billboard.AlwaysOnTop = false
	billboard.MaxDistance = 120
	billboard.Parent = pad

	local label = Instance.new("TextLabel")
	label.BackgroundColor3 = GameConfig.Colors.Obsidian
	label.BackgroundTransparency = 0.2
	label.Size = UDim2.fromScale(1, 1)
	label.Font = Enum.Font.GothamBold
	label.TextColor3 = GameConfig.Colors.ChampagneGold
	label.TextScaled = true
	label.Text = `STAGE {stage.StageNumber}  ·  {stage.StageNumber * 10}m`
	label.Parent = billboard

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 6)
	corner.Parent = label

	local stroke = Instance.new("UIStroke")
	stroke.Color = GameConfig.Colors.ChampagneGold
	stroke.Transparency = 0.45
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
	Net.GetEvent("PlayerProgressUpdated"):FireClient(player, {
		Stage = state.Stage,
		Coins = state.Coins,
		HighestMeters = math.floor(state.HighestMeters),
		TotalStages = #stages,
	})
end

function TowerService.SetCoinMultiplierProvider(fn: (Player) -> number)
	coinMultiplierProvider = fn
end

function TowerService.GetPlayerState(player: Player): PlayerTowerState?
	return playerStates[player]
end

function TowerService.GetLastSafeCFrame(player: Player): CFrame
	local state = playerStates[player]
	if state then
		return state.LastSafeCFrame
	end
	return checkpointCFrames[0]
end

function TowerService.GetCheckpointCFrame(stageNumber: number): CFrame
	return checkpointCFrames[stageNumber] or checkpointCFrames[0]
end

function TowerService.TryReachStage(player: Player, targetStage: number, title: string)
	local state = playerStates[player]
	if not state then
		return
	end
	-- Sequential progression integrity: only unlock next stage
	if targetStage ~= state.Stage + 1 then
		return
	end

	state.Stage = targetStage
	state.LastSafeCFrame = checkpointCFrames[targetStage] or state.LastSafeCFrame

	local baseReward = GameConfig.Economy.CheckpointBaseCoins + (targetStage * GameConfig.Economy.StageCoinScale)
	local mult = if coinMultiplierProvider then coinMultiplierProvider(player) else 1
	local earned = math.floor(baseReward * mult)
	state.Coins += earned

	sendProgress(player)
	Net.GetEvent("PlayJuiceEvent"):FireClient(player, "Checkpoint", targetStage, earned, title)
end

local function setupCharacter(player: Player, character: Model)
	local root = character:WaitForChild("HumanoidRootPart", 10)
	if not root or not root:IsA("BasePart") then
		return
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
		LastSafeCFrame = checkpointCFrames[0] or CFrame.new(34, GameConfig.Tower.BaseY + 4, -14),
		LastBounceTime = 0,
		FallNotified = false,
	}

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
	for _, stage in ipairs(Zone1) do
		table.insert(stages, stage)
	end
	for _, stage in ipairs(Zone2) do
		table.insert(stages, stage)
	end
	buildTower()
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

		-- Animate moving platforms with velocity transfer for smooth player riding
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

		-- Animate spinning sweeper beams
		for _, sb in ipairs(spinningBeams) do
			if sb.Part.Parent then
				sb.Part.CFrame = sb.Pivot * CFrame.Angles(0, elapsed * sb.Speed, 0)
			end
		end

		-- Track safe ledges, high-altitude falls, and void respawns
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

			-- Record verified safe ledge when grounded and settled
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
				and (state.LastSafeCFrame.Position.Y - root.Position.Y) > GameConfig.Tower.FallSaveTriggerStuds
			then
				state.FallNotified = true
				Net.GetEvent("PlayJuiceEvent"):FireClient(player, "BigFall", meters)
			end

			-- Void safety respawn to current checkpoint
			if root.Position.Y < GameConfig.Tower.VoidRespawnY then
				local respawnCF = checkpointCFrames[state.Stage] or checkpointCFrames[0]
				root.AssemblyLinearVelocity = Vector3.zero
				root.CFrame = respawnCF
				state.LastSafeCFrame = respawnCF
				state.FallNotified = false
			end
		end

		-- Broadcast live Altitude Rail snapshot at ~10 Hz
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
