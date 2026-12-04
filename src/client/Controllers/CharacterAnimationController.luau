--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Net = require(Shared.Net)

local localPlayer = Players.LocalPlayer

local CharacterAnimationController = {}

local isAnchored = false
local isTethered = false
local activeEmote: string? = nil
local emoteEndsAt = 0

function CharacterAnimationController.Init() end

function CharacterAnimationController.Start()
	Net.GetEvent("AnchorFeedback").OnClientEvent:Connect(function(status: string)
		isAnchored = status == "Locked"
	end)

	Net.GetEvent("TetherStateChanged").OnClientEvent:Connect(function(state: { Linked: boolean })
		isTethered = state.Linked
		if not state.Linked then
			isAnchored = false
		end
	end)

	Net.GetEvent("PlayEmote").OnClientEvent:Connect(function(emoteId: string)
		activeEmote = emoteId
		emoteEndsAt = os.clock() + 2.4
	end)

	-- Smooth procedural Motor6D animation layering (Anchor Brace, Mid-Air Dangle, Dynamic Lean, Emotes)
	RunService.Stepped:Connect(function(_time: number, _dt: number)
		local character = localPlayer.Character
		if not character then
			return
		end
		local humanoid = character:FindFirstChildOfClass("Humanoid")
		local root = character:FindFirstChild("HumanoidRootPart")
		if not (humanoid and root and root:IsA("BasePart") and humanoid.Health > 0) then
			return
		end

		local now = os.clock()
		local lowerTorso = character:FindFirstChild("LowerTorso")
		local upperTorso = character:FindFirstChild("UpperTorso")
		local waist = if upperTorso then upperTorso:FindFirstChild("Waist") else nil
		local rArm = character:FindFirstChild("RightUpperArm")
		local lArm = character:FindFirstChild("LeftUpperArm")
		local rShoulder = if rArm then rArm:FindFirstChild("RightShoulder") else nil
		local lShoulder = if lArm then lArm:FindFirstChild("LeftShoulder") else nil

		-- 1. Active Social/Victory Emotes
		if activeEmote and now < emoteEndsAt then
			if activeEmote == "Emote_CrownSalute" and rShoulder and rShoulder:IsA("Motor6D") then
				rShoulder.Transform = CFrame.Angles(math.rad(145), 0, math.rad(18))
			elseif activeEmote == "Emote_SovereignBow" and waist and waist:IsA("Motor6D") then
				waist.Transform = CFrame.Angles(math.rad(-32), 0, 0)
			end
			return
		else
			activeEmote = nil
		end

		-- 2. Anchor Brace Crouch Pose (holding E while tethered!)
		if isAnchored and waist and waist:IsA("Motor6D") then
			waist.Transform = CFrame.Angles(math.rad(-22), 0, 0)
			if rShoulder and rShoulder:IsA("Motor6D") then
				rShoulder.Transform = CFrame.Angles(math.rad(55), 0, math.rad(-14))
			end
			if lShoulder and lShoulder:IsA("Motor6D") then
				lShoulder.Transform = CFrame.Angles(math.rad(55), 0, math.rad(14))
			end
			return
		end

		-- 3. Mid-Air Dangle Flail when airborne & tethered
		if isTethered and humanoid.FloorMaterial == Enum.Material.Air and root.AssemblyLinearVelocity.Y < -8 then
			local flail = math.sin(now * 11) * 0.45
			if rShoulder and rShoulder:IsA("Motor6D") then
				rShoulder.Transform = CFrame.Angles(math.rad(155) + flail, 0, math.rad(15))
			end
			if lShoulder and lShoulder:IsA("Motor6D") then
				lShoulder.Transform = CFrame.Angles(math.rad(155) - flail, 0, math.rad(-15))
			end
			return
		end

		-- 4. Subtle Athletic Turn Lean on R15 (makes movement feel fluid & modern)
		if lowerTorso and waist and waist:IsA("Motor6D") then
			local localVel = root.CFrame:VectorToObjectSpace(root.AssemblyLinearVelocity)
			local leanZ = math.clamp(-localVel.X * 0.008, -0.14, 0.14)
			local leanX = math.clamp(-localVel.Z * 0.005, -0.1, 0.1)
			waist.Transform = waist.Transform * CFrame.Angles(leanX, 0, leanZ)
		end
	end)
end

return CharacterAnimationController
