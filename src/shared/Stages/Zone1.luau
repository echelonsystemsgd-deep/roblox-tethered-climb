--!strict

local StageTypes = require(script.Parent.StageTypes)
local GameConfig = require(script.Parent.Parent.Config.GameConfig)

type StageDef = StageTypes.StageDef
type ObstacleDef = StageTypes.ObstacleDef

-- Generates a tight, dramatic ascending spiral sky-tower for Zone 1 (Stages 01-10, 0m -> 100m)
-- Players at the Obsidian Base immediately see climbers and falling duos directly overhead.
local RADIUS = 34
local BASE_Y = GameConfig.Tower.BaseY
local STUDS_PER_STAGE = 35 -- 10 meters per stage (35 studs)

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
		"First Ascent",
		"Foundry Steps",
		"Gilded Ledges",
		"Piston Walk",
		"Obsidian Leap",
		"Sweeper Deck",
		"Twin Pillars",
		"Vaulting Beam",
		"Crucible Gap",
		"Foundry Crown",
	}

	-- 5 crisp, escalating platforms per stage (~7 studs vertical rise each — comfortable & snappy jump rhythm)
	local steps = 5
	for i = 1, steps do
		local t = i / (steps + 1)
		local angle = startAngle + (endAngle - startAngle) * t
		local y = startY + (endY - startY) * t
		local radiusJitter = if i % 2 == 0 then 3 else -2

		if stageNum >= 4 and stageNum <= 5 and i == 3 then
			-- Moving platform introduction
			table.insert(obstacles, {
				Kind = "MovingPlatform",
				Position = spiralPos(angle, y, radiusJitter),
				Size = Vector3.new(10, 1.8, 10),
				RotationY = -angle,
				MoveOffset = Vector3.new(0, 0, 10),
				MovePeriod = 4.2,
				IsAccent = true,
			})
		elseif stageNum >= 6 and i == 3 then
			-- Bounce pad launch to elevated ledge
			table.insert(obstacles, {
				Kind = "BouncePad",
				Position = spiralPos(angle, y - 2, radiusJitter),
				Size = Vector3.new(8, 1.5, 8),
				RotationY = -angle,
				BouncePower = 82,
				IsAccent = true,
			})
		elseif stageNum >= 6 and i == 4 then
			-- Spinning sweeper beam over a wider platform
			table.insert(obstacles, {
				Kind = "StaticLedge",
				Position = spiralPos(angle, y + 3, radiusJitter),
				Size = Vector3.new(13, 1.8, 13),
				RotationY = -angle,
			})
			table.insert(obstacles, {
				Kind = "SpinningBeam",
				Position = spiralPos(angle, y + 5.6, radiusJitter),
				Size = Vector3.new(14, 1.2, 1.2),
				SpinSpeed = 1.15 + (stageNum - 6) * 0.14,
				BeamLength = 14,
				IsAccent = true,
			})
		elseif stageNum >= 8 and i == 2 then
			-- Disappearing obsidian-glass ledge
			table.insert(obstacles, {
				Kind = "DisappearingTile",
				Position = spiralPos(angle, y, radiusJitter),
				Size = Vector3.new(9, 1.5, 9),
				RotationY = -angle,
				FadeDelay = 0.65,
				RespawnDelay = 2.6,
				IsAccent = true,
			})
		else
			local width = math.clamp(12 - math.floor(stageNum * 0.4), 7.5, 12)
			table.insert(obstacles, {
				Kind = "StaticLedge",
				Position = spiralPos(angle, y, radiusJitter),
				Size = Vector3.new(width, 2, width),
				RotationY = -angle,
			})
		end
	end

	return {
		StageNumber = stageNum,
		ZoneId = 1,
		Title = titles[stageNum] or `Foundry {stageNum}`,
		CheckpointPosition = spiralPos(endAngle, endY, 0),
		CheckpointSize = Vector3.new(16, 2.4, 16),
		Obstacles = obstacles,
	}
end

local Zone1: { StageDef } = {}
for stageNum = 1, 10 do
	table.insert(Zone1, buildStage(stageNum))
end

return Zone1
