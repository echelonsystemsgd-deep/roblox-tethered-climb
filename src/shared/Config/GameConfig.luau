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

	-- 5 Deep Cosmic Dark-Luxury Altitude Zones (Cerbo-inspired obsidian night sky + bright crisp lit geometry)
	Zones = {
		{
			Id = 1,
			Name = "OBSIDIAN FOUNDRY",
			MinMeters = 0,
			MaxMeters = 100,
			PrimaryColor = Color3.fromRGB(52, 42, 74),
			AccentColor = Color3.fromRGB(183, 148, 246),
			TrimColor = Color3.fromRGB(212, 175, 55),
			Ambient = Color3.fromRGB(122, 108, 162),
			OutdoorAmbient = Color3.fromRGB(142, 128, 184),
			AtmosphereColor = Color3.fromRGB(36, 24, 68),
			AtmosphereDecay = Color3.fromRGB(14, 10, 28),
			AtmosphereDensity = 0.28,
			ClockTime = 0.5,
			Brightness = 2.6,
		},
		{
			Id = 2,
			Name = "AMETHYST SPIRES",
			MinMeters = 100,
			MaxMeters = 200,
			PrimaryColor = Color3.fromRGB(64, 46, 102),
			AccentColor = Color3.fromRGB(183, 148, 246),
			TrimColor = Color3.fromRGB(224, 192, 92),
			Ambient = Color3.fromRGB(134, 108, 184),
			OutdoorAmbient = Color3.fromRGB(154, 126, 206),
			AtmosphereColor = Color3.fromRGB(72, 42, 128),
			AtmosphereDecay = Color3.fromRGB(24, 14, 48),
			AtmosphereDensity = 0.25,
			ClockTime = 23.2,
			Brightness = 2.8,
		},
		{
			Id = 3,
			Name = "MIDNIGHT WINDWAY",
			MinMeters = 200,
			MaxMeters = 300,
			PrimaryColor = Color3.fromRGB(46, 60, 100),
			AccentColor = Color3.fromRGB(144, 196, 255),
			TrimColor = Color3.fromRGB(212, 175, 55),
			Ambient = Color3.fromRGB(108, 130, 178),
			OutdoorAmbient = Color3.fromRGB(128, 152, 204),
			AtmosphereColor = Color3.fromRGB(44, 68, 124),
			AtmosphereDecay = Color3.fromRGB(16, 24, 52),
			AtmosphereDensity = 0.22,
			ClockTime = 22.4,
			Brightness = 2.9,
		},
		{
			Id = 4,
			Name = "VIOLET STRATOSPHERE",
			MinMeters = 300,
			MaxMeters = 400,
			PrimaryColor = Color3.fromRGB(74, 48, 118),
			AccentColor = Color3.fromRGB(205, 168, 255),
			TrimColor = Color3.fromRGB(240, 204, 102),
			Ambient = Color3.fromRGB(142, 110, 196),
			OutdoorAmbient = Color3.fromRGB(168, 136, 222),
			AtmosphereColor = Color3.fromRGB(98, 62, 164),
			AtmosphereDecay = Color3.fromRGB(36, 20, 68),
			AtmosphereDensity = 0.19,
			ClockTime = 21.2,
			Brightness = 3.1,
		},
		{
			Id = 5,
			Name = "CHAMPAGNE GOLD SUMMIT",
			MinMeters = 400,
			MaxMeters = 500,
			PrimaryColor = Color3.fromRGB(84, 68, 98),
			AccentColor = Color3.fromRGB(245, 224, 152),
			TrimColor = Color3.fromRGB(212, 175, 55),
			Ambient = Color3.fromRGB(168, 146, 158),
			OutdoorAmbient = Color3.fromRGB(204, 178, 142),
			AtmosphereColor = Color3.fromRGB(178, 142, 92),
			AtmosphereDecay = Color3.fromRGB(72, 52, 92),
			AtmosphereDensity = 0.15,
			ClockTime = 18.2,
			Brightness = 3.4,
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
