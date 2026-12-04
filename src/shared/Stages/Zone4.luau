--!strict

local StageTypes = require(script.Parent.StageTypes)
local GameConfig = require(script.Parent.Parent.Config.GameConfig)

type StageDef = StageTypes.StageDef
type ObstacleDef = StageTypes.ObstacleDef

-- Zone 4: Violet Stratosphere (Stages 31-40, 300m -> 400m)
-- Introduces low-friction IceLedge slabs, DuoSwitchBridge (with automatic Solo bypass), and balance beams.
local RADIUS = 28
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
		[31] = "Frost Threshold",
		[32] = "Glacier Balance",
		[33] = "Duo Lock Gate",
		[34] = "Stratosphere Sweep",
		[35] = "Violet Iceway",
		[36] = "Twin Conduit",
		[37] = "Zero-Grip Leap",
		[38] = "Pendulum Frost",
		[39] = "High Altitude Beam",
		[40] = "Stratosphere Peak",
	}

	local steps = 5
	for i = 1, steps do
		local t = i / (steps + 1)
		local angle = startAngle + (endAngle - startAngle) * t
		local y = startY + (endY - startY) * t
		local radiusJitter = if i % 2 == 0 then 3.5 else -3

		if i == 1 or i == 4 then
			-- Low-friction stratosphere ice ledge
			table.insert(obstacles, {
				Kind = "IceLedge",
				Position = spiralPos(angle, y, radiusJitter),
				Size = Vector3.new(8.5, 1.6, 8.5),
				RotationY = -angle,
				IsAccent = true,
			})
		elseif i == 2 then
			-- Synchronized DuoSwitchBridge (with automatic Solo bypass pad)
			table.insert(obstacles, {
				Kind = "DuoSwitchBridge",
				Position = spiralPos(angle, y, radiusJitter),
				Size = Vector3.new(12, 1.8, 12),
				RotationY = -angle,
				IsAccent = true,
			})
		elseif i == 3 then
			-- Narrow architectural balance beam
			table.insert(obstacles, {
				Kind = "StaticLedge",
				Position = spiralPos(angle, y, radiusJitter),
				Size = Vector3.new(3.2, 1.8, 12),
				RotationY = -angle,
			})
		else
			table.insert(obstacles, {
				Kind = "BouncePad",
				Position = spiralPos(angle, y - 1.5, radiusJitter),
				Size = Vector3.new(7, 1.5, 7),
				RotationY = -angle,
				BouncePower = 94,
				IsAccent = true,
			})
		end
	end

	return {
		StageNumber = stageNum,
		ZoneId = 4,
		Title = titles[stageNum] or `Stratosphere {stageNum}`,
		CheckpointPosition = spiralPos(endAngle, endY, 0),
		CheckpointSize = Vector3.new(14, 2.4, 14),
		Obstacles = obstacles,
	}
end

local Zone4: { StageDef } = {}
for stageNum = 31, 40 do
	table.insert(Zone4, buildStage(stageNum))
end

return Zone4
