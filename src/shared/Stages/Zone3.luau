--!strict

local StageTypes = require(script.Parent.StageTypes)
local GameConfig = require(script.Parent.Parent.Config.GameConfig)

type StageDef = StageTypes.StageDef
type ObstacleDef = StageTypes.ObstacleDef

-- Zone 3: Midnight Windway (Stages 21-30, 200m -> 300m)
-- Introduces PendulumHazard counterweights, lateral WindZone gusts, and rapid glass tiles.
local RADIUS = 30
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

	local obstacles: { ObstacleDef } = {}
	local titles = {
		[21] = "Gale Entry",
		[22] = "Pendulum Crossing",
		[23] = "Glass Slipstream",
		[24] = "Crosswind Deck",
		[25] = "Midnight Swings",
		[26] = "Jetstream Leap",
		[27] = "Pendulum Gauntlet",
		[28] = "Shatter Gale",
		[29] = "Windway Spire",
		[30] = "Tempest Crown",
	}

	local steps = 5
	for i = 1, steps do
		local t = i / (steps + 1)
		local angle = startAngle + (endAngle - startAngle) * t
		local y = startY + (endY - startY) * t
		local radiusJitter = if i % 2 == 0 then 4 else -3

		if i == 2 then
			table.insert(obstacles, {
				Kind = "StaticLedge",
				Position = spiralPos(angle, y, radiusJitter),
				Size = Vector3.new(10, 1.8, 10),
				RotationY = -angle,
			})
			table.insert(obstacles, {
				Kind = "PendulumHazard",
				Position = spiralPos(angle, y + 16, radiusJitter),
				Size = Vector3.new(4, 4, 4),
				RotationY = -angle,
				SwingAngleDeg = 42,
				SwingPeriod = math.max(2.0, 2.8 - (stageNum - 21) * 0.06),
				ArmLength = 12,
				IsAccent = true,
			})
		elseif i == 3 then
			table.insert(obstacles, {
				Kind = "DisappearingTile",
				Position = spiralPos(angle, y, radiusJitter),
				Size = Vector3.new(7.5, 1.4, 7.5),
				RotationY = -angle,
				FadeDelay = 0.5,
				RespawnDelay = 2.2,
				IsAccent = true,
			})
		elseif i == 4 then
			-- Lateral WindZone gust volume over a narrower platform
			local windDir = Vector3.new(-math.sin(math.rad(angle)), 0, math.cos(math.rad(angle)))
			table.insert(obstacles, {
				Kind = "StaticLedge",
				Position = spiralPos(angle, y, radiusJitter),
				Size = Vector3.new(8.5, 1.8, 8.5),
				RotationY = -angle,
			})
			table.insert(obstacles, {
				Kind = "WindZone",
				Position = spiralPos(angle, y + 5, radiusJitter),
				Size = Vector3.new(12, 10, 12),
				RotationY = -angle,
				WindForce = windDir * (22 + (stageNum - 21) * 1.5),
				IsAccent = true,
			})
		elseif i == 5 then
			table.insert(obstacles, {
				Kind = "MovingPlatform",
				Position = spiralPos(angle, y, radiusJitter),
				Size = Vector3.new(8, 1.8, 8),
				RotationY = -angle,
				MoveOffset = Vector3.new(0, 4, 9),
				MovePeriod = 3.0,
				IsAccent = true,
			})
		else
			table.insert(obstacles, {
				Kind = "Headhitter",
				Position = spiralPos(angle, y, radiusJitter),
				Size = Vector3.new(8.5, 2, 8.5),
				RotationY = -angle,
				IsAccent = true,
			})
		end
	end

	return {
		StageNumber = stageNum,
		ZoneId = 3,
		Title = titles[stageNum] or `Windway {stageNum}`,
		CheckpointPosition = spiralPos(endAngle, endY, 0),
		CheckpointSize = Vector3.new(15, 2.4, 15),
		Obstacles = obstacles,
	}
end

local Zone3: { StageDef } = {}
for stageNum = 21, 30 do
	table.insert(Zone3, buildStage(stageNum))
end

return Zone3
