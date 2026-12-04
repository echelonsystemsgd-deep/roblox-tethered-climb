--!strict

local StageTypes = require(script.Parent.StageTypes)
local GameConfig = require(script.Parent.Parent.Config.GameConfig)

type StageDef = StageTypes.StageDef
type ObstacleDef = StageTypes.ObstacleDef

-- Zone 2: Amethyst Spires (Stages 11-20, 100m -> 200m)
-- 10 UNIQUE stage archetypes — zero repeated layouts, zero lasers clipping into checkpoints!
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
	local variant = ((stageNum - 11) % 10) + 1

	local obstacles: { ObstacleDef } = {}
	local titles = {
		[11] = "Amethyst Threshold",
		[12] = "Shatter Bridge",
		[13] = "Wraparound Spire",
		[14] = "Skyward Bounce",
		[15] = "Laser Courtyard",
		[16] = "Twin Sliders",
		[17] = "Glass Ladder",
		[18] = "Headhitter Arch",
		[19] = "Amethyst Gauntlet",
		[20] = "Spire Overlook",
	}

	local steps = 5
	for i = 1, steps do
		local t = i / (steps + 1)
		local angle = startAngle + (endAngle - startAngle) * t
		local y = startY + (endY - startY) * t
		local jitter = if i % 2 == 0 then 3.5 else -2.5

		if variant == 1 then
			-- Stage 11: Alternating wide & narrow amethyst steps + single MovingPlatform
			if i == 3 then
				table.insert(obstacles, {
					Kind = "MovingPlatform",
					Position = spiralPos(angle, y, jitter),
					Size = Vector3.new(9, 1.8, 9),
					RotationY = -angle,
					MoveOffset = Vector3.new(8, 0, 0),
					MovePeriod = 3.8,
				})
			else
				table.insert(obstacles, {
					Kind = "StaticLedge",
					Position = spiralPos(angle, y, jitter),
					Size = Vector3.new(9, 1.8, 9),
					RotationY = -angle,
				})
			end
		elseif variant == 2 then
			-- Stage 12: Shatter Bridge (Disappearing Glass rhythm!)
			if i == 2 or i == 4 then
				table.insert(obstacles, {
					Kind = "DisappearingTile",
					Position = spiralPos(angle, y, jitter),
					Size = Vector3.new(8.5, 1.4, 8.5),
					RotationY = -angle,
					FadeDelay = 0.6,
					RespawnDelay = 2.4,
				})
			else
				table.insert(obstacles, {
					Kind = "StaticLedge",
					Position = spiralPos(angle, y, jitter),
					Size = Vector3.new(9, 1.8, 9),
					RotationY = -angle,
				})
			end
		elseif variant == 3 then
			-- Stage 13: Wraparound Spire (True DCO Shift-Lock Wraparound!)
			if i == 2 or i == 4 then
				table.insert(obstacles, {
					Kind = "WraparoundWall",
					Position = spiralPos(angle, y, jitter),
					Size = Vector3.new(9.5, 2, 9.5),
					RotationY = -angle,
				})
			else
				table.insert(obstacles, {
					Kind = "StaticLedge",
					Position = spiralPos(angle, y, jitter),
					Size = Vector3.new(9, 1.8, 9),
					RotationY = -angle,
				})
			end
		elseif variant == 4 then
			-- Stage 14: Skyward Bounce Chain
			if i == 2 or i == 4 then
				table.insert(obstacles, {
					Kind = "BouncePad",
					Position = spiralPos(angle, y - 1.5, jitter),
					Size = Vector3.new(8, 1.5, 8),
					RotationY = -angle,
					BouncePower = 88,
				})
			else
				table.insert(obstacles, {
					Kind = "StaticLedge",
					Position = spiralPos(angle, y + 1.5, jitter),
					Size = Vector3.new(9.5, 1.8, 9.5),
					RotationY = -angle,
				})
			end
		elseif variant == 5 then
			-- Stage 15: Mid-Stage Laser Deck (Safely at i == 3, far from Checkpoint!)
			if i == 3 then
				table.insert(obstacles, {
					Kind = "StaticLedge",
					Position = spiralPos(angle, y, 0),
					Size = Vector3.new(12, 1.8, 12),
					RotationY = -angle,
				})
				table.insert(obstacles, {
					Kind = "SpinningBeam",
					Position = spiralPos(angle, y + 2.4, 0),
					Size = Vector3.new(10.5, 1.1, 1.1),
					SpinSpeed = 1.55,
				})
			else
				table.insert(obstacles, {
					Kind = "StaticLedge",
					Position = spiralPos(angle, y, jitter),
					Size = Vector3.new(8.5, 1.8, 8.5),
					RotationY = -angle,
				})
			end
		elseif variant == 6 then
			-- Stage 16: Twin Sliders (Opposite-phase moving platforms)
			if i == 2 or i == 4 then
				table.insert(obstacles, {
					Kind = "MovingPlatform",
					Position = spiralPos(angle, y, 0),
					Size = Vector3.new(8.5, 1.8, 8.5),
					RotationY = -angle,
					MoveOffset = if i == 2 then Vector3.new(9, 0, 0) else Vector3.new(-9, 0, 0),
					MovePeriod = 3.2,
				})
			else
				table.insert(obstacles, {
					Kind = "StaticLedge",
					Position = spiralPos(angle, y, jitter),
					Size = Vector3.new(8.5, 1.8, 8.5),
					RotationY = -angle,
				})
			end
		elseif variant == 7 then
			-- Stage 17: Truss Climb + Disappearing Tile
			if i == 3 then
				table.insert(obstacles, {
					Kind = "TrussClimb",
					Position = spiralPos(angle, y + 4, 0),
					Size = Vector3.new(2, 16, 2),
					RotationY = -angle,
				})
			elseif i == 4 then
				table.insert(obstacles, {
					Kind = "DisappearingTile",
					Position = spiralPos(angle, y + 2, jitter),
					Size = Vector3.new(8.5, 1.4, 8.5),
					RotationY = -angle,
					FadeDelay = 0.55,
					RespawnDelay = 2.2,
				})
			else
				table.insert(obstacles, {
					Kind = "StaticLedge",
					Position = spiralPos(angle, y, jitter),
					Size = Vector3.new(9, 1.8, 9),
					RotationY = -angle,
				})
			end
		elseif variant == 8 then
			-- Stage 18: Headhitter Arch Rhythm
			if i == 2 or i == 4 then
				table.insert(obstacles, {
					Kind = "Headhitter",
					Position = spiralPos(angle, y, jitter),
					Size = Vector3.new(9, 1.8, 9),
					RotationY = -angle,
				})
			else
				table.insert(obstacles, {
					Kind = "StaticLedge",
					Position = spiralPos(angle, y, jitter),
					Size = Vector3.new(8.5, 1.8, 8.5),
					RotationY = -angle,
				})
			end
		elseif variant == 9 then
			-- Stage 19: Wraparound + Mid-Stage Laser
			if i == 2 then
				table.insert(obstacles, {
					Kind = "WraparoundWall",
					Position = spiralPos(angle, y, jitter),
					Size = Vector3.new(9, 2, 9),
					RotationY = -angle,
				})
			elseif i == 3 then
				table.insert(obstacles, {
					Kind = "StaticLedge",
					Position = spiralPos(angle, y, 0),
					Size = Vector3.new(12, 1.8, 12),
					RotationY = -angle,
				})
				table.insert(obstacles, {
					Kind = "SpinningBeam",
					Position = spiralPos(angle, y + 2.4, 0),
					Size = Vector3.new(10.5, 1.1, 1.1),
					SpinSpeed = 1.75,
				})
			else
				table.insert(obstacles, {
					Kind = "StaticLedge",
					Position = spiralPos(angle, y, jitter),
					Size = Vector3.new(8.5, 1.8, 8.5),
					RotationY = -angle,
				})
			end
		else
			-- Stage 20: Spire Overlook Finale (Bounce + Moving + Glass)
			if i == 2 then
				table.insert(obstacles, {
					Kind = "BouncePad",
					Position = spiralPos(angle, y - 1.5, jitter),
					Size = Vector3.new(8, 1.5, 8),
					RotationY = -angle,
					BouncePower = 90,
				})
			elseif i == 3 then
				table.insert(obstacles, {
					Kind = "DisappearingTile",
					Position = spiralPos(angle, y + 1.5, jitter),
					Size = Vector3.new(8.5, 1.4, 8.5),
					RotationY = -angle,
					FadeDelay = 0.55,
					RespawnDelay = 2.2,
				})
			elseif i == 4 then
				table.insert(obstacles, {
					Kind = "MovingPlatform",
					Position = spiralPos(angle, y + 1, 0),
					Size = Vector3.new(8.5, 1.8, 8.5),
					RotationY = -angle,
					MoveOffset = Vector3.new(8, 2, 0),
					MovePeriod = 3.0,
				})
			else
				table.insert(obstacles, {
					Kind = "StaticLedge",
					Position = spiralPos(angle, y, jitter),
					Size = Vector3.new(9, 1.8, 9),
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
