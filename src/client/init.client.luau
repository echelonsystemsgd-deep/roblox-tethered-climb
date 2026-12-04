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

-- Deterministic Phase 1 Client Bootstrap: Net -> Init() -> Start()
Net.Init()

HudController.Init()
AltitudeLightingController.Init()
TetherUiController.Init()
MobileControlsController.Init()
SoundAndJuiceController.Init()

HudController.Start()
AltitudeLightingController.Start()
TetherUiController.Start()
MobileControlsController.Start()
SoundAndJuiceController.Start()

print("[TETHERED] Client Phase 1 initialized cleanly.")
