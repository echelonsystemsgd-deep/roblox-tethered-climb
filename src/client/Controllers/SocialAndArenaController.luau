--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared.Config.GameConfig)
local Net = require(Shared.Net)

local localPlayer = Players.LocalPlayer

local SocialAndArenaController = {}

local backdrop: Frame? = nil
local modal: Frame? = nil
local modalScale: UIScale? = nil
local tournamentBar: TextLabel? = nil
local clanStatusLbl: TextLabel? = nil
local rosterScroll: ScrollingFrame? = nil

local function styleBox(frame: GuiObject, borderColor: Color3, radius: number?)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, radius or 6)
	corner.Parent = frame

	local stroke = Instance.new("UIStroke")
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Color = borderColor
	stroke.Transparency = 0.3
	stroke.Thickness = 1
	stroke.Parent = frame
end

local function getScale(): number
	local cam = Workspace.CurrentCamera
	if cam then
		local minDim = math.min(cam.ViewportSize.X, cam.ViewportSize.Y)
		if minDim < 620 then
			return math.clamp(minDim / 620, 0.7, 1)
		end
	end
	return 1
end

local function setOpen(open: boolean)
	if not (backdrop and modal and modalScale) then
		return
	end
	if open then
		backdrop.Visible = true
		modal.Visible = true
		local target = getScale()
		modalScale.Scale = target * 0.92
		TweenService:Create(modalScale, TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
			Scale = target,
		}):Play()
	else
		backdrop.Visible = false
		modal.Visible = false
	end
end

local function populatePlayerActions()
	if not rosterScroll then
		return
	end
	for _, child in ipairs(rosterScroll:GetChildren()) do
		if not child:IsA("UIListLayout") then
			child:Destroy()
		end
	end

	local count = 0
	for _, other in ipairs(Players:GetPlayers()) do
		if other == localPlayer then
			continue
		end
		count += 1
		local row = Instance.new("Frame")
		row.Size = UDim2.new(1, 0, 0, 44)
		row.BackgroundColor3 = GameConfig.Colors.MidnightPurple
		row.Parent = rosterScroll
		styleBox(row, GameConfig.Colors.SoftAmethyst, 5)

		local nameLbl = Instance.new("TextLabel")
		nameLbl.Size = UDim2.new(0.45, 0, 1, 0)
		nameLbl.Position = UDim2.fromOffset(10, 0)
		nameLbl.BackgroundTransparency = 1
		nameLbl.Font = Enum.Font.GothamBold
		nameLbl.TextColor3 = GameConfig.Colors.CrispWhite
		nameLbl.TextXAlignment = Enum.TextXAlignment.Left
		nameLbl.TextSize = 13
		nameLbl.Text = other.DisplayName
		nameLbl.Parent = row

		-- 1-Click Add Friend
		local friendBtn = Instance.new("TextButton")
		friendBtn.AnchorPoint = Vector2.new(1, 0.5)
		friendBtn.Position = UDim2.new(1, -110, 0.5, 0)
		friendBtn.Size = UDim2.fromOffset(92, 28)
		friendBtn.BackgroundColor3 = GameConfig.Colors.SoftAmethyst
		friendBtn.Font = Enum.Font.GothamBold
		friendBtn.TextColor3 = GameConfig.Colors.Obsidian
		friendBtn.TextSize = 11
		friendBtn.Text = "ADD FRIEND"
		friendBtn.Parent = row
		styleBox(friendBtn, GameConfig.Colors.SoftAmethyst, 4)
		friendBtn.Activated:Connect(function()
			pcall(function()
				StarterGui:SetCore("PromptSendFriendRequest", other)
			end)
		end)

		-- 1-Click 1v1 Duel Race
		local duelBtn = Instance.new("TextButton")
		duelBtn.AnchorPoint = Vector2.new(1, 0.5)
		duelBtn.Position = UDim2.new(1, -10, 0.5, 0)
		duelBtn.Size = UDim2.fromOffset(92, 28)
		duelBtn.BackgroundColor3 = GameConfig.Colors.ChampagneGold
		duelBtn.Font = Enum.Font.GothamBold
		duelBtn.TextColor3 = GameConfig.Colors.Obsidian
		duelBtn.TextSize = 11
		duelBtn.Text = "DUEL RACE"
		duelBtn.Parent = row
		styleBox(duelBtn, GameConfig.Colors.ChampagneGold, 4)
		duelBtn.Activated:Connect(function()
			Net.GetEvent("ChallengeDuel"):FireServer(other.UserId)
		end)
	end

	if count == 0 then
		local empty = Instance.new("TextLabel")
		empty.Size = UDim2.new(1, 0, 0, 38)
		empty.BackgroundTransparency = 1
		empty.Font = Enum.Font.GothamMedium
		empty.TextColor3 = GameConfig.Colors.SoftAmethyst
		empty.TextSize = 12
		empty.Text = "Invite friends or join a public server to Add Friends & 1v1 Duel!"
		empty.Parent = rosterScroll
	end
end

local function buildUi()
	local playerGui = localPlayer:WaitForChild("PlayerGui")
	local gui = Instance.new("ScreenGui")
	gui.Name = "TetheredSocialArenaUi"
	gui.DisplayOrder = 25
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Parent = playerGui

	-- Live Sovereign Rush Tournament HUD Pill (top-center below Boost Banner)
	local tBar = Instance.new("TextLabel")
	tBar.Name = "TournamentBanner"
	tBar.AnchorPoint = Vector2.new(0.5, 0)
	tBar.Position = UDim2.new(0.5, 0, 0, 104)
	tBar.Size = UDim2.fromOffset(420, 28)
	tBar.BackgroundColor3 = GameConfig.Colors.Obsidian
	tBar.BackgroundTransparency = 0.12
	tBar.Font = Enum.Font.GothamBold
	tBar.TextColor3 = GameConfig.Colors.ChampagneGold
	tBar.TextSize = 12
	tBar.Text = ""
	tBar.Visible = false
	tBar.Parent = gui
	styleBox(tBar, GameConfig.Colors.ChampagneGold, 5)
	tournamentBar = tBar

	-- Compact Left-Rail CLANS & DUELS Button
	local openBtn = Instance.new("TextButton")
	openBtn.Name = "OpenArenaBtn"
	openBtn.AnchorPoint = Vector2.new(0, 0.5)
	openBtn.Position = UDim2.new(0, 16, 0.5, 188)
	openBtn.Size = UDim2.fromOffset(232, 34)
	openBtn.BackgroundColor3 = GameConfig.Colors.Obsidian
	openBtn.BackgroundTransparency = 0.12
	openBtn.Font = Enum.Font.GothamBold
	openBtn.TextColor3 = GameConfig.Colors.SuccessMint
	openBtn.TextSize = 12
	openBtn.Text = "CLANS, FRIENDS & DUELS"
	openBtn.Parent = gui
	styleBox(openBtn, GameConfig.Colors.SuccessMint, 6)

	local bd = Instance.new("Frame")
	bd.Size = UDim2.fromScale(1, 1)
	bd.BackgroundColor3 = Color3.fromRGB(4, 3, 8)
	bd.BackgroundTransparency = 0.36
	bd.BorderSizePixel = 0
	bd.Visible = false
	bd.ZIndex = 20
	bd.Parent = gui
	backdrop = bd

	local m = Instance.new("Frame")
	m.Name = "SocialArenaModal"
	m.AnchorPoint = Vector2.new(0.5, 0.5)
	m.Position = UDim2.fromScale(0.5, 0.5)
	m.Size = UDim2.fromOffset(580, 460)
	m.BackgroundColor3 = GameConfig.Colors.Obsidian
	m.BackgroundTransparency = 0.02
	m.Visible = false
	m.ZIndex = 22
	m.Parent = gui
	styleBox(m, GameConfig.Colors.ChampagneGold, 10)
	modal = m

	local sc = Instance.new("UIScale")
	sc.Scale = getScale()
	sc.Parent = m
	modalScale = sc

	local title = Instance.new("TextLabel")
	title.Size = UDim2.new(1, -70, 0, 34)
	title.Position = UDim2.fromOffset(20, 14)
	title.BackgroundTransparency = 1
	title.Font = Enum.Font.GothamBold
	title.TextColor3 = GameConfig.Colors.ChampagneGold
	title.TextXAlignment = Enum.TextXAlignment.Left
	title.TextSize = 19
	title.Text = "CLANS, FRIENDS & COMPETITIONS"
	title.Parent = m

	local closeBtn = Instance.new("TextButton")
	closeBtn.AnchorPoint = Vector2.new(1, 0)
	closeBtn.Position = UDim2.new(1, -16, 0, 14)
	closeBtn.Size = UDim2.fromOffset(34, 34)
	closeBtn.BackgroundColor3 = GameConfig.Colors.MidnightPurple
	closeBtn.Font = Enum.Font.GothamBold
	closeBtn.TextColor3 = GameConfig.Colors.CrispWhite
	closeBtn.TextSize = 15
	closeBtn.Text = "X"
	closeBtn.Parent = m
	styleBox(closeBtn, GameConfig.Colors.SoftAmethyst, 6)
	closeBtn.Activated:Connect(function()
		setOpen(false)
	end)

	-- Section 1: Climbing Clan Panel
	local clanPanel = Instance.new("Frame")
	clanPanel.Position = UDim2.fromOffset(20, 58)
	clanPanel.Size = UDim2.new(1, -40, 0, 122)
	clanPanel.BackgroundColor3 = GameConfig.Colors.MidnightPurple
	clanPanel.Parent = m
	styleBox(clanPanel, GameConfig.Colors.ChampagneGold, 8)

	local cStatus = Instance.new("TextLabel")
	cStatus.Size = UDim2.new(1, -24, 0, 22)
	cStatus.Position = UDim2.fromOffset(12, 10)
	cStatus.BackgroundTransparency = 1
	cStatus.Font = Enum.Font.GothamBold
	cStatus.TextColor3 = GameConfig.Colors.ChampagneGold
	cStatus.TextXAlignment = Enum.TextXAlignment.Left
	cStatus.TextSize = 13
	cStatus.Text = "NO CLAN · FOUND ONE FOR 5,000 COINS OR 149 R$ (+10% COINS)"
	cStatus.Parent = clanPanel
	clanStatusLbl = cStatus

	local tagBox = Instance.new("TextBox")
	tagBox.Position = UDim2.fromOffset(12, 40)
	tagBox.Size = UDim2.fromOffset(110, 32)
	tagBox.BackgroundColor3 = GameConfig.Colors.Obsidian
	tagBox.Font = Enum.Font.GothamBold
	tagBox.TextColor3 = GameConfig.Colors.CrispWhite
	tagBox.PlaceholderText = "TAG (APEX)"
	tagBox.Text = ""
	tagBox.TextSize = 12
	tagBox.Parent = clanPanel
	styleBox(tagBox, GameConfig.Colors.SoftAmethyst, 4)

	local nameBox = Instance.new("TextBox")
	nameBox.Position = UDim2.fromOffset(130, 40)
	nameBox.Size = UDim2.new(1, -276, 0, 32)
	nameBox.BackgroundColor3 = GameConfig.Colors.Obsidian
	nameBox.Font = Enum.Font.GothamBold
	nameBox.TextColor3 = GameConfig.Colors.CrispWhite
	nameBox.PlaceholderText = "CLAN NAME"
	nameBox.Text = ""
	nameBox.TextSize = 12
	nameBox.Parent = clanPanel
	styleBox(nameBox, GameConfig.Colors.SoftAmethyst, 4)

	local createBtn = Instance.new("TextButton")
	createBtn.AnchorPoint = Vector2.new(1, 0)
	createBtn.Position = UDim2.new(1, -12, 0, 40)
	createBtn.Size = UDim2.fromOffset(126, 32)
	createBtn.BackgroundColor3 = GameConfig.Colors.ChampagneGold
	createBtn.Font = Enum.Font.GothamBold
	createBtn.TextColor3 = GameConfig.Colors.Obsidian
	createBtn.TextSize = 11
	createBtn.Text = "CREATE (5K COINS)"
	createBtn.Parent = clanPanel
	styleBox(createBtn, GameConfig.Colors.ChampagneGold, 5)
	createBtn.Activated:Connect(function()
		if tagBox.Text ~= "" then
			Net.GetEvent("CreateClan"):FireServer(tagBox.Text, nameBox.Text)
		end
	end)

	local instantClanBtn = Instance.new("TextButton")
	instantClanBtn.Position = UDim2.fromOffset(12, 80)
	instantClanBtn.Size = UDim2.new(0.48, -8, 0, 30)
	instantClanBtn.BackgroundColor3 = GameConfig.Colors.Obsidian
	instantClanBtn.Font = Enum.Font.GothamBold
	instantClanBtn.TextColor3 = GameConfig.Colors.ChampagneGold
	instantClanBtn.TextSize = 11
	instantClanBtn.Text = "INSTANT CLAN CHARTER (149 R$)"
	instantClanBtn.Parent = clanPanel
	styleBox(instantClanBtn, GameConfig.Colors.ChampagneGold, 5)
	instantClanBtn.Activated:Connect(function()
		Net.GetEvent("RequestBuyProduct"):FireServer("CREATE_CLAN")
	end)

	local hostTourneyBtn = Instance.new("TextButton")
	hostTourneyBtn.Position = UDim2.new(0.52, 0, 0, 80)
	hostTourneyBtn.Size = UDim2.new(0.48, -12, 0, 30)
	hostTourneyBtn.BackgroundColor3 = GameConfig.Colors.Obsidian
	hostTourneyBtn.Font = Enum.Font.GothamBold
	hostTourneyBtn.TextColor3 = GameConfig.Colors.SoftAmethyst
	hostTourneyBtn.TextSize = 11
	hostTourneyBtn.Text = "HOST 2x TOURNAMENT (99 R$)"
	hostTourneyBtn.Parent = clanPanel
	styleBox(hostTourneyBtn, GameConfig.Colors.SoftAmethyst, 5)
	hostTourneyBtn.Activated:Connect(function()
		Net.GetEvent("RequestBuyProduct"):FireServer("HOST_TOURNAMENT")
	end)

	-- Section 2: Server Climbers — 1-Click Add Friend & 1v1 Duel Race
	local rosterHdr = Instance.new("TextLabel")
	rosterHdr.Position = UDim2.fromOffset(20, 192)
	rosterHdr.Size = UDim2.new(1, -40, 0, 20)
	rosterHdr.BackgroundTransparency = 1
	rosterHdr.Font = Enum.Font.GothamBold
	rosterHdr.TextColor3 = GameConfig.Colors.SoftAmethyst
	rosterHdr.TextXAlignment = Enum.TextXAlignment.Left
	rosterHdr.TextSize = 11
	rosterHdr.Text = "SERVER CLIMBERS · ADD FRIEND OR CHALLENGE TO 1v1 DUEL"
	rosterHdr.Parent = m

	local scroll = Instance.new("ScrollingFrame")
	scroll.Position = UDim2.fromOffset(20, 218)
	scroll.Size = UDim2.new(1, -40, 1, -234)
	scroll.BackgroundTransparency = 1
	scroll.ScrollBarThickness = 4
	scroll.ScrollBarImageColor3 = GameConfig.Colors.ChampagneGold
	scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	scroll.CanvasSize = UDim2.new(0, 0, 0, 0)
	scroll.Parent = m
	rosterScroll = scroll

	local list = Instance.new("UIListLayout")
	list.Padding = UDim.new(0, 8)
	list.Parent = scroll

	openBtn.Activated:Connect(function()
		local nextState = not m.Visible
		setOpen(nextState)
		if nextState then
			populatePlayerActions()
		end
	end)
end

function SocialAndArenaController.Init()
	buildUi()
end

function SocialAndArenaController.Start()
	Net.GetEvent("OpenSocialArena").OnClientEvent:Connect(function()
		setOpen(true)
		populatePlayerActions()
	end)

	Net.GetEvent("ClanStateSync").OnClientEvent:Connect(function(data: {
		MyClanTag: string?,
		MyClanName: string?,
	})
		if clanStatusLbl then
			if data.MyClanTag then
				clanStatusLbl.Text = `CLAN [{data.MyClanTag}] {data.MyClanName or ""}  ·  +10% CLAN COIN AURA ACTIVE`
			else
				clanStatusLbl.Text = "NO CLAN · FOUND ONE FOR 5,000 COINS OR 149 R$ (+10% COINS)"
			end
		end
	end)

	Net.GetEvent("CompetitionStateSync").OnClientEvent:Connect(function(data: {
		Active: boolean,
		RemainingSeconds: number,
		JackpotCoins: number,
		LeaderName: string,
		LeaderMeters: number,
	})
		if not tournamentBar then
			return
		end
		if data.Active then
			local m = math.floor(data.RemainingSeconds / 60)
			local s = data.RemainingSeconds % 60
			tournamentBar.Text =
				`SOVEREIGN RUSH {string.format("%02d:%02d", m, s)} · LEADER: {data.LeaderName} ({data.LeaderMeters}m) · {data.JackpotCoins} COINS`
			tournamentBar.Visible = true
		else
			tournamentBar.Visible = false
		end
	end)
end

return SocialAndArenaController
