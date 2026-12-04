--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SocialService = game:GetService("SocialService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared.Config.GameConfig)
local Net = require(Shared.Net)

local localPlayer = Players.LocalPlayer

local TetherUiController = {}

local tetherCard: Frame? = nil
local statusText: TextLabel? = nil
local actionBtn: TextButton? = nil
local inviteCard: Frame? = nil
local anchorBarFill: Frame? = nil
local anchorCueLabel: TextLabel? = nil

local isLinked = false
local pendingInviterId: number? = nil

local function styleBox(frame: GuiObject, borderColor: Color3, radius: number?)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, radius or 6)
	corner.Parent = frame

	local stroke = Instance.new("UIStroke")
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Color = borderColor
	stroke.Transparency = 0.4
	stroke.Thickness = 1
	stroke.Parent = frame
end

local function buildUi()
	local playerGui = localPlayer:WaitForChild("PlayerGui")
	local gui = Instance.new("ScreenGui")
	gui.Name = "TetheredCoopUi"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.Parent = playerGui

	-- Left-side compact Tether & Invite Rail (mid-left so it never overlaps Roblox's top-left chat)
	local card = Instance.new("Frame")
	card.Name = "TetherCard"
	card.AnchorPoint = Vector2.new(0, 0.5)
	card.Position = UDim2.new(0, 16, 0.5, 0)
	card.Size = UDim2.fromOffset(232, 126)
	card.BackgroundColor3 = GameConfig.Colors.Obsidian
	card.BackgroundTransparency = 0.16
	card.Parent = gui
	styleBox(card, GameConfig.Colors.SoftAmethyst, 6)
	tetherCard = card

	local title = Instance.new("TextLabel")
	title.Size = UDim2.new(1, -16, 0, 22)
	title.Position = UDim2.fromOffset(10, 8)
	title.BackgroundTransparency = 1
	title.Font = Enum.Font.GothamBold
	title.TextColor3 = GameConfig.Colors.CrispWhite
	title.TextXAlignment = Enum.TextXAlignment.Left
	title.TextSize = 12
	title.Text = "SOLO · CLICK PLAYER TO LINK"
	title.TextTruncate = Enum.TextTruncate.AtEnd
	title.Parent = card
	statusText = title

	-- Primary Action: FIND PARTNER / UNTETHER
	local primaryBtn = Instance.new("TextButton")
	primaryBtn.Name = "PrimaryTetherBtn"
	primaryBtn.Size = UDim2.new(1, -20, 0, 34)
	primaryBtn.Position = UDim2.fromOffset(10, 36)
	primaryBtn.BackgroundColor3 = GameConfig.Colors.MidnightPurple
	primaryBtn.Font = Enum.Font.GothamBold
	primaryBtn.TextColor3 = GameConfig.Colors.ChampagneGold
	primaryBtn.TextSize = 13
	primaryBtn.Text = "FIND PARTNER"
	primaryBtn.Parent = card
	styleBox(primaryBtn, GameConfig.Colors.ChampagneGold, 5)
	actionBtn = primaryBtn

	primaryBtn.Activated:Connect(function()
		if isLinked then
			Net.GetEvent("Untether"):FireServer()
		else
			Net.GetEvent("QuickPair"):FireServer()
		end
	end)

	-- 1-Click Invite Friends (+25% Coins virality)
	local inviteBtn = Instance.new("TextButton")
	inviteBtn.Name = "InviteFriendsBtn"
	inviteBtn.Size = UDim2.new(1, -20, 0, 30)
	inviteBtn.Position = UDim2.fromOffset(10, 78)
	inviteBtn.BackgroundColor3 = GameConfig.Colors.Obsidian
	inviteBtn.Font = Enum.Font.GothamBold
	inviteBtn.TextColor3 = GameConfig.Colors.SoftAmethyst
	inviteBtn.TextSize = 12
	inviteBtn.Text = "INVITE FRIENDS (+25% COINS)"
	inviteBtn.Parent = card
	styleBox(inviteBtn, GameConfig.Colors.SoftAmethyst, 5)

	inviteBtn.Activated:Connect(function()
		local ok, canInvite = pcall(function()
			return SocialService:CanSendGameInviteAsync(localPlayer)
		end)
		if ok and canInvite then
			pcall(function()
				SocialService:PromptGameInvite(localPlayer)
			end)
		end
	end)

	-- Anchor Stamina Bar (visible when Tethered)
	local anchorWrap = Instance.new("Frame")
	anchorWrap.Name = "AnchorMeter"
	anchorWrap.AnchorPoint = Vector2.new(0.5, 1)
	anchorWrap.Position = UDim2.new(0.5, 0, 1, -22)
	anchorWrap.Size = UDim2.fromOffset(220, 34)
	anchorWrap.BackgroundColor3 = GameConfig.Colors.Obsidian
	anchorWrap.BackgroundTransparency = 0.16
	anchorWrap.Visible = false
	anchorWrap.Parent = gui
	styleBox(anchorWrap, GameConfig.Colors.ChampagneGold, 5)

	local cue = Instance.new("TextLabel")
	cue.Size = UDim2.new(1, 0, 0, 18)
	cue.Position = UDim2.fromOffset(0, 2)
	cue.BackgroundTransparency = 1
	cue.Font = Enum.Font.GothamBold
	cue.TextColor3 = GameConfig.Colors.ChampagneGold
	cue.TextSize = 11
	cue.Text = "HOLD [E] TO ANCHOR CATCH"
	cue.Parent = anchorWrap
	anchorCueLabel = cue

	local barBg = Instance.new("Frame")
	barBg.Size = UDim2.new(1, -16, 0, 6)
	barBg.Position = UDim2.fromOffset(8, 22)
	barBg.BackgroundColor3 = GameConfig.Colors.MidnightPurple
	barBg.BorderSizePixel = 0
	barBg.Parent = anchorWrap

	local fill = Instance.new("Frame")
	fill.Size = UDim2.fromScale(1, 1)
	fill.BackgroundColor3 = GameConfig.Colors.ChampagneGold
	fill.BorderSizePixel = 0
	fill.Parent = barBg
	anchorBarFill = fill

	-- Incoming Invite Modal (bottom-center so it never overlaps the left rail on any viewport)
	local inv = Instance.new("Frame")
	inv.Name = "InvitePrompt"
	inv.AnchorPoint = Vector2.new(0.5, 1)
	inv.Position = UDim2.new(0.5, 0, 1, -136)
	inv.Size = UDim2.fromOffset(260, 88)
	inv.BackgroundColor3 = GameConfig.Colors.Obsidian
	inv.BackgroundTransparency = 0.08
	inv.Visible = false
	inv.Parent = gui
	styleBox(inv, GameConfig.Colors.ChampagneGold, 6)
	inviteCard = inv

	local invLabel = Instance.new("TextLabel")
	invLabel.Name = "InviteText"
	invLabel.Size = UDim2.new(1, -16, 0, 32)
	invLabel.Position = UDim2.fromOffset(8, 6)
	invLabel.BackgroundTransparency = 1
	invLabel.Font = Enum.Font.GothamBold
	invLabel.TextColor3 = GameConfig.Colors.CrispWhite
	invLabel.TextSize = 13
	invLabel.TextWrapped = true
	invLabel.Text = "Player wants to Tether!"
	invLabel.Parent = inv

	local acceptBtn = Instance.new("TextButton")
	acceptBtn.Size = UDim2.new(0.46, 0, 0, 32)
	acceptBtn.Position = UDim2.fromOffset(8, 46)
	acceptBtn.BackgroundColor3 = GameConfig.Colors.ChampagneGold
	acceptBtn.Font = Enum.Font.GothamBold
	acceptBtn.TextColor3 = GameConfig.Colors.Obsidian
	acceptBtn.TextSize = 13
	acceptBtn.Text = "ACCEPT"
	acceptBtn.Parent = inv
	styleBox(acceptBtn, GameConfig.Colors.ChampagneGold, 5)

	local declineBtn = Instance.new("TextButton")
	declineBtn.Size = UDim2.new(0.46, 0, 0, 32)
	declineBtn.Position = UDim2.new(0.54, -8, 0, 46)
	declineBtn.BackgroundColor3 = GameConfig.Colors.MidnightPurple
	declineBtn.Font = Enum.Font.GothamBold
	declineBtn.TextColor3 = GameConfig.Colors.CrispWhite
	declineBtn.TextSize = 13
	declineBtn.Text = "DECLINE"
	declineBtn.Parent = inv
	styleBox(declineBtn, GameConfig.Colors.SoftAmethyst, 5)

	acceptBtn.Activated:Connect(function()
		if pendingInviterId then
			Net.GetEvent("RespondTether"):FireServer(pendingInviterId, true)
			pendingInviterId = nil
		end
		inv.Visible = false
	end)

	declineBtn.Activated:Connect(function()
		if pendingInviterId then
			Net.GetEvent("RespondTether"):FireServer(pendingInviterId, false)
			pendingInviterId = nil
		end
		inv.Visible = false
	end)
end

local function tryClickPlayerToTether(screenPos: Vector2)
	if isLinked then
		return
	end
	local camera = Workspace.CurrentCamera
	if not camera then
		return
	end
	local ray = camera:ViewportPointToRay(screenPos.X, screenPos.Y)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	if localPlayer.Character then
		params.FilterDescendantsInstances = { localPlayer.Character }
	end

	local result = Workspace:Raycast(ray.Origin, ray.Direction * 120, params)
	if not result or not result.Instance then
		return
	end

	local model = result.Instance:FindFirstAncestorOfClass("Model")
	if not model then
		return
	end
	local target = Players:GetPlayerFromCharacter(model)
	if target and target ~= localPlayer then
		Net.GetEvent("RequestTether"):FireServer(target.UserId)
	end
end

function TetherUiController.Init()
	buildUi()
end

function TetherUiController.Start()
	Net.GetEvent("TetherInviteReceived").OnClientEvent:Connect(function(data: {
		InviterUserId: number,
		InviterName: string,
	})
		pendingInviterId = data.InviterUserId
		if inviteCard then
			local label = inviteCard:FindFirstChild("InviteText")
			if label and label:IsA("TextLabel") then
				label.Text = `{data.InviterName} wants to Tether!`
			end
			inviteCard.Visible = true
		end
	end)

	Net.GetEvent("TetherStateChanged").OnClientEvent:Connect(function(state: {
		Linked: boolean,
		PartnerName: string?,
		IsFriendBonus: boolean,
	})
		isLinked = state.Linked
		if statusText and actionBtn then
			if state.Linked then
				local bonus = if state.IsFriendBonus then " · +25% FRIEND" else ""
				statusText.Text = `LINKED: {state.PartnerName or "Partner"}{bonus}`
				actionBtn.Text = "UNTETHER"
				actionBtn.TextColor3 = GameConfig.Colors.DangerRed
			else
				statusText.Text = "SOLO · CLICK PLAYER TO LINK"
				actionBtn.Text = "FIND PARTNER"
				actionBtn.TextColor3 = GameConfig.Colors.ChampagneGold
			end
		end
		if anchorCueLabel and anchorCueLabel.Parent and anchorCueLabel.Parent:IsA("Frame") then
			anchorCueLabel.Parent.Visible = state.Linked
		end
		if tetherCard then
			tetherCard.Visible = true
		end
	end)

	Net.GetEvent("AnchorFeedback").OnClientEvent:Connect(function(status: string, ratio: number)
		if anchorBarFill then
			anchorBarFill.Size = UDim2.fromScale(math.clamp(ratio, 0, 1), 1)
		end
		if anchorCueLabel then
			if status == "Locked" then
				anchorCueLabel.Text = "ANCHOR LOCKED · BRACING!"
				anchorCueLabel.TextColor3 = GameConfig.Colors.SuccessMint
			elseif status == "Exhausted" then
				anchorCueLabel.Text = "ANCHOR EXHAUSTED · RECHARGING"
				anchorCueLabel.TextColor3 = GameConfig.Colors.DangerRed
			else
				anchorCueLabel.Text = "HOLD [E] TO ANCHOR CATCH"
				anchorCueLabel.TextColor3 = GameConfig.Colors.ChampagneGold
			end
		end
	end)

	-- 1-click player tether on desktop mouse click or tap
	UserInputService.InputBegan:Connect(function(input: InputObject, processed: boolean)
		if processed then
			return
		end
		if input.UserInputType == Enum.UserInputType.MouseButton1 then
			tryClickPlayerToTether(UserInputService:GetMouseLocation())
		end
	end)
end

return TetherUiController
