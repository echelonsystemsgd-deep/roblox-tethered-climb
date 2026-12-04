--!strict

local ContextActionService = game:GetService("ContextActionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared.Config.GameConfig)
local Net = require(Shared.Net)

local localPlayer = Players.LocalPlayer

local MobileControlsController = {}

local anchorTouchBtn: TextButton? = nil
local isHoldingAnchor = false

local function setAnchor(active: boolean)
	if isHoldingAnchor == active then
		return
	end
	isHoldingAnchor = active
	Net.GetEvent("SetAnchorState"):FireServer(active)

	if anchorTouchBtn then
		anchorTouchBtn.BackgroundColor3 = if active then GameConfig.Colors.ChampagneGold else GameConfig.Colors.Obsidian
		anchorTouchBtn.TextColor3 = if active then GameConfig.Colors.Obsidian else GameConfig.Colors.ChampagneGold
	end
end

local function buildTouchAnchorButton()
	local playerGui = localPlayer:WaitForChild("PlayerGui")
	local gui = Instance.new("ScreenGui")
	gui.Name = "TetheredMobileControls"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.Parent = playerGui

	-- Positioned cleanly in lower-right thumb zone WITHOUT overlapping Roblox's default Jump button
	local btn = Instance.new("TextButton")
	btn.Name = "AnchorTouchButton"
	btn.AnchorPoint = Vector2.new(1, 1)
	btn.Position = UDim2.new(1, -130, 1, -110)
	btn.Size = UDim2.fromOffset(74, 74)
	btn.BackgroundColor3 = GameConfig.Colors.Obsidian
	btn.BackgroundTransparency = 0.14
	btn.Font = Enum.Font.GothamBold
	btn.TextColor3 = GameConfig.Colors.ChampagneGold
	btn.TextSize = 13
	btn.Text = "ANCHOR"
	btn.Visible = false
	btn.Parent = gui
	anchorTouchBtn = btn

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 8)
	corner.Parent = btn

	local stroke = Instance.new("UIStroke")
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Color = GameConfig.Colors.ChampagneGold
	stroke.Thickness = 2
	stroke.Parent = btn

	btn.InputBegan:Connect(function(input: InputObject)
		if
			input.UserInputType == Enum.UserInputType.Touch
			or input.UserInputType == Enum.UserInputType.MouseButton1
		then
			setAnchor(true)
		end
	end)

	btn.InputEnded:Connect(function(input: InputObject)
		if
			input.UserInputType == Enum.UserInputType.Touch
			or input.UserInputType == Enum.UserInputType.MouseButton1
		then
			setAnchor(false)
		end
	end)
end

function MobileControlsController.Init()
	buildTouchAnchorButton()
end

function MobileControlsController.Start()
	-- Desktop (E / F so LeftShift stays 100% free for Shift Lock!) + Gamepad (ButtonL2) bindings
	ContextActionService:BindAction("TetheredAnchor", function(_actionName: string, state: Enum.UserInputState)
		if state == Enum.UserInputState.Begin then
			setAnchor(true)
		elseif state == Enum.UserInputState.End or state == Enum.UserInputState.Cancel then
			setAnchor(false)
		end
		return Enum.ContextActionResult.Pass
	end, false, Enum.KeyCode.E, Enum.KeyCode.F, Enum.KeyCode.ButtonL2)

	-- Show mobile touch ANCHOR button automatically on touch devices when tethered
	Net.GetEvent("TetherStateChanged").OnClientEvent:Connect(function(state: { Linked: boolean })
		if anchorTouchBtn then
			local isTouchDevice = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
			anchorTouchBtn.Visible = state.Linked and isTouchDevice
		end
		if not state.Linked then
			setAnchor(false)
		end
	end)
end

return MobileControlsController
