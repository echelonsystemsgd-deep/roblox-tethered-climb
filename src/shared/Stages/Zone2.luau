--!strict

local StageTypes = require(script.Parent.StageTypes)
local GameConfig = require(script.Parent.Parent.Config.GameConfig)

type StageDef = StageTypes.StageDef
type ObstacleDef = StageTypes.ObstacleDef

-- Zone 2: Amethyst Spires (Stages 11-20, 100m -> 200m)
local RADIUS = 32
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
		[11] = "Amethyst Threshold",
		[12] = "Shatter Bridge",
		[13] = "Spire Sweepers",
		[14] = "Skyward Bounce",
		[15] = "Crystal Ascent",
		[16] = "Twin Sliders",
		[17] = "Quartz Vault",
		[18] = "Amethyst Arch",
		[19] = "Shatter Spire",
		[20] = "Spire Overlook",
	}

	local steps = 5
	for i = 1, steps do
		local t = i / (steps + 1)
		local angle = startAngle + (endAngle - startAngle) * t
		local y = startY + (endY - startY) * t
		local radiusJitter = if i % 2 == 0 then 4 else -3

		if i == 2 then
			table.insert(obstacles, {
				Kind = "MovingPlatform",
				Position = spiralPos(angle, y, radiusJitter),
				Size = Vector3.new(8.5, 1.8, 8.5),
				RotationY = -angle,
				MoveOffset = Vector3.new(9, 2.5, 0),
				MovePeriod = math.max(2.6, 3.6 - (stageNum - 11) * 0.08),
				IsAccent = true,
			})
		elseif i == 3 then
			table.insert(obstacles, {
				Kind = "DisappearingTile",
				Position = spiralPos(angle, y, radiusJitter),
				Size = Vector3.new(8, 1.4, 8),
				RotationY = -angle,
				FadeDelay = 0.55,
				RespawnDelay = 2.4,
				IsAccent = true,
			})
		elseif i == 4 then
			table.insert(obstacles, {
				Kind = "BouncePad",
				Position = spiralPos(angle, y - 1.5, radiusJitter),
				Size = Vector3.new(7.5, 1.5, 7.5),
				RotationY = -angle,
				BouncePower = 90,
				IsAccent = true,
			})
		elseif i == 5 then
			table.insert(obstacles, {
				Kind = "StaticLedge",
				Position = spiralPos(angle, y + 3.5, radiusJitter),
				Size = Vector3.new(11, 1.8, 11),
				RotationY = -angle,
			})
			table.insert(obstacles, {
				Kind = "SpinningBeam",
				Position = spiralPos(angle, y + 6.0, radiusJitter),
				Size = Vector3.new(13, 1.2, 1.2),
				SpinSpeed = 1.65 + (stageNum - 11) * 0.1,
				BeamLength = 13,
				IsAccent = true,
			})
		else
			-- True DCO skill variety: Wraparound walls on even stages, Truss climbs on odd stages!
			if stageNum % 2 == 0 then
				table.insert(obstacles, {
					Kind = "WraparoundWall",
					Position = spiralPos(angle, y, radiusJitter),
					Size = Vector3.new(9, 2, 9),
					RotationY = -angle,
					IsAccent = true,
				})
			else
				table.insert(obstacles, {
					Kind = "StaticLedge",
					Position = spiralPos(angle, y, radiusJitter),
					Size = Vector3.new(8.5, 2, 8.5),
					RotationY = -angle,
				})
			end
		end
	end

	return {
		StageNumber = stageNum,
		ZoneId = 2,
		Title = titles[stageNum] or `Spire {stageNum}`,
		CheckpointPosition = spiralPos(endAngle, endY, 0),
		CheckpointSize = Vector3.new(16, 2.4, 16),
		Obstacles = obstacles,
	}
end

local Zone2: { StageDef } = {}
for stageNum = 11, 20 do
	table.insert(Zone2, buildStage(stageNum))
end

return Zone2
