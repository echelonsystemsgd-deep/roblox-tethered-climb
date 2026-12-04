--!strict

local StageTypes = require(script.Parent.StageTypes)
local GameConfig = require(script.Parent.Parent.Config.GameConfig)

type StageDef = StageTypes.StageDef
type ObstacleDef = StageTypes.ObstacleDef

-- Zone 5: Champagne Gold Summit (Stages 41-50, 400m -> 500m)
-- Final precision gauntlet culminating in the 500m Champagne Gold Summit Crown Pedestal.
local RADIUS = 26
local BASE_Y = GameConfig.Tower.BaseY
local STUDS_PER_STAGE = 35

local function spiralPos(angleDeg: number, y: number, radiusOffset: number?): Vector3
	local r = RADIUS + (radiusOffset or 0)
	local rad = math.rad(angleDeg)
	return Vector3.new(math.cos(rad) * r, y, math.sin(rad) * r)
end

local function buildStage(stageNum: number): StageDef
	local startAngle = (stageNum - 1) * 72
	local startY = BASE_Y + (stageNum - 1) * STUDS_PER_STAGE
	local endAngle = stageNum * 72
	local endY = BASE_Y + stageNum * STUDS_PER_STAGE
	local isSummit = stageNum == 50

	local obstacles: { ObstacleDef } = {}
	local titles = {
		[41] = "Gilded Horizon",
		[42] = "Sovereign Steps",
		[43] = "Auric Pendulum",
		[44] = "Shatter Gold",
		[45] = "Crown Windway",
		[46] = "Apex Frost",
		[47] = "Royal Sweeper",
		[48] = "Final Conduit",
		[49] = "Ascension Gate",
		[50] = "500m CHAMPAGNE SUMMIT",
	}

	local steps = 5
	for i = 1, steps do
		local t = i / (steps + 1)
		local angle = startAngle + (endAngle - startAngle) * t
		local y = startY + (endY - startY) * t
		local radiusJitter = if i % 2 == 0 then 3 else -3

		if i == 1 then
			table.insert(obstacles, {
				Kind = "IceLedge",
				Position = spiralPos(angle, y, radiusJitter),
				Size = Vector3.new(7.5, 1.6, 7.5),
				RotationY = -angle,
				IsAccent = true,
			})
		elseif i == 2 then
			table.insert(obstacles, {
				Kind = "DisappearingTile",
				Position = spiralPos(angle, y, radiusJitter),
				Size = Vector3.new(7, 1.4, 7),
				RotationY = -angle,
				FadeDelay = 0.45,
				RespawnDelay = 2.0,
				IsAccent = true,
			})
		elseif i == 3 then
			table.insert(obstacles, {
				Kind = "StaticLedge",
				Position = spiralPos(angle, y, radiusJitter),
				Size = Vector3.new(9.5, 1.8, 9.5),
				RotationY = -angle,
			})
			table.insert(obstacles, {
				Kind = "PendulumHazard",
				Position = spiralPos(angle, y + 15, radiusJitter),
				Size = Vector3.new(4, 4, 4),
				RotationY = -angle,
				SwingAngleDeg = 46,
				SwingPeriod = 2.0,
				ArmLength = 11.5,
				IsAccent = true,
			})
		elseif i == 4 then
			table.insert(obstacles, {
				Kind = "MovingPlatform",
				Position = spiralPos(angle, y, radiusJitter),
				Size = Vector3.new(7.2, 1.8, 7.2),
				RotationY = -angle,
				MoveOffset = Vector3.new(9, 3, 0),
				MovePeriod = 2.6,
				IsAccent = true,
			})
		else
			table.insert(obstacles, {
				Kind = "StaticLedge",
				Position = spiralPos(angle, y, radiusJitter),
				Size = Vector3.new(9.5, 1.8, 9.5),
				RotationY = -angle,
			})
			table.insert(obstacles, {
				Kind = "SpinningBeam",
				Position = spiralPos(angle, y + 2.5, radiusJitter),
				Size = Vector3.new(12, 1.2, 1.2),
				SpinSpeed = 2.2,
				BeamLength = 12,
				IsAccent = true,
			})
		end
	end

	return {
		StageNumber = stageNum,
		ZoneId = 5,
		Title = titles[stageNum] or `Summit {stageNum}`,
		CheckpointPosition = if isSummit then Vector3.new(0, endY, 0) else spiralPos(endAngle, endY, 0),
		CheckpointSize = if isSummit then Vector3.new(42, 3, 42) else Vector3.new(14, 2.4, 14),
		IsSummit = isSummit,
		Obstacles = obstacles,
	}
end

local Zone5: { StageDef } = {}
for stageNum = 41, 50 do
	table.insert(Zone5, buildStage(stageNum))
end

return Zone5
