--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared.Config.GameConfig)
local Net = require(Shared.Net)

local localPlayer = Players.LocalPlayer

local SoundAndJuiceController = {}

local shakeMagnitude = 0
local shakeDecay = 6.5

local function triggerCameraShake(intensity: number)
	shakeMagnitude = math.max(shakeMagnitude, intensity)
end

local function spawnBurst(position: Vector3, color: Color3, count: number)
	local holder = Instance.new("Part")
	holder.Name = "JuiceBurst"
	holder.Anchored = true
	holder.CanCollide = false
	holder.Transparency = 1
	holder.Size = Vector3.new(1, 1, 1)
	holder.Position = position
	holder.Parent = Workspace

	local emitter = Instance.new("ParticleEmitter")
	emitter.Color = ColorSequence.new(color)
	emitter.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.45),
		NumberSequenceKeypoint.new(1, 0),
	})
	emitter.Lifetime = NumberRange.new(0.28, 0.55)
	emitter.Speed = NumberRange.new(8, 18)
	emitter.SpreadAngle = Vector2.new(180, 180)
	emitter.Rate = 0
	emitter.LightEmission = 0.85
	emitter.Parent = holder

	emitter:Emit(count)
	task.delay(0.75, function()
		if holder.Parent then
			holder:Destroy()
		end
	end)
end

local function attachCharacterJuice(character: Model)
	local humanoid = character:WaitForChild("Humanoid", 10)
	local root = character:WaitForChild("HumanoidRootPart", 10)
	if not (humanoid and humanoid:IsA("Humanoid") and root and root:IsA("BasePart")) then
		return
	end

	humanoid.StateChanged:Connect(function(oldState: Enum.HumanoidStateType, newState: Enum.HumanoidStateType)
		if oldState == Enum.HumanoidStateType.Freefall and newState == Enum.HumanoidStateType.Landed then
			spawnBurst(root.Position - Vector3.new(0, 2.8, 0), GameConfig.Colors.SoftAmethyst, 10)
		end
	end)
end

function SoundAndJuiceController.Init() end

function SoundAndJuiceController.Start()
	localPlayer.CharacterAdded:Connect(attachCharacterJuice)
	if localPlayer.Character then
		attachCharacterJuice(localPlayer.Character)
	end

	Net.GetEvent("PlayJuiceEvent").OnClientEvent:Connect(function(eventKind: string, arg1: unknown, arg2: unknown)
		local character = localPlayer.Character
		local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
		local pos = if root and root:IsA("BasePart") then root.Position else Vector3.zero

		if eventKind == "Checkpoint" then
			spawnBurst(pos, GameConfig.Colors.ChampagneGold, 24)
			triggerCameraShake(0.2)
		elseif eventKind == "Bounce" then
			if root and root:IsA("BasePart") then
				local humanoid = character and character:FindFirstChildOfClass("Humanoid")
				local power = if typeof(arg2) == "number" then arg2 else 85
				if humanoid then
					humanoid:ChangeState(Enum.HumanoidStateType.Jumping)
				end
				local vel = root.AssemblyLinearVelocity
				root.AssemblyLinearVelocity = Vector3.new(vel.X, power, vel.Z)
			end
			spawnBurst(pos, GameConfig.Colors.SoftAmethyst, 16)
			triggerCameraShake(0.28)
		elseif eventKind == "AnchorCatch" then
			spawnBurst(pos, GameConfig.Colors.ChampagneGold, 20)
			triggerCameraShake(GameConfig.Anchor.CatchShakeIntensity)
		elseif eventKind == "HitHazard" then
			if root and root:IsA("BasePart") and typeof(arg2) == "Vector3" then
				root.AssemblyLinearVelocity = arg2
			end
			spawnBurst(pos, GameConfig.Colors.DangerRed, 18)
			triggerCameraShake(0.55)
		elseif eventKind == "Rewind" then
			if character and root and root:IsA("BasePart") then
				root.AssemblyLinearVelocity = Vector3.zero
				if typeof(arg1) == "CFrame" then
					character:PivotTo(arg1)
				end
			end
			spawnBurst(pos, GameConfig.Colors.ChampagneGold, 28)
			triggerCameraShake(0.24)
		elseif eventKind == "TetherLinked" then
			spawnBurst(pos, GameConfig.Colors.SoftAmethyst, 18)
			triggerCameraShake(0.18)
		elseif eventKind == "BigFall" then
			-- Visual tension cue; Phase 2 hooks Instant Save overlay here
			local _meters = arg1
			local _unused = arg2
			triggerCameraShake(0.22)
		end
	end)

	-- Client-side network-owned WindZone lateral gusts
	RunService.Heartbeat:Connect(function(dt: number)
		local character = localPlayer.Character
		local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
		if not (root and root:IsA("BasePart")) then
			return
		end
		local tower = Workspace:FindFirstChild("TetheredTower")
		if not tower then
			return
		end
		local overlapParams = OverlapParams.new()
		overlapParams.FilterType = Enum.RaycastFilterType.Include
		overlapParams.FilterDescendantsInstances = { tower }
		local touching = Workspace:GetPartBoundsInBox(root.CFrame, Vector3.new(2, 4, 2), overlapParams)
		for _, part in ipairs(touching) do
			if part:GetAttribute("IsWindZone") == true then
				local windForce = part:GetAttribute("WindForce")
				if typeof(windForce) == "Vector3" then
					root.AssemblyLinearVelocity += windForce * dt
				end
			end
		end
	end)

	RunService.RenderStepped:Connect(function(dt: number)
		if shakeMagnitude <= 0.005 then
			shakeMagnitude = 0
			return
		end
		local camera = Workspace.CurrentCamera
		if camera then
			local offset =
				Vector3.new((math.random() - 0.5) * 2 * shakeMagnitude, (math.random() - 0.5) * 2 * shakeMagnitude, 0)
			camera.CFrame = camera.CFrame * CFrame.new(offset)
		end
		shakeMagnitude = math.max(0, shakeMagnitude - (shakeDecay * dt))
	end)
end

return SoundAndJuiceController
