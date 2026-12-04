--!strict

local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared.Config.GameConfig)

local localPlayer = Players.LocalPlayer

local AltitudeLightingController = {}

local atmosphere: Atmosphere? = nil
local colorCorrection: ColorCorrectionEffect? = nil
local bloom: BloomEffect? = nil

local function ensureEffects()
	local existingAtmo = Lighting:FindFirstChildOfClass("Atmosphere")
	if existingAtmo then
		atmosphere = existingAtmo
	else
		local atmo = Instance.new("Atmosphere")
		atmo.Name = "TetheredAtmosphere"
		atmo.Parent = Lighting
		atmosphere = atmo
	end

	local existingCC = Lighting:FindFirstChild("TetheredColorCorrection")
	if existingCC and existingCC:IsA("ColorCorrectionEffect") then
		colorCorrection = existingCC
	else
		local cc = Instance.new("ColorCorrectionEffect")
		cc.Name = "TetheredColorCorrection"
		cc.Contrast = 0.08
		cc.Saturation = 0.1
		cc.Parent = Lighting
		colorCorrection = cc
	end

	local existingBloom = Lighting:FindFirstChild("TetheredBloom")
	if existingBloom and existingBloom:IsA("BloomEffect") then
		bloom = existingBloom
	else
		local bl = Instance.new("BloomEffect")
		bl.Name = "TetheredBloom"
		bl.Intensity = 0.35
		bl.Size = 20
		bl.Threshold = 1.15
		bl.Parent = Lighting
		bloom = bl
	end
end

local function sampleZoneBlend(meters: number)
	local zones = GameConfig.Zones
	local clamped = math.clamp(meters, 0, GameConfig.Tower.MaxMeters)
	local scaled = (clamped / GameConfig.Tower.MaxMeters) * (#zones - 1) + 1
	local idxA = math.clamp(math.floor(scaled), 1, #zones)
	local idxB = math.clamp(idxA + 1, 1, #zones)
	local alpha = math.clamp(scaled - idxA, 0, 1)
	return zones[idxA], zones[idxB], alpha
end

function AltitudeLightingController.Init()
	ensureEffects()
end

function AltitudeLightingController.Start()
	RunService.RenderStepped:Connect(function(dt: number)
		local character = localPlayer.Character
		local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
		if not (root and root:IsA("BasePart")) then
			return
		end

		local meters = GameConfig.StudsToMeters(root.Position.Y)
		local zA, zB, alpha = sampleZoneBlend(meters)
		local smooth = math.clamp(dt * 3.5, 0, 1)

		local targetAmbient = zA.Ambient:Lerp(zB.Ambient, alpha)
		local targetOutdoor = zA.OutdoorAmbient:Lerp(zB.OutdoorAmbient, alpha)
		local targetClock = zA.ClockTime + (zB.ClockTime - zA.ClockTime) * alpha
		local targetBright = zA.Brightness + (zB.Brightness - zA.Brightness) * alpha

		Lighting.Ambient = Lighting.Ambient:Lerp(targetAmbient, smooth)
		Lighting.OutdoorAmbient = Lighting.OutdoorAmbient:Lerp(targetOutdoor, smooth)
		Lighting.ClockTime += (targetClock - Lighting.ClockTime) * smooth
		Lighting.Brightness += (targetBright - Lighting.Brightness) * smooth

		if atmosphere then
			local targetColor = zA.AtmosphereColor:Lerp(zB.AtmosphereColor, alpha)
			local targetDecay = zA.AtmosphereDecay:Lerp(zB.AtmosphereDecay, alpha)
			local targetDensity = zA.AtmosphereDensity + (zB.AtmosphereDensity - zA.AtmosphereDensity) * alpha

			atmosphere.Color = atmosphere.Color:Lerp(targetColor, smooth)
			atmosphere.Decay = atmosphere.Decay:Lerp(targetDecay, smooth)
			atmosphere.Density += (targetDensity - atmosphere.Density) * smooth
		end

		local heightFactor = math.clamp(meters / GameConfig.Tower.MaxMeters, 0, 1)
		if bloom then
			local targetIntensity = 0.32 + (heightFactor * 0.28)
			bloom.Intensity += (targetIntensity - bloom.Intensity) * smooth
		end
		if colorCorrection then
			local targetSat = 0.08 + (heightFactor * 0.14)
			colorCorrection.Saturation += (targetSat - colorCorrection.Saturation) * smooth
		end
	end)
end

return AltitudeLightingController
