--!strict

export type ZoneTheme = {
	Id: number,
	Name: string,
	MinMeters: number,
	MaxMeters: number,
	PrimaryColor: Color3,
	AccentColor: Color3,
	TrimColor: Color3,
	Ambient: Color3,
	OutdoorAmbient: Color3,
	AtmosphereColor: Color3,
	AtmosphereDecay: Color3,
	AtmosphereDensity: number,
	ClockTime: number,
	Brightness: number,
}

local GameConfig = {
	-- Visual Identity Tokens (Dark-Luxury Architectural)
	Colors = {
		Obsidian = Color3.fromRGB(10, 8, 18),
		MidnightPurple = Color3.fromRGB(21, 14, 38),
		SlateDark = Color3.fromRGB(26, 22, 38),
		SoftAmethyst = Color3.fromRGB(183, 148, 246),
		ChampagneGold = Color3.fromRGB(212, 175, 55),
		CrispWhite = Color3.fromRGB(245, 244, 240),
		DangerRed = Color3.fromRGB(235, 87, 108),
		SuccessMint = Color3.fromRGB(110, 231, 183),
	},

	-- Altitude & Tower Scale
	Tower = {
		StudsPerMeter = 3.5,
		BaseY = 4,
		MaxMeters = 500,
		TotalStages = 50,
		Phase1Stages = 15,
		VoidRespawnY = -45,
		FallSaveTriggerStuds = 25,
	},

	-- Elastic 2-Player Tether Physics
	Tether = {
		RopeLength = 18,
		MaxInviteDistance = 60,
		InviteTimeoutSeconds = 15,
		TensionStartRatio = 0.85,
		SpringStiffness = 16,
		SpringDamping = 2.6,
		MaxPullImpulse = 95,
		PartnerRejoinGraceSeconds = 2.0,
		FriendCoinMultiplier = 1.25,
	},

	-- Mid-Air Catch / ANCHOR Mechanic
	Anchor = {
		MaxStaminaSeconds = 5.0,
		RechargePerSecond = 1.25,
		MinActivationStamina = 0.35,
		MaxBraceForce = 55000,
		Responsiveness = 45,
		CatchShakeIntensity = 0.45,
	},

	-- Base Rewards
	Economy = {
		CheckpointBaseCoins = 15,
		StageCoinScale = 2,
	},

	-- 5 Atmospheric Altitude Zones (0m -> 500m)
	Zones = {
		{
			Id = 1,
			Name = "OBSIDIAN FOUNDRY",
			MinMeters = 0,
			MaxMeters = 100,
			PrimaryColor = Color3.fromRGB(46, 38, 64),
			AccentColor = Color3.fromRGB(183, 148, 246),
			TrimColor = Color3.fromRGB(212, 175, 55),
			Ambient = Color3.fromRGB(96, 82, 134),
			OutdoorAmbient = Color3.fromRGB(128, 112, 168),
			AtmosphereColor = Color3.fromRGB(94, 72, 142),
			AtmosphereDecay = Color3.fromRGB(48, 36, 82),
			AtmosphereDensity = 0.24,
			ClockTime = 17.6,
			Brightness = 2.8,
		},
		{
			Id = 2,
			Name = "AMETHYST SPIRES",
			MinMeters = 100,
			MaxMeters = 200,
			PrimaryColor = Color3.fromRGB(58, 42, 92),
			AccentColor = Color3.fromRGB(183, 148, 246),
			TrimColor = Color3.fromRGB(224, 192, 92),
			Ambient = Color3.fromRGB(112, 86, 158),
			OutdoorAmbient = Color3.fromRGB(144, 116, 192),
			AtmosphereColor = Color3.fromRGB(124, 88, 186),
			AtmosphereDecay = Color3.fromRGB(58, 38, 102),
			AtmosphereDensity = 0.22,
			ClockTime = 17.2,
			Brightness = 3.0,
		},
		{
			Id = 3,
			Name = "MIDNIGHT WINDWAY",
			MinMeters = 200,
			MaxMeters = 300,
			PrimaryColor = Color3.fromRGB(40, 52, 88),
			AccentColor = Color3.fromRGB(144, 196, 255),
			TrimColor = Color3.fromRGB(212, 175, 55),
			Ambient = Color3.fromRGB(86, 106, 154),
			OutdoorAmbient = Color3.fromRGB(118, 142, 196),
			AtmosphereColor = Color3.fromRGB(92, 124, 186),
			AtmosphereDecay = Color3.fromRGB(42, 56, 98),
			AtmosphereDensity = 0.2,
			ClockTime = 16.8,
			Brightness = 3.1,
		},
		{
			Id = 4,
			Name = "VIOLET STRATOSPHERE",
			MinMeters = 300,
			MaxMeters = 400,
			PrimaryColor = Color3.fromRGB(66, 44, 108),
			AccentColor = Color3.fromRGB(205, 168, 255),
			TrimColor = Color3.fromRGB(240, 204, 102),
			Ambient = Color3.fromRGB(124, 92, 176),
			OutdoorAmbient = Color3.fromRGB(156, 122, 208),
			AtmosphereColor = Color3.fromRGB(146, 106, 212),
			AtmosphereDecay = Color3.fromRGB(72, 46, 124),
			AtmosphereDensity = 0.18,
			ClockTime = 16.2,
			Brightness = 3.3,
		},
		{
			Id = 5,
			Name = "CHAMPAGNE GOLD SUMMIT",
			MinMeters = 400,
			MaxMeters = 500,
			PrimaryColor = Color3.fromRGB(78, 62, 92),
			AccentColor = Color3.fromRGB(245, 224, 152),
			TrimColor = Color3.fromRGB(212, 175, 55),
			Ambient = Color3.fromRGB(154, 132, 146),
			OutdoorAmbient = Color3.fromRGB(196, 168, 132),
			AtmosphereColor = Color3.fromRGB(224, 188, 128),
			AtmosphereDecay = Color3.fromRGB(128, 98, 148),
			AtmosphereDensity = 0.14,
			ClockTime = 15.6,
			Brightness = 3.6,
		},
	} :: { ZoneTheme },
}

function GameConfig.StudsToMeters(worldY: number): number
	local meters = (worldY - GameConfig.Tower.BaseY) / GameConfig.Tower.StudsPerMeter
	return math.clamp(meters, 0, GameConfig.Tower.MaxMeters)
end

function GameConfig.MetersToStuds(meters: number): number
	return GameConfig.Tower.BaseY + (meters * GameConfig.Tower.StudsPerMeter)
end

function GameConfig.GetZoneForMeters(meters: number): ZoneTheme
	for _, zone in ipairs(GameConfig.Zones) do
		if meters >= zone.MinMeters and meters <= zone.MaxMeters then
			return zone
		end
	end
	return GameConfig.Zones[1]
end

return GameConfig
