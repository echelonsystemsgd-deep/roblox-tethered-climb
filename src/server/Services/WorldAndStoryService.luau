--!strict

local Players = game:GetService("Players")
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

type AnimatedNpc = {
	Model: Model,
	Root: BasePart,
	Halo: BasePart?,
	BaseCF: CFrame,
	Phase: number,
	RightShoulder: Motor6D?,
	RightShoulderOrigin: CFrame?,
	Neck: Motor6D?,
	NeckOrigin: CFrame?,
}

type SkyGhostClimber = {
	Model: Model,
	Radius: number,
	BaseY: number,
	HeightSpan: number,
	AngleOffset: number,
	Speed: number,
	LeftShoulder: Motor6D?,
	RightShoulder: Motor6D?,
	LeftHip: Motor6D?,
	RightHip: Motor6D?,
}

local WorldAndStoryService = {}

local orbitMonoliths: { OrbitMonolith } = {}
local haloRings: { HaloRing } = {}
local animatedNpcs: { AnimatedNpc } = {}
local skyGhosts: { SkyGhostClimber } = {}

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

local function createStylizedR15Character(
	name: string,
	torsoColor: Color3,
	accentColor: Color3,
	isHologram: boolean
): Model?
	local desc = Instance.new("HumanoidDescription")
	desc.HeadColor = if isHologram then accentColor else Color3.fromRGB(36, 28, 54)
	desc.TorsoColor = torsoColor
	desc.LeftArmColor = torsoColor
	desc.RightArmColor = torsoColor
	desc.LeftLegColor = Color3.fromRGB(16, 12, 28)
	desc.RightLegColor = Color3.fromRGB(16, 12, 28)
	desc.DepthScale = 0.95
	desc.WidthScale = 0.95
	desc.HeightScale = if isHologram then 1.35 else 1.1
	desc.ProportionScale = 0.65

	local ok, model = pcall(function()
		return Players:CreateHumanoidModelFromDescription(desc, Enum.HumanoidRigType.R15)
	end)
	desc:Destroy()

	if not (ok and model and model:IsA("Model")) then
		return nil
	end

	model.Name = name
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
		humanoid.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	end

	for _, inst in ipairs(model:GetDescendants()) do
		if inst:IsA("BasePart") then
			inst.CanCollide = false
			inst.CastShadow = not isHologram
			if isHologram then
				inst.Material = Enum.Material.ForceField
				inst.Color = accentColor
				inst.Transparency = 0.25
			else
				inst.Material = Enum.Material.SmoothPlastic
			end
		end
	end

	local root = model:FindFirstChild("HumanoidRootPart")
	if root and root:IsA("BasePart") then
		root.Anchored = true
		model.PrimaryPart = root
	end

	return model
end

local function spawnCourtyardNpc(
	rootFolder: Folder,
	name: string,
	roleTitle: string,
	promptAction: string,
	remoteName: Net.RemoteName,
	position: Vector3,
	lookTarget: Vector3,
	torsoColor: Color3,
	accentColor: Color3,
	phase: number
)
	local baseY = GameConfig.Tower.BaseY

	-- Gilded Obsidian Plinth
	local plinth = makePart(
		`{name}_Plinth`,
		Vector3.new(6.2, 1.2, 6.2),
		CFrame.new(position.X, baseY + 0.6, position.Z),
		GameConfig.Colors.Obsidian,
		Enum.Material.Slate,
		rootFolder,
		true
	)
	makePart(
		`{name}_PlinthTrim`,
		Vector3.new(6.5, 0.25, 6.5),
		CFrame.new(position.X, baseY + 1.25, position.Z),
		accentColor,
		Enum.Material.Neon,
		plinth,
		false
	)

	local model = createStylizedR15Character(name, torsoColor, accentColor, false)
	if not model then
		return
	end
	model.Parent = rootFolder

	local root = model:FindFirstChild("HumanoidRootPart")
	if not (root and root:IsA("BasePart")) then
		return
	end

	local standCF = CFrame.lookAt(
		Vector3.new(position.X, baseY + 4.4, position.Z),
		Vector3.new(lookTarget.X, baseY + 4.4, lookTarget.Z)
	)
	model:PivotTo(standCF)

	-- Floating Sovereign Crown Halo above NPC Head
	local head = model:FindFirstChild("Head")
	local halo: BasePart? = nil
	if head and head:IsA("BasePart") then
		local h = makePart(
			"NpcHalo",
			Vector3.new(2.0, 0.22, 2.0),
			head.CFrame * CFrame.new(0, 1.2, 0) * CFrame.Angles(0, 0, math.rad(90)),
			accentColor,
			Enum.Material.Neon,
			model,
			false
		)
		h.Shape = Enum.PartType.Cylinder
		halo = h

		-- Crisp Overhead Architectural Nameplate
		local tag = Instance.new("BillboardGui")
		tag.Size = UDim2.fromOffset(190, 42)
		tag.StudsOffset = Vector3.new(0, 2.8, 0)
		tag.MaxDistance = 75
		tag.Parent = head

		local lbl = Instance.new("TextLabel")
		lbl.Size = UDim2.fromScale(1, 1)
		lbl.BackgroundColor3 = GameConfig.Colors.Obsidian
		lbl.BackgroundTransparency = 0.16
		lbl.Font = Enum.Font.GothamBold
		lbl.TextColor3 = accentColor
		lbl.TextScaled = true
		lbl.Text = roleTitle
		lbl.Parent = tag

		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0, 6)
		corner.Parent = lbl

		local stroke = Instance.new("UIStroke")
		stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		stroke.Color = accentColor
		stroke.Thickness = 1
		stroke.Parent = lbl
	end

	-- 100% reliable interaction: BOTH ProximityPrompt (RequiresLineOfSight = false) AND ClickDetector!
	local promptHost = model:FindFirstChild("UpperTorso") or root
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = promptAction
	prompt.ObjectText = roleTitle
	prompt.HoldDuration = 0
	prompt.RequiresLineOfSight = false
	prompt.MaxActivationDistance = 22
	prompt.KeyboardKeyCode = Enum.KeyCode.F
	prompt.Parent = promptHost

	prompt.Triggered:Connect(function(player: Player)
		Net.GetEvent(remoteName):FireClient(player)
	end)

	local click = Instance.new("ClickDetector")
	click.MaxActivationDistance = 36
	click.Parent = model
	click.MouseClick:Connect(function(player: Player)
		Net.GetEvent(remoteName):FireClient(player)
	end)

	local rightUpperArm = model:FindFirstChild("RightUpperArm")
	local rightShoulder = if rightUpperArm then rightUpperArm:FindFirstChild("RightShoulder") else nil
	local neck = if head then head:FindFirstChild("Neck") else nil

	table.insert(animatedNpcs, {
		Model = model,
		Root = root,
		Halo = halo,
		BaseCF = standCF,
		Phase = phase,
		RightShoulder = if rightShoulder and rightShoulder:IsA("Motor6D") then rightShoulder else nil,
		RightShoulderOrigin = if rightShoulder and rightShoulder:IsA("Motor6D") then rightShoulder.C0 else nil,
		Neck = if neck and neck:IsA("Motor6D") then neck else nil,
		NeckOrigin = if neck and neck:IsA("Motor6D") then neck.C0 else nil,
	})
end

local function buildSkyGhostClimbers(root: Folder)
	local baseY = GameConfig.Tower.BaseY
	-- 6 Living Holographic R15 Climbers continuously ascending luminous arcs in the background sky!
	for i = 1, 6 do
		local color = if i % 2 == 0 then GameConfig.Colors.ChampagneGold else GameConfig.Colors.SoftAmethyst
		local ghost = createStylizedR15Character(`SkyGhostClimber_{i}`, color, color, true)
		if not ghost then
			continue
		end
		ghost.Parent = root

		local rootPart = ghost:FindFirstChild("HumanoidRootPart")
		if rootPart and rootPart:IsA("BasePart") then
			local trailAtt0 = Instance.new("Attachment")
			trailAtt0.Position = Vector3.new(0, 1.5, 0)
			trailAtt0.Parent = rootPart
			local trailAtt1 = Instance.new("Attachment")
			trailAtt1.Position = Vector3.new(0, -1.5, 0)
			trailAtt1.Parent = rootPart

			local trail = Instance.new("Trail")
			trail.Attachment0 = trailAtt0
			trail.Attachment1 = trailAtt1
			trail.Color = ColorSequence.new(color)
			trail.Lifetime = 1.4
			trail.LightEmission = 1
			trail.Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 0.2),
				NumberSequenceKeypoint.new(1, 1),
			})
			trail.Parent = rootPart
		end

		local lua = ghost:FindFirstChild("LeftUpperArm")
		local rua = ghost:FindFirstChild("RightUpperArm")
		local lul = ghost:FindFirstChild("LeftUpperLeg")
		local rul = ghost:FindFirstChild("RightUpperLeg")

		local ls = if lua then lua:FindFirstChild("LeftShoulder") else nil
		local rs = if rua then rua:FindFirstChild("RightShoulder") else nil
		local lh = if lul then lul:FindFirstChild("LeftHip") else nil
		local rh = if rul then rul:FindFirstChild("RightHip") else nil

		table.insert(skyGhosts, {
			Model = ghost,
			Radius = 52 + (i % 3) * 16,
			BaseY = baseY + 15 + ((i - 1) * 75),
			HeightSpan = 160,
			AngleOffset = (i / 6) * math.pi * 2,
			Speed = 0.24 + (i % 3) * 0.06,
			LeftShoulder = if ls and ls:IsA("Motor6D") then ls else nil,
			RightShoulder = if rs and rs:IsA("Motor6D") then rs else nil,
			LeftHip = if lh and lh:IsA("Motor6D") then lh else nil,
			RightHip = if rh and rh:IsA("Motor6D") then rh else nil,
		})
	end
end

local function buildAscensionArchBraziersAndTutorials(root: Folder)
	local baseY = GameConfig.Tower.BaseY

	-- Twin Obsidian Ascension Pillars framing Stage 1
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

	local signGui = Instance.new("BillboardGui")
	signGui.Size = UDim2.fromOffset(260, 56)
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

	-- Holographic In-World Micro-Tutorial Sign right at Stage 1 Start
	local tutAnchor = makePart(
		"TutorialHoloSign",
		Vector3.new(1, 1, 1),
		CFrame.new(34, baseY + 7, -2),
		GameConfig.Colors.SoftAmethyst,
		Enum.Material.Neon,
		root,
		false
	)
	tutAnchor.Transparency = 1
	local tutGui = Instance.new("BillboardGui")
	tutGui.Size = UDim2.fromOffset(290, 64)
	tutGui.MaxDistance = 65
	tutGui.Parent = tutAnchor

	local tutLbl = Instance.new("TextLabel")
	tutLbl.Size = UDim2.fromScale(1, 1)
	tutLbl.BackgroundColor3 = GameConfig.Colors.Obsidian
	tutLbl.BackgroundTransparency = 0.16
	tutLbl.Font = Enum.Font.GothamBold
	tutLbl.TextColor3 = GameConfig.Colors.CrispWhite
	tutLbl.TextWrapped = true
	tutLbl.TextSize = 13
	tutLbl.Text = "HOW TO CLIMB: [SHIFT] Lock Camera · [E] Anchor Catch Partner · [H] Clip Mode"
	tutLbl.Parent = tutGui

	local tutCorner = Instance.new("UICorner")
	tutCorner.CornerRadius = UDim.new(0, 6)
	tutCorner.Parent = tutLbl
	local tutStroke = Instance.new("UIStroke")
	tutStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	tutStroke.Color = GameConfig.Colors.SoftAmethyst
	tutStroke.Parent = tutLbl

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

	-- 8 Distant Vertical Horizon Aurora Skybeams
	for i = 1, 8 do
		local a = (i / 8) * math.pi * 2
		local beam = makePart(
			`HorizonAurora_{i}`,
			Vector3.new(4, 1900, 4),
			CFrame.new(math.cos(a) * 210, baseY + 900, math.sin(a) * 210),
			if i % 2 == 0 then GameConfig.Colors.SoftAmethyst else GameConfig.Colors.ChampagneGold,
			Enum.Material.Neon,
			root,
			false
		)
		beam.Transparency = 0.78
	end
end

local function buildOrbitingMonolithsAndSkyHalos(root: Folder)
	local baseY = GameConfig.Tower.BaseY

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
	table.clear(animatedNpcs)
	table.clear(skyGhosts)

	buildAscensionArchBraziersAndTutorials(root)
	buildOrbitingMonolithsAndSkyHalos(root)

	local spawnLook = Vector3.new(34, GameConfig.Tower.BaseY + 4, -12)
	-- 3 Real Dressed R15 Animated Courtyard NPCs!
	spawnCourtyardNpc(
		root,
		"TheWardenNPC",
		"THE WARDEN · LORE",
		"Speak to The Warden",
		"OpenWardenStory",
		Vector3.new(20, 0, -10),
		spawnLook,
		Color3.fromRGB(24, 16, 42),
		GameConfig.Colors.ChampagneGold,
		0
	)
	spawnCourtyardNpc(
		root,
		"TheArtificerNPC",
		"THE ARTIFICER · GEAR",
		"Open Gear & Skins Forge",
		"OpenShopModal",
		Vector3.new(20, 0, -2),
		spawnLook,
		Color3.fromRGB(40, 22, 68),
		GameConfig.Colors.SoftAmethyst,
		1.8
	)
	spawnCourtyardNpc(
		root,
		"TheHeraldNPC",
		"THE HERALD · CLANS & DUELS",
		"Open Clans & Competitions",
		"OpenSocialArena",
		Vector3.new(22, 0, -20),
		spawnLook,
		Color3.fromRGB(18, 28, 52),
		GameConfig.Colors.SuccessMint,
		3.6
	)

	buildSkyGhostClimbers(root)
end

function WorldAndStoryService.Start()
	local elapsed = 0
	RunService.Heartbeat:Connect(function(dt: number)
		elapsed += dt

		-- Animate monumental orbiting monoliths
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

		-- Animate 3 Dressed R15 Courtyard NPCs (subtle breathing, head turn, beckoning wave, spinning halo)
		for _, npc in ipairs(animatedNpcs) do
			if npc.Root.Parent then
				local p = elapsed + npc.Phase
				if npc.Halo and npc.Halo.Parent then
					local head = npc.Model:FindFirstChild("Head")
					if head and head:IsA("BasePart") then
						npc.Halo.CFrame = head.CFrame
							* CFrame.new(0, 1.2 + math.sin(p * 2.2) * 0.1, 0)
							* CFrame.Angles(0, p * 1.4, math.rad(90))
					end
				end
				if npc.Neck and npc.NeckOrigin then
					npc.Neck.C0 = npc.NeckOrigin * CFrame.Angles(math.sin(p * 1.4) * 0.06, math.sin(p * 0.8) * 0.24, 0)
				end
				if npc.RightShoulder and npc.RightShoulderOrigin then
					npc.RightShoulder.C0 = npc.RightShoulderOrigin
						* CFrame.Angles(math.sin(p * 2.0) * 0.18 + 0.15, 0, math.sin(p * 1.5) * 0.08)
				end
			end
		end

		-- Animate 6 Living Holographic Sky Ghost Climbers leaping up luminous spiral paths!
		for _, ghost in ipairs(skyGhosts) do
			if ghost.Model.Parent then
				local cycle = ((elapsed * ghost.Speed) + ghost.AngleOffset) % (math.pi * 2)
				local climbProgress = (cycle / (math.pi * 2))
				local y = ghost.BaseY
					+ (climbProgress * ghost.HeightSpan)
					+ math.abs(math.sin(elapsed * 4.5 + ghost.AngleOffset)) * 3.5
				local a = cycle * 2.5
				local pos = Vector3.new(math.cos(a) * ghost.Radius, y, math.sin(a) * ghost.Radius)
				local nextA = a + 0.1
				local lookPos = Vector3.new(math.cos(nextA) * ghost.Radius, y + 1.5, math.sin(nextA) * ghost.Radius)
				ghost.Model:PivotTo(CFrame.lookAt(pos, lookPos))

				-- Dynamic running/leaping limb swing
				local swing = math.sin(elapsed * 8.5 + ghost.AngleOffset) * 0.75
				if ghost.LeftShoulder then
					ghost.LeftShoulder.Transform = CFrame.Angles(swing, 0, 0)
				end
				if ghost.RightShoulder then
					ghost.RightShoulder.Transform = CFrame.Angles(-swing, 0, 0)
				end
				if ghost.LeftHip then
					ghost.LeftHip.Transform = CFrame.Angles(-swing * 0.85, 0, 0)
				end
				if ghost.RightHip then
					ghost.RightHip.Transform = CFrame.Angles(swing * 0.85, 0, 0)
				end
			end
		end
	end)
end

return WorldAndStoryService
