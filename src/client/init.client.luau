--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Net = require(Shared.Net)

local Controllers = script:WaitForChild("Controllers")
local HudController = require(Controllers.HudController)
local AltitudeLightingController = require(Controllers.AltitudeLightingController)
local TetherUiController = require(Controllers.TetherUiController)
local MobileControlsController = require(Controllers.MobileControlsController)
local SoundAndJuiceController = require(Controllers.SoundAndJuiceController)
local MonetizationUiController = require(Controllers.MonetizationUiController)
local ShopController = require(Controllers.ShopController)
local StoryAndCinematicsController = require(Controllers.StoryAndCinematicsController)

-- Deterministic Client Bootstrap: Net -> Init() -> Start()
Net.Init()

HudController.Init()
AltitudeLightingController.Init()
TetherUiController.Init()
MobileControlsController.Init()
SoundAndJuiceController.Init()
MonetizationUiController.Init()
ShopController.Init()
StoryAndCinematicsController.Init()

HudController.Start()
AltitudeLightingController.Start()
TetherUiController.Start()
MobileControlsController.Start()
SoundAndJuiceController.Start()
MonetizationUiController.Start()
ShopController.Start()
StoryAndCinematicsController.Start()

print("[TETHERED] Client initialized cleanly (Cinematics, Story, Audio, HUD, Shop, Monetization).")
