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
			PrimaryColor = Color3.fromRGB(20, 17, 30),
			AccentColor = Color3.fromRGB(183, 148, 246),
			TrimColor = Color3.fromRGB(212, 175, 55),
			Ambient = Color3.fromRGB(20, 15, 34),
			OutdoorAmbient = Color3.fromRGB(32, 26, 52),
			AtmosphereColor = Color3.fromRGB(28, 20, 48),
			AtmosphereDecay = Color3.fromRGB(14, 10, 24),
			AtmosphereDensity = 0.32,
			ClockTime = 21.0,
			Brightness = 2.1,
		},
		{
			Id = 2,
			Name = "AMETHYST SPIRES",
			MinMeters = 100,
			MaxMeters = 200,
			PrimaryColor = Color3.fromRGB(30, 20, 52),
			AccentColor = Color3.fromRGB(183, 148, 246),
			TrimColor = Color3.fromRGB(224, 192, 92),
			Ambient = Color3.fromRGB(40, 24, 72),
			OutdoorAmbient = Color3.fromRGB(58, 38, 96),
			AtmosphereColor = Color3.fromRGB(72, 46, 122),
			AtmosphereDecay = Color3.fromRGB(28, 16, 52),
			AtmosphereDensity = 0.28,
			ClockTime = 20.0,
			Brightness = 2.4,
		},
		{
			Id = 3,
			Name = "MIDNIGHT WINDWAY",
			MinMeters = 200,
			MaxMeters = 300,
			PrimaryColor = Color3.fromRGB(18, 24, 46),
			AccentColor = Color3.fromRGB(144, 196, 255),
			TrimColor = Color3.fromRGB(212, 175, 55),
			Ambient = Color3.fromRGB(24, 34, 68),
			OutdoorAmbient = Color3.fromRGB(40, 56, 98),
			AtmosphereColor = Color3.fromRGB(48, 68, 118),
			AtmosphereDecay = Color3.fromRGB(18, 24, 44),
			AtmosphereDensity = 0.25,
			ClockTime = 19.2,
			Brightness = 2.5,
		},
		{
			Id = 4,
			Name = "VIOLET STRATOSPHERE",
			MinMeters = 300,
			MaxMeters = 400,
			PrimaryColor = Color3.fromRGB(38, 22, 68),
			AccentColor = Color3.fromRGB(205, 168, 255),
			TrimColor = Color3.fromRGB(240, 204, 102),
			Ambient = Color3.fromRGB(56, 32, 96),
			OutdoorAmbient = Color3.fromRGB(78, 48, 132),
			AtmosphereColor = Color3.fromRGB(108, 72, 176),
			AtmosphereDecay = Color3.fromRGB(44, 24, 78),
			AtmosphereDensity = 0.2,
			ClockTime = 18.4,
			Brightness = 2.7,
		},
		{
			Id = 5,
			Name = "CHAMPAGNE GOLD SUMMIT",
			MinMeters = 400,
			MaxMeters = 500,
			PrimaryColor = Color3.fromRGB(44, 34, 58),
			AccentColor = Color3.fromRGB(245, 224, 152),
			TrimColor = Color3.fromRGB(212, 175, 55),
			Ambient = Color3.fromRGB(82, 64, 92),
			OutdoorAmbient = Color3.fromRGB(132, 106, 78),
			AtmosphereColor = Color3.fromRGB(198, 162, 108),
			AtmosphereDecay = Color3.fromRGB(96, 72, 118),
			AtmosphereDensity = 0.16,
			ClockTime = 17.6,
			Brightness = 3.1,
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
