--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared.Config.GameConfig)
local Net = require(Shared.Net)

type OrbitMonolith = {
	Part: BasePart,
	Strip: BasePart,
	Radius: number,
	BaseY: number,
	AngleOffset: number,
	OrbitSpeed: number,
	BobSpeed: number,
}

type HaloRing = {
	Parts: { BasePart },
	CenterY: number,
	Radius: number,
	SpinSpeed: number,
}

type WardenRig = {
	Torso: BasePart,
	Head: BasePart,
	Halo: BasePart,
	BasePos: Vector3,
	Facing: Vector3,
}

local WorldAndStoryService = {}

local orbitMonoliths: { OrbitMonolith } = {}
local haloRings: { HaloRing } = {}
local wardenRig: WardenRig? = nil

local function makePart(
	name: string,
	size: Vector3,
	cf: CFrame,
	color: Color3,
	material: Enum.Material,
	parent: Instance,
	canCollide: boolean?
): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide = if canCollide == nil then true else canCollide
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = material
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end

local function buildAscensionArchAndBraziers(root: Folder)
	local baseY = GameConfig.Tower.BaseY

	-- Twin Obsidian Ascension Pillars framing the start of Stage 1
	local leftPillar = makePart(
		"ArchLeftPillar",
		Vector3.new(3.2, 20, 3.2),
		CFrame.new(25, baseY + 10, 4),
		Color3.fromRGB(32, 24, 48),
		Enum.Material.Slate,
		root,
		true
	)
	local rightPillar = makePart(
		"ArchRightPillar",
		Vector3.new(3.2, 20, 3.2),
		CFrame.new(41, baseY + 10, 4),
		Color3.fromRGB(32, 24, 48),
		Enum.Material.Slate,
		root,
		true
	)
	-- Crossbeam lintel
	local lintel = makePart(
		"ArchLintel",
		Vector3.new(20, 2.4, 3.6),
		CFrame.new(33, baseY + 20.5, 4),
		GameConfig.Colors.Obsidian,
		Enum.Material.Slate,
		root,
		false
	)
	makePart(
		"ArchGoldTrim",
		Vector3.new(20.4, 0.45, 3.9),
		CFrame.new(33, baseY + 21.8, 4),
		GameConfig.Colors.ChampagneGold,
		Enum.Material.Neon,
		root,
		false
	)

	-- Glowing Neon Sign above Ascension Arch
	local signGui = Instance.new("BillboardGui")
	signGui.Size = UDim2.fromOffset(240, 56)
	signGui.StudsOffset = Vector3.new(0, 4.5, 0)
	signGui.MaxDistance = 120
	signGui.Parent = lintel

	local signLabel = Instance.new("TextLabel")
	signLabel.Size = UDim2.fromScale(1, 1)
	signLabel.BackgroundColor3 = GameConfig.Colors.Obsidian
	signLabel.BackgroundTransparency = 0.14
	signLabel.Font = Enum.Font.GothamBold
	signLabel.TextColor3 = GameConfig.Colors.ChampagneGold
	signLabel.TextScaled = true
	signLabel.Text = "ASCEND · 500m CROWN"
	signLabel.Parent = signGui

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 6)
	corner.Parent = signLabel

	local stroke = Instance.new("UIStroke")
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Color = GameConfig.Colors.ChampagneGold
	stroke.Thickness = 1.5
	stroke.Parent = signLabel

	-- Subtle vertical gold strips on pillars
	for _, pillar in ipairs({ leftPillar, rightPillar }) do
		makePart(
			"PillarRune",
			Vector3.new(0.4, 18, 3.4),
			pillar.CFrame,
			GameConfig.Colors.SoftAmethyst,
			Enum.Material.Neon,
			pillar,
			false
		)
	end

	-- 4 Courtyard Corner Braziers with rising amethyst-gold flame particles
	local corners = {
		Vector3.new(-38, baseY + 3, -38),
		Vector3.new(38, baseY + 3, -38),
		Vector3.new(-38, baseY + 3, 38),
		Vector3.new(38, baseY + 3, 38),
	}
	for i, pos in ipairs(corners) do
		local brazier = makePart(
			`Brazier_{i}`,
			Vector3.new(4.5, 6, 4.5),
			CFrame.new(pos),
			Color3.fromRGB(28, 20, 44),
			Enum.Material.Slate,
			root,
			true
		)
		local ember = makePart(
			`BrazierCore_{i}`,
			Vector3.new(2.8, 1.2, 2.8),
			CFrame.new(pos + Vector3.new(0, 3.4, 0)),
			GameConfig.Colors.ChampagneGold,
			Enum.Material.Neon,
			brazier,
			false
		)
		local light = Instance.new("PointLight")
		light.Color = GameConfig.Colors.ChampagneGold
		light.Brightness = 2.4
		light.Range = 42
		light.Parent = ember

		local flame = Instance.new("ParticleEmitter")
		flame.Color = ColorSequence.new(GameConfig.Colors.ChampagneGold, GameConfig.Colors.SoftAmethyst)
		flame.Size = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1.4),
			NumberSequenceKeypoint.new(1, 0),
		})
		flame.Lifetime = NumberRange.new(1.2, 2.2)
		flame.Rate = 16
		flame.Speed = NumberRange.new(4, 9)
		flame.SpreadAngle = Vector2.new(18, 18)
		flame.LightEmission = 0.9
		flame.Parent = ember
	end
end

local function buildWardenNpc(root: Folder)
	local baseY = GameConfig.Tower.BaseY
	local npcPos = Vector3.new(22, baseY + 1.2, -10)
	local lookTarget = Vector3.new(34, baseY + 4, -12)

	-- Gilded Obsidian Plinth
	local plinth = makePart(
		"WardenPlinth",
		Vector3.new(6, 1.2, 6),
		CFrame.new(22, baseY + 0.6, -10),
		GameConfig.Colors.Obsidian,
		Enum.Material.Slate,
		root,
		true
	)
	makePart(
		"PlinthTrim",
		Vector3.new(6.3, 0.25, 6.3),
		CFrame.new(22, baseY + 1.25, -10),
		GameConfig.Colors.ChampagneGold,
		Enum.Material.Neon,
		plinth,
		false
	)

	-- Stylized Architectural Guardian NPC ("THE WARDEN")
	local npcFolder = Instance.new("Model")
	npcFolder.Name = "TheWardenNPC"
	npcFolder.Parent = root

	local baseCF =
		CFrame.lookAt(npcPos + Vector3.new(0, 3.2, 0), Vector3.new(lookTarget.X, npcPos.Y + 3.2, lookTarget.Z))

	local torso = makePart(
		"WardenTorso",
		Vector3.new(2.2, 3.4, 1.2),
		baseCF,
		GameConfig.Colors.Obsidian,
		Enum.Material.SmoothPlastic,
		npcFolder,
		true
	)
	makePart(
		"WardenChestRune",
		Vector3.new(0.45, 2.2, 1.26),
		baseCF,
		GameConfig.Colors.ChampagneGold,
		Enum.Material.Neon,
		torso,
		false
	)

	local head = makePart(
		"WardenHead",
		Vector3.new(1.5, 1.5, 1.5),
		baseCF * CFrame.new(0, 2.65, 0),
		Color3.fromRGB(28, 20, 44),
		Enum.Material.SmoothPlastic,
		npcFolder,
		false
	)
	-- Glowing Amethyst Visor Eyes
	makePart(
		"WardenVisor",
		Vector3.new(1.1, 0.28, 0.2),
		head.CFrame * CFrame.new(0, 0.12, -0.72),
		GameConfig.Colors.SoftAmethyst,
		Enum.Material.Neon,
		head,
		false
	)
	-- Floating Champagne-Gold Sovereign Halo
	local halo = makePart(
		"WardenHalo",
		Vector3.new(2.2, 0.28, 2.2),
		head.CFrame * CFrame.new(0, 1.25, 0) * CFrame.Angles(0, 0, math.rad(90)),
		GameConfig.Colors.ChampagneGold,
		Enum.Material.Neon,
		npcFolder,
		false
	)
	halo.Shape = Enum.PartType.Cylinder

	-- Nameplate Billboard
	local tag = Instance.new("BillboardGui")
	tag.Size = UDim2.fromOffset(180, 44)
	tag.StudsOffset = Vector3.new(0, 3.8, 0)
	tag.MaxDistance = 75
	tag.Parent = head

	local tagLbl = Instance.new("TextLabel")
	tagLbl.Size = UDim2.fromScale(1, 1)
	tagLbl.BackgroundColor3 = GameConfig.Colors.Obsidian
	tagLbl.BackgroundTransparency = 0.2
	tagLbl.Font = Enum.Font.GothamBold
	tagLbl.TextColor3 = GameConfig.Colors.ChampagneGold
	tagLbl.TextScaled = true
	tagLbl.Text = "THE WARDEN · LORE"
	tagLbl.Parent = tag

	local tCorner = Instance.new("UICorner")
	tCorner.CornerRadius = UDim.new(0, 6)
	tCorner.Parent = tagLbl

	-- Interactive ProximityPrompt -> opens Story & Guide Modal!
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Speak to The Warden"
	prompt.ObjectText = "Legend of the 500m Crown"
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = 16
	prompt.KeyboardKeyCode = Enum.KeyCode.F
	prompt.Parent = torso

	prompt.Triggered:Connect(function(player: Player)
		Net.GetEvent("OpenWardenStory"):FireClient(player)
	end)

	wardenRig = {
		Torso = torso,
		Head = head,
		Halo = halo,
		BasePos = npcPos + Vector3.new(0, 3.2, 0),
		Facing = Vector3.new(lookTarget.X, npcPos.Y + 3.2, lookTarget.Z),
	}
end

local function buildOrbitingMonolithsAndSkyHalos(root: Folder)
	local baseY = GameConfig.Tower.BaseY

	-- 18 Monumental Floating Obsidian Monoliths orbiting the 500m sky-tower
	for i = 1, 18 do
		local heightMeters = 25 + (i * 25)
		local y = baseY + (heightMeters * GameConfig.Tower.StudsPerMeter)
		local radius = 78 + ((i % 3) * 24)
		local angle = (i / 18) * math.pi * 2
		local h = 28 + ((i % 4) * 14)

		local monolith = makePart(
			`OrbitMonolith_{i}`,
			Vector3.new(7, h, 7),
			CFrame.new(math.cos(angle) * radius, y, math.sin(angle) * radius),
			Color3.fromRGB(26, 18, 44),
			Enum.Material.Slate,
			root,
			false
		)
		local stripColor = if i % 2 == 0 then GameConfig.Colors.ChampagneGold else GameConfig.Colors.SoftAmethyst
		local strip = makePart(
			`MonolithRune_{i}`,
			Vector3.new(1.1, h - 4, 7.3),
			monolith.CFrame,
			stripColor,
			Enum.Material.Neon,
			monolith,
			false
		)

		table.insert(orbitMonoliths, {
			Part = monolith,
			Strip = strip,
			Radius = radius,
			BaseY = y,
			AngleOffset = angle,
			OrbitSpeed = (if i % 2 == 0 then 1 else -1) * (0.04 + (i % 3) * 0.015),
			BobSpeed = 0.6 + (i % 4) * 0.2,
		})
	end

	-- 5 Massive Rotating Zone Sky-Gate Halo Rings at 100m, 200m, 300m, 400m, 500m
	local ringZones = { 100, 200, 300, 400, 500 }
	for idx, meters in ipairs(ringZones) do
		local y = baseY + (meters * GameConfig.Tower.StudsPerMeter)
		local r = 56
		local segs = 12
		local parts: { BasePart } = {}
		local color = if idx == 5 then GameConfig.Colors.ChampagneGold else GameConfig.Colors.SoftAmethyst

		for s = 1, segs do
			local a = (s / segs) * math.pi * 2
			local seg = makePart(
				`ZoneHalo_{meters}_{s}`,
				Vector3.new(14, 1.1, 1.4),
				CFrame.new(math.cos(a) * r, y, math.sin(a) * r) * CFrame.Angles(0, -a + math.pi * 0.5, 0),
				color,
				Enum.Material.Neon,
				root,
				false
			)
			table.insert(parts, seg)
		end

		table.insert(haloRings, {
			Parts = parts,
			CenterY = y,
			Radius = r,
			SpinSpeed = (if idx % 2 == 0 then 1 else -1) * 0.12,
		})
	end
end

function WorldAndStoryService.Init()
	local existing = Workspace:FindFirstChild("TetheredAtmosphereWorld")
	if existing then
		existing:Destroy()
	end
	local root = Instance.new("Folder")
	root.Name = "TetheredAtmosphereWorld"
	root.Parent = Workspace

	table.clear(orbitMonoliths)
	table.clear(haloRings)

	buildAscensionArchAndBraziers(root)
	buildWardenNpc(root)
	buildOrbitingMonolithsAndSkyHalos(root)
end

function WorldAndStoryService.Start()
	local elapsed = 0
	RunService.Heartbeat:Connect(function(dt: number)
		elapsed += dt

		-- Animate monumental orbiting monoliths in the background sky
		for _, m in ipairs(orbitMonoliths) do
			if m.Part.Parent then
				local a = m.AngleOffset + (elapsed * m.OrbitSpeed)
				local bobY = m.BaseY + math.sin(elapsed * m.BobSpeed + m.AngleOffset) * 4.5
				local cf = CFrame.new(math.cos(a) * m.Radius, bobY, math.sin(a) * m.Radius) * CFrame.Angles(0, -a, 0)
				m.Part.CFrame = cf
				m.Strip.CFrame = cf
			end
		end

		-- Rotate massive Zone Sky-Gate Halo Rings
		for _, ring in ipairs(haloRings) do
			local segs = #ring.Parts
			for s, part in ipairs(ring.Parts) do
				if part.Parent then
					local a = ((s / segs) * math.pi * 2) + (elapsed * ring.SpinSpeed)
					part.CFrame = CFrame.new(math.cos(a) * ring.Radius, ring.CenterY, math.sin(a) * ring.Radius)
						* CFrame.Angles(0, -a + math.pi * 0.5, 0)
				end
			end
		end

		-- Animate The Warden NPC (smooth hovering/breathing + spinning crown halo)
		if wardenRig and wardenRig.Torso.Parent then
			local hover = math.sin(elapsed * 2.1) * 0.35
			local baseCF = CFrame.lookAt(wardenRig.BasePos + Vector3.new(0, hover, 0), wardenRig.Facing)
			wardenRig.Torso.CFrame = baseCF
			wardenRig.Head.CFrame = baseCF
				* CFrame.new(0, 2.65, 0)
				* CFrame.Angles(0, math.sin(elapsed * 0.9) * 0.22, 0)
			wardenRig.Halo.CFrame = wardenRig.Head.CFrame
				* CFrame.new(0, 1.25 + math.cos(elapsed * 2.1) * 0.1, 0)
				* CFrame.Angles(0, elapsed * 1.4, math.rad(90))
		end
	end)
end

return WorldAndStoryService
