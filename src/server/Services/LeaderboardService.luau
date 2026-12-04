--!strict

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared.Config.GameConfig)

type BoardEntry = {
	UserId: number,
	DisplayName: string,
	ValueText: string,
}

local MOST_SUMMITS_STORE = "TetheredLB_MostSummits_v1"
local FASTEST_SUMMIT_STORE = "TetheredLB_FastestSummit_v1"

local LeaderboardService = {}

local mostSummitsStore: OrderedDataStore? = nil
local fastestSummitStore: OrderedDataStore? = nil
local storesAvailable = false

local mostSummitsRows: { TextLabel } = {}
local fastestRows: { TextLabel } = {}
local nameCache: { [number]: string } = {}

local function resolveUsername(userId: number): string
	if nameCache[userId] then
		return nameCache[userId]
	end
	local ok, name = pcall(function()
		return Players:GetNameFromUserIdAsync(userId)
	end)
	local resolved = if ok and type(name) == "string" then name else `Climber_{userId}`
	nameCache[userId] = resolved
	return resolved
end

local function buildBoardMonolith(
	name: string,
	titleText: string,
	position: Vector3,
	lookAtPos: Vector3,
	parent: Instance
): { TextLabel }
	local board = Instance.new("Part")
	board.Name = name
	board.Anchored = true
	board.CanCollide = true
	board.Size = Vector3.new(13, 14, 1.4)
	board.Color = GameConfig.Colors.Obsidian
	board.Material = Enum.Material.Slate
	board.CFrame = CFrame.lookAt(position, lookAtPos)
	board.Parent = parent

	-- Champagne-gold top architectural cap
	local cap = Instance.new("Part")
	cap.Name = "GoldCap"
	cap.Anchored = true
	cap.CanCollide = false
	cap.Size = Vector3.new(13.4, 0.35, 1.6)
	cap.Color = GameConfig.Colors.ChampagneGold
	cap.Material = Enum.Material.Neon
	cap.CFrame = board.CFrame * CFrame.new(0, 7.15, 0)
	cap.Parent = board

	local surface = Instance.new("SurfaceGui")
	surface.Name = "LeaderboardGui"
	surface.Face = Enum.NormalId.Front
	surface.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	surface.PixelsPerStud = 36
	surface.Parent = board

	local bg = Instance.new("Frame")
	bg.Size = UDim2.fromScale(1, 1)
	bg.BackgroundColor3 = GameConfig.Colors.Obsidian
	bg.BorderSizePixel = 0
	bg.Parent = surface

	local header = Instance.new("TextLabel")
	header.Size = UDim2.new(1, -16, 0, 52)
	header.Position = UDim2.fromOffset(8, 8)
	header.BackgroundColor3 = GameConfig.Colors.MidnightPurple
	header.Font = Enum.Font.GothamBold
	header.TextColor3 = GameConfig.Colors.ChampagneGold
	header.TextScaled = true
	header.Text = titleText
	header.Parent = bg

	local hCorner = Instance.new("UICorner")
	hCorner.CornerRadius = UDim.new(0, 6)
	hCorner.Parent = header

	local rows: { TextLabel } = {}
	for i = 1, 8 do
		local row = Instance.new("TextLabel")
		row.Size = UDim2.new(1, -24, 0, 44)
		row.Position = UDim2.fromOffset(12, 68 + (i - 1) * 50)
		row.BackgroundColor3 = if i % 2 == 0 then GameConfig.Colors.MidnightPurple else GameConfig.Colors.SlateDark
		row.BackgroundTransparency = 0.25
		row.Font = Enum.Font.GothamBold
		row.TextColor3 = if i == 1 then GameConfig.Colors.ChampagneGold else GameConfig.Colors.CrispWhite
		row.TextXAlignment = Enum.TextXAlignment.Left
		row.TextSize = 20
		row.Text = `  #{i}   —`
		row.Parent = bg

		local rCorner = Instance.new("UICorner")
		rCorner.CornerRadius = UDim.new(0, 5)
		rCorner.Parent = row
		table.insert(rows, row)
	end

	return rows
end

local function renderRows(rows: { TextLabel }, entries: { BoardEntry })
	for i, label in ipairs(rows) do
		local entry = entries[i]
		if entry then
			label.Text = `  #{i}  {entry.DisplayName}  ·  {entry.ValueText}`
		else
			label.Text = `  #{i}   —`
		end
	end
end

local function refreshBoards()
	if not storesAvailable then
		return
	end

	if mostSummitsStore then
		local ok, pages = pcall(function()
			return (mostSummitsStore :: OrderedDataStore):GetSortedAsync(false, 8)
		end)
		if ok and pages then
			local entries: { BoardEntry } = {}
			for _, item in ipairs(pages:GetCurrentPage()) do
				local uid = tonumber(item.key) or 0
				table.insert(entries, {
					UserId = uid,
					DisplayName = resolveUsername(uid),
					ValueText = `{item.value} Summits`,
				})
			end
			renderRows(mostSummitsRows, entries)
		end
	end

	if fastestSummitStore then
		local ok, pages = pcall(function()
			return (fastestSummitStore :: OrderedDataStore):GetSortedAsync(true, 8)
		end)
		if ok and pages then
			local entries: { BoardEntry } = {}
			for _, item in ipairs(pages:GetCurrentPage()) do
				local uid = tonumber(item.key) or 0
				local secs = (tonumber(item.value) or 0) / 10
				table.insert(entries, {
					UserId = uid,
					DisplayName = resolveUsername(uid),
					ValueText = string.format("%.1fs", secs),
				})
			end
			renderRows(fastestRows, entries)
		end
	end
end

function LeaderboardService.RecordSummit(player: Player, totalSummits: number, runSeconds: number)
	if not storesAvailable then
		return
	end
	local key = tostring(player.UserId)
	local tenths = math.max(1, math.floor(runSeconds * 10))

	task.spawn(function()
		if mostSummitsStore then
			pcall(function()
				(mostSummitsStore :: OrderedDataStore):SetAsync(key, totalSummits)
			end)
		end
		if fastestSummitStore then
			pcall(function()
				(fastestSummitStore :: OrderedDataStore):UpdateAsync(key, function(oldVal: any)
					local current = tonumber(oldVal)
					if current == nil or tenths < current then
						return tenths
					end
					return current
				end)
			end)
		end
	end)
end

function LeaderboardService.Init()
	local existing = Workspace:FindFirstChild("TetheredLeaderboards")
	if existing then
		existing:Destroy()
	end
	local folder = Instance.new("Folder")
	folder.Name = "TetheredLeaderboards"
	folder.Parent = Workspace

	local baseY = GameConfig.Tower.BaseY
	local spawnLook = Vector3.new(34, baseY + 7, -10)

	-- Place both sleek Global Summit Monoliths cleanly inside the 92x92 Obsidian Courtyard (X/Z in [-46, +46])
	mostSummitsRows = buildBoardMonolith(
		"MostSummitsBoard",
		"GLOBAL MOST SUMMITS",
		Vector3.new(12, baseY + 7, -28),
		spawnLook,
		folder
	)
	fastestRows = buildBoardMonolith(
		"FastestSummitBoard",
		"FASTEST 500m SUMMIT",
		Vector3.new(30, baseY + 7, -34),
		spawnLook,
		folder
	)

	local ok1, s1 = pcall(function()
		return DataStoreService:GetOrderedDataStore(MOST_SUMMITS_STORE)
	end)
	local ok2, s2 = pcall(function()
		return DataStoreService:GetOrderedDataStore(FASTEST_SUMMIT_STORE)
	end)
	if ok1 and ok2 and s1 and s2 then
		mostSummitsStore = s1
		fastestSummitStore = s2
		if RunService:IsStudio() then
			local probeOk = pcall(function()
				(s1 :: OrderedDataStore):GetSortedAsync(false, 1)
			end)
			storesAvailable = probeOk
		else
			storesAvailable = true
		end
	end
end

function LeaderboardService.Start()
	task.spawn(function()
		while true do
			refreshBoards()
			task.wait(60)
		end
	end)
end

return LeaderboardService
