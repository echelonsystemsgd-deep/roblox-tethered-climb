--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared.Config.GameConfig)
local Net = require(Shared.Net)
local Trove = require(Shared.Trove)

local AnalyticsService = require(script.Parent.AnalyticsService)

type TetherPair = {
	PlayerA: Player,
	PlayerB: Player,
	IsFriendBonus: boolean,
	Trove: Trove.Trove,
	Rope: RopeConstraint?,
	Spring: SpringConstraint?,
	BeamPrimary: Beam?,
	BeamCore: Beam?,
	AttachmentA: Attachment?,
	AttachmentB: Attachment?,
	BasePrimaryColor: Color3,
	BaseSecondaryColor: Color3,
	LastCatchNotify: number,
}

type AnchorState = {
	Requested: boolean,
	Active: boolean,
	Stamina: number,
	AlignPos: AlignPosition?,
	Attachment: Attachment?,
	RingPart: Part?,
}

type PendingInvite = {
	Inviter: Player,
	Target: Player,
	ExpiresAt: number,
}

local TetherService = {}

local activePairs: { [Player]: TetherPair } = {}
local anchorStates: { [Player]: AnchorState } = {}
local pendingInvites: { [Player]: PendingInvite } = {} -- keyed by Target
local quickPairQueue: { Player } = {}
local ropeColorProvider: ((Player) -> (Color3?, Color3?))? = nil

function TetherService.SetRopeColorProvider(fn: (Player) -> (Color3?, Color3?))
	ropeColorProvider = fn
end

local function getRootAndHumanoid(player: Player): (BasePart?, Humanoid?)
	local character = player.Character
	if not character then
		return nil, nil
	end
	local root = character:FindFirstChild("HumanoidRootPart")
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if root and root:IsA("BasePart") and humanoid and humanoid.Health > 0 then
		return root, humanoid
	end
	return nil, nil
end

local function createDuoCrown(character: Model, pairTrove: Trove.Trove)
	local head = character:FindFirstChild("Head")
	if not (head and head:IsA("BasePart")) then
		return
	end

	local crown = Instance.new("Part")
	crown.Name = "DuoFriendCrown"
	crown.Size = Vector3.new(1.3, 0.35, 1.3)
	crown.Shape = Enum.PartType.Cylinder
	crown.Material = Enum.Material.Neon
	crown.Color = GameConfig.Colors.ChampagneGold
	crown.CanCollide = false
	crown.Massless = true
	crown.CFrame = head.CFrame * CFrame.new(0, 1.35, 0) * CFrame.Angles(0, 0, math.rad(90))
	crown.Parent = character

	local weld = Instance.new("WeldConstraint")
	weld.Part0 = head
	weld.Part1 = crown
	weld.Parent = crown

	pairTrove:Add(crown)
end

local function releaseAnchorBrace(player: Player)
	local state = anchorStates[player]
	if not state then
		return
	end
	state.Active = false
	if state.AlignPos then
		state.AlignPos:Destroy()
		state.AlignPos = nil
	end
	if state.Attachment then
		state.Attachment:Destroy()
		state.Attachment = nil
	end
	if state.RingPart then
		state.RingPart:Destroy()
		state.RingPart = nil
	end
end

local function engageAnchorBrace(player: Player, root: BasePart)
	local state = anchorStates[player]
	if not state or state.Active then
		return
	end

	local att = Instance.new("Attachment")
	att.Name = "AnchorBraceAttachment"
	att.Parent = root

	local align = Instance.new("AlignPosition")
	align.Name = "AnchorBraceAlign"
	align.Mode = Enum.PositionAlignmentMode.OneAttachment
	align.Attachment0 = att
	align.Position = root.Position
	align.MaxForce = GameConfig.Anchor.MaxBraceForce
	align.Responsiveness = GameConfig.Anchor.Responsiveness
	align.Parent = root

	-- Crisp champagne-gold architectural anchor ring at the player's feet
	local ring = Instance.new("Part")
	ring.Name = "AnchorFootRing"
	ring.Anchored = true
	ring.CanCollide = false
	ring.Material = Enum.Material.Neon
	ring.Color = GameConfig.Colors.ChampagneGold
	ring.Size = Vector3.new(5.2, 0.2, 5.2)
	ring.CFrame = CFrame.new(root.Position - Vector3.new(0, 2.8, 0))
	ring.Parent = workspace

	state.Attachment = att
	state.AlignPos = align
	state.RingPart = ring
	state.Active = true

	Net.GetEvent("AnchorFeedback"):FireClient(player, "Locked", state.Stamina / GameConfig.Anchor.MaxStaminaSeconds)
end

local function attachRopeToCharacters(pair: TetherPair)
	local rootA = select(1, getRootAndHumanoid(pair.PlayerA))
	local rootB = select(1, getRootAndHumanoid(pair.PlayerB))
	if not (rootA and rootB) then
		return
	end

	-- Clear prior rope instances if rebuilding on respawn
	if pair.Rope then
		pair.Rope:Destroy()
	end
	if pair.Spring then
		pair.Spring:Destroy()
	end
	if pair.BeamPrimary then
		pair.BeamPrimary:Destroy()
	end
	if pair.BeamCore then
		pair.BeamCore:Destroy()
	end
	if pair.AttachmentA then
		pair.AttachmentA:Destroy()
	end
	if pair.AttachmentB then
		pair.AttachmentB:Destroy()
	end

	local attA = Instance.new("Attachment")
	attA.Name = "TetherAttachmentA"
	attA.Parent = rootA

	local attB = Instance.new("Attachment")
	attB.Name = "TetherAttachmentB"
	attB.Parent = rootB

	local rope = Instance.new("RopeConstraint")
	rope.Name = "ElasticTetherRope"
	rope.Attachment0 = attA
	rope.Attachment1 = attB
	rope.Length = GameConfig.Tether.RopeLength
	rope.Restitution = 0.25
	rope.Visible = false
	rope.Parent = rootA

	-- Real engine-simulated SpringConstraint for smooth elastic tension damping across client-owned rigs
	local spring = Instance.new("SpringConstraint")
	spring.Name = "ElasticTetherSpring"
	spring.Attachment0 = attA
	spring.Attachment1 = attB
	spring.FreeLength = GameConfig.Tether.RopeLength * GameConfig.Tether.TensionStartRatio
	spring.Stiffness = 160
	spring.Damping = 32
	spring.MaxForce = 9000
	spring.LimitsEnabled = true
	spring.MinLength = 0
	spring.MaxLength = GameConfig.Tether.RopeLength
	spring.Visible = false
	spring.Parent = rootA
	pair.Trove:Add(spring)

	-- Dual-layered dark-luxury glowing tether beam (Amethyst aura + Champagne Gold core)
	local beamPrimary = Instance.new("Beam")
	beamPrimary.Name = "TetherBeamAura"
	beamPrimary.Attachment0 = attA
	beamPrimary.Attachment1 = attB
	beamPrimary.Color = ColorSequence.new(pair.BasePrimaryColor)
	beamPrimary.Width0 = 0.42
	beamPrimary.Width1 = 0.42
	beamPrimary.LightEmission = 0.85
	beamPrimary.FaceCamera = true
	beamPrimary.Segments = 16
	beamPrimary.CurveSize0 = 1.2
	beamPrimary.CurveSize1 = -1.2
	beamPrimary.Parent = rootA

	local beamCore = Instance.new("Beam")
	beamCore.Name = "TetherBeamCore"
	beamCore.Attachment0 = attA
	beamCore.Attachment1 = attB
	beamCore.Color = ColorSequence.new(pair.BaseSecondaryColor)
	beamCore.Width0 = 0.14
	beamCore.Width1 = 0.14
	beamCore.LightEmission = 1
	beamCore.FaceCamera = true
	beamCore.Segments = 16
	beamCore.Parent = rootA

	pair.AttachmentA = attA
	pair.AttachmentB = attB
	pair.Rope = rope
	pair.Spring = spring
	pair.BeamPrimary = beamPrimary
	pair.BeamCore = beamCore

	pair.Trove:Add(attA)
	pair.Trove:Add(attB)
	pair.Trove:Add(rope)
	pair.Trove:Add(beamPrimary)
	pair.Trove:Add(beamCore)

	if pair.IsFriendBonus then
		if pair.PlayerA.Character then
			createDuoCrown(pair.PlayerA.Character, pair.Trove)
		end
		if pair.PlayerB.Character then
			createDuoCrown(pair.PlayerB.Character, pair.Trove)
		end
	end
end

local function notifyTetherState(player: Player, partner: Player?, isFriendBonus: boolean)
	Net.GetEvent("TetherStateChanged"):FireClient(player, {
		Linked = partner ~= nil,
		PartnerUserId = if partner then partner.UserId else nil,
		PartnerName = if partner then partner.DisplayName else nil,
		IsFriendBonus = isFriendBonus,
	})
end

function TetherService.BreakTether(player: Player, reason: string?)
	local pair = activePairs[player]
	if not pair then
		return
	end

	local pA = pair.PlayerA
	local pB = pair.PlayerB

	releaseAnchorBrace(pA)
	releaseAnchorBrace(pB)

	activePairs[pA] = nil
	activePairs[pB] = nil
	pair.Trove:Clean()

	if pA.Parent then
		notifyTetherState(pA, nil, false)
		if reason then
			Net.GetEvent("ToastNotification"):FireClient(pA, reason, "Info")
		end
	end
	if pB.Parent then
		notifyTetherState(pB, nil, false)
		if reason then
			Net.GetEvent("ToastNotification"):FireClient(pB, reason, "Info")
		end
	end
end

function TetherService.CreateTether(playerA: Player, playerB: Player): boolean
	if playerA == playerB then
		return false
	end
	if activePairs[playerA] ~= nil or activePairs[playerB] ~= nil then
		return false
	end

	local rootA = select(1, getRootAndHumanoid(playerA))
	local rootB = select(1, getRootAndHumanoid(playerB))
	if not (rootA and rootB) then
		return false
	end

	-- Bring partner gently within rope range if slightly far on QuickPair
	if (rootA.Position - rootB.Position).Magnitude > GameConfig.Tether.RopeLength - 2 then
		rootB.CFrame = rootA.CFrame * CFrame.new(5, 0, 0)
	end

	local isFriend = false
	local ok, result = pcall(function()
		return playerA:IsFriendsWith(playerB.UserId)
	end)
	if ok and result == true then
		isFriend = true
	end

	local basePrimary = GameConfig.Colors.SoftAmethyst
	local baseSecondary = GameConfig.Colors.ChampagneGold
	if ropeColorProvider then
		local pA1, pA2 = ropeColorProvider(playerA)
		local pB1, pB2 = ropeColorProvider(playerB)
		if pA1 and pA2 then
			basePrimary = pA1
			baseSecondary = pA2
		elseif pB1 and pB2 then
			basePrimary = pB1
			baseSecondary = pB2
		end
	end

	local pairTrove = Trove.new()
	local pair: TetherPair = {
		PlayerA = playerA,
		PlayerB = playerB,
		IsFriendBonus = isFriend,
		Trove = pairTrove,
		Rope = nil,
		Spring = nil,
		BeamPrimary = nil,
		BeamCore = nil,
		AttachmentA = nil,
		AttachmentB = nil,
		BasePrimaryColor = basePrimary,
		BaseSecondaryColor = baseSecondary,
		LastCatchNotify = 0,
	}

	activePairs[playerA] = pair
	activePairs[playerB] = pair

	attachRopeToCharacters(pair)

	pairTrove:Connect(playerA.CharacterAdded, function()
		task.wait(0.25)
		if activePairs[playerA] == pair then
			attachRopeToCharacters(pair)
		end
	end)
	pairTrove:Connect(playerB.CharacterAdded, function()
		task.wait(0.25)
		if activePairs[playerB] == pair then
			attachRopeToCharacters(pair)
		end
	end)

	notifyTetherState(playerA, playerB, isFriend)
	notifyTetherState(playerB, playerA, isFriend)
	AnalyticsService.LogFunnelStep(playerA, "FirstTetherLinked")
	AnalyticsService.LogFunnelStep(playerB, "FirstTetherLinked")

	local bonusText = if isFriend then " (+25% FRIEND COINS + DUO CROWN)" else ""
	Net.GetEvent("ToastNotification"):FireClient(playerA, `Tethered with {playerB.DisplayName}!{bonusText}`, "Success")
	Net.GetEvent("ToastNotification"):FireClient(playerB, `Tethered with {playerA.DisplayName}!{bonusText}`, "Success")
	Net.GetEvent("PlayJuiceEvent"):FireClient(playerA, "TetherLinked")
	Net.GetEvent("PlayJuiceEvent"):FireClient(playerB, "TetherLinked")

	return true
end

function TetherService.GetCoinMultiplier(player: Player): number
	local pair = activePairs[player]
	if pair and pair.IsFriendBonus then
		return GameConfig.Tether.FriendCoinMultiplier
	end
	return 1.0
end

function TetherService.IsTethered(player: Player): boolean
	return activePairs[player] ~= nil
end

function TetherService.IsFriendTethered(player: Player): boolean
	local pair = activePairs[player]
	return pair ~= nil and pair.IsFriendBonus == true
end

function TetherService.GetPartner(player: Player): Player?
	local pair = activePairs[player]
	if not pair then
		return nil
	end
	if pair.PlayerA == player then
		return pair.PlayerB
	end
	return pair.PlayerA
end

function TetherService.ApplyRopeSkin(player: Player, primary: Color3?, secondary: Color3?)
	local pair = activePairs[player]
	if not pair then
		return
	end
	if primary then
		pair.BasePrimaryColor = primary
	end
	if secondary then
		pair.BaseSecondaryColor = secondary
	end
	if pair.BeamPrimary and primary then
		pair.BeamPrimary.Color = ColorSequence.new(primary)
	end
	if pair.BeamCore and secondary then
		pair.BeamCore.Color = ColorSequence.new(secondary)
	end
end

local function removeFromQuickPair(player: Player)
	for i = #quickPairQueue, 1, -1 do
		if quickPairQueue[i] == player then
			table.remove(quickPairQueue, i)
		end
	end
end

local function onRequestTether(player: Player, targetUserId: unknown)
	if not Net.CheckRateLimit(player, "RequestTether", 1.0) then
		return
	end
	if typeof(targetUserId) ~= "number" or targetUserId ~= targetUserId then
		return
	end
	if activePairs[player] ~= nil then
		Net.GetEvent("ToastNotification"):FireClient(player, "Untether first before linking with someone else.", "Warn")
		return
	end

	local target = Players:GetPlayerByUserId(targetUserId)
	if not target or target == player then
		return
	end
	if activePairs[target] ~= nil then
		Net.GetEvent("ToastNotification"):FireClient(player, `{target.DisplayName} is already tethered.`, "Warn")
		return
	end

	local rootA = select(1, getRootAndHumanoid(player))
	local rootB = select(1, getRootAndHumanoid(target))
	if not (rootA and rootB) then
		return
	end
	if (rootA.Position - rootB.Position).Magnitude > GameConfig.Tether.MaxInviteDistance then
		Net.GetEvent("ToastNotification"):FireClient(player, "Move closer to send a Tether Link.", "Warn")
		return
	end

	pendingInvites[target] = {
		Inviter = player,
		Target = target,
		ExpiresAt = os.clock() + GameConfig.Tether.InviteTimeoutSeconds,
	}

	Net.GetEvent("TetherInviteReceived"):FireClient(target, {
		InviterUserId = player.UserId,
		InviterName = player.DisplayName,
	})
	Net.GetEvent("ToastNotification"):FireClient(player, `Tether invite sent to {target.DisplayName}.`, "Info")
end

local function onRespondTether(player: Player, inviterUserId: unknown, accepted: unknown)
	if not Net.CheckRateLimit(player, "RespondTether", 0.4) then
		return
	end
	if typeof(inviterUserId) ~= "number" or typeof(accepted) ~= "boolean" then
		return
	end

	local invite = pendingInvites[player]
	if not invite or invite.Inviter.UserId ~= inviterUserId then
		return
	end
	pendingInvites[player] = nil

	if os.clock() > invite.ExpiresAt then
		Net.GetEvent("ToastNotification"):FireClient(player, "Tether invite expired.", "Warn")
		return
	end

	if accepted then
		removeFromQuickPair(invite.Inviter)
		removeFromQuickPair(player)
		TetherService.CreateTether(invite.Inviter, player)
	else
		if invite.Inviter.Parent then
			Net.GetEvent("ToastNotification")
				:FireClient(invite.Inviter, `{player.DisplayName} declined your invite.`, "Info")
		end
	end
end

local function onQuickPair(player: Player)
	if not Net.CheckRateLimit(player, "QuickPair", 1.0) then
		return
	end
	if activePairs[player] ~= nil then
		return
	end

	-- Remove stale entries
	for i = #quickPairQueue, 1, -1 do
		local queued = quickPairQueue[i]
		if not queued.Parent or activePairs[queued] ~= nil then
			table.remove(quickPairQueue, i)
		end
	end

	-- Toggle off if already waiting
	for i, queued in ipairs(quickPairQueue) do
		if queued == player then
			table.remove(quickPairQueue, i)
			Net.GetEvent("ToastNotification"):FireClient(player, "Left Quick Pair queue.", "Info")
			return
		end
	end

	if #quickPairQueue > 0 then
		local partner = table.remove(quickPairQueue, 1) :: Player
		TetherService.CreateTether(partner, player)
	else
		table.insert(quickPairQueue, player)
		Net.GetEvent("ToastNotification"):FireClient(player, "Searching for a climbing partner...", "Info")
	end
end

local function onSetAnchorState(player: Player, isAnchoring: unknown)
	if typeof(isAnchoring) ~= "boolean" then
		return
	end
	local state = anchorStates[player]
	if not state then
		return
	end
	state.Requested = isAnchoring
	if not isAnchoring and state.Active then
		releaseAnchorBrace(player)
		Net.GetEvent("AnchorFeedback")
			:FireClient(player, "Released", state.Stamina / GameConfig.Anchor.MaxStaminaSeconds)
	end
end

local function onPlayerAdded(player: Player)
	anchorStates[player] = {
		Requested = false,
		Active = false,
		Stamina = GameConfig.Anchor.MaxStaminaSeconds,
		AlignPos = nil,
		Attachment = nil,
		RingPart = nil,
	}
end

local function onPlayerRemoving(player: Player)
	removeFromQuickPair(player)
	pendingInvites[player] = nil
	TetherService.BreakTether(player, `{player.DisplayName} left the server.`)
	releaseAnchorBrace(player)
	anchorStates[player] = nil
end

function TetherService.Init()
	Net.GetEvent("RequestTether").OnServerEvent:Connect(onRequestTether)
	Net.GetEvent("RespondTether").OnServerEvent:Connect(onRespondTether)
	Net.GetEvent("Untether").OnServerEvent:Connect(function(player: Player)
		if Net.CheckRateLimit(player, "Untether", 0.5) then
			TetherService.BreakTether(player, "Tether disconnected.")
		end
	end)
	Net.GetEvent("QuickPair").OnServerEvent:Connect(onQuickPair)
	Net.GetEvent("SetAnchorState").OnServerEvent:Connect(onSetAnchorState)
end

function TetherService.Start()
	Players.PlayerAdded:Connect(onPlayerAdded)
	Players.PlayerRemoving:Connect(onPlayerRemoving)
	for _, player in ipairs(Players:GetPlayers()) do
		onPlayerAdded(player)
	end

	local anchorSyncAccum = 0
	RunService.Heartbeat:Connect(function(dt: number)
		anchorSyncAccum += dt
		local shouldSyncStamina = anchorSyncAccum >= 0.1
		if shouldSyncStamina then
			anchorSyncAccum = 0
		end

		-- 1. Update ANCHOR brace stamina & activation
		for player, state in pairs(anchorStates) do
			local isTethered = activePairs[player] ~= nil
			local root, humanoid = getRootAndHumanoid(player)
			local isGrounded = humanoid ~= nil and humanoid.FloorMaterial ~= Enum.Material.Air

			if state.Requested and isTethered and root and isGrounded then
				if not state.Active and state.Stamina >= GameConfig.Anchor.MinActivationStamina then
					engageAnchorBrace(player, root)
				end
				if state.Active then
					state.Stamina = math.max(0, state.Stamina - dt)
					if state.Stamina <= 0 then
						releaseAnchorBrace(player)
						Net.GetEvent("AnchorFeedback"):FireClient(player, "Exhausted", 0)
					elseif shouldSyncStamina then
						Net.GetEvent("AnchorFeedback")
							:FireClient(player, "Locked", state.Stamina / GameConfig.Anchor.MaxStaminaSeconds)
					end
				end
			else
				if state.Active then
					releaseAnchorBrace(player)
					Net.GetEvent("AnchorFeedback")
						:FireClient(player, "Released", state.Stamina / GameConfig.Anchor.MaxStaminaSeconds)
				end
				local prevStamina = state.Stamina
				state.Stamina = math.min(
					GameConfig.Anchor.MaxStaminaSeconds,
					state.Stamina + (GameConfig.Anchor.RechargePerSecond * dt)
				)
				if isTethered and shouldSyncStamina and state.Stamina ~= prevStamina then
					Net.GetEvent("AnchorFeedback")
						:FireClient(player, "Released", state.Stamina / GameConfig.Anchor.MaxStaminaSeconds)
				end
			end
		end

		-- 2. Elastic tension visual feedback + Mid-Air Catch detection
		local visited: { [TetherPair]: boolean } = {}
		for _, pair in pairs(activePairs) do
			if visited[pair] then
				continue
			end
			visited[pair] = true

			local rootA = select(1, getRootAndHumanoid(pair.PlayerA))
			local rootB = select(1, getRootAndHumanoid(pair.PlayerB))
			if not (rootA and rootB) then
				continue
			end

			local delta = rootB.Position - rootA.Position
			local dist = delta.Magnitude
			local ratio = dist / GameConfig.Tether.RopeLength

			-- Visual tension feedback preserving equipped Rope Skin colors
			if pair.BeamPrimary then
				local tensionGlow = math.clamp((ratio - 0.7) / 0.3, 0, 1)
				pair.BeamPrimary.Color =
					ColorSequence.new(pair.BasePrimaryColor:Lerp(pair.BaseSecondaryColor, tensionGlow))
				pair.BeamPrimary.Width0 = 0.36 + (tensionGlow * 0.24)
				pair.BeamPrimary.Width1 = 0.36 + (tensionGlow * 0.24)
			end

			-- Detect heroic mid-air catch when taut!
			if ratio >= GameConfig.Tether.TensionStartRatio and dist > 0.1 then
				local anchorA = anchorStates[pair.PlayerA]
				local anchorB = anchorStates[pair.PlayerB]
				local aAnchored = anchorA ~= nil and anchorA.Active
				local bAnchored = anchorB ~= nil and anchorB.Active

				local now = os.clock()
				local caughtB = aAnchored and (rootB.Position.Y < rootA.Position.Y - 4)
				local caughtA = bAnchored and (rootA.Position.Y < rootB.Position.Y - 4)
				if (now - pair.LastCatchNotify) > 2.0 and ratio >= 0.92 and (caughtB or caughtA) then
					pair.LastCatchNotify = now
					Net.GetEvent("PlayJuiceEvent"):FireClient(pair.PlayerA, "AnchorCatch")
					Net.GetEvent("PlayJuiceEvent"):FireClient(pair.PlayerB, "AnchorCatch")
				end
			end
		end
	end)
end

return TetherService
