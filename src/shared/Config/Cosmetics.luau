--!strict

export type CosmeticCategory = "Trail" | "RopeSkin" | "Aura" | "Gear" | "Emote" | "Title"

export type CosmeticItem = {
	Id: string,
	Category: CosmeticCategory,
	Name: string,
	PriceCoins: number,
	PrimaryColor: Color3,
	SecondaryColor: Color3,
	Description: string,
}

export type PlaytimeChestDef = {
	Id: string,
	Label: string,
	RequiredSeconds: number,
	Coins: number,
	BonusSaveTokens: number,
}

local Cosmetics = {
	Items = {
		-- TRAILS
		{
			Id = "Trail_AmethystRibbon",
			Category = "Trail",
			Name = "Amethyst Ribbon",
			PriceCoins = 150,
			PrimaryColor = Color3.fromRGB(183, 148, 246),
			SecondaryColor = Color3.fromRGB(108, 72, 186),
			Description = "Luminous amethyst ribbon trailing every leap.",
		},
		{
			Id = "Trail_ChampagneGold",
			Category = "Trail",
			Name = "Champagne Gold",
			PriceCoins = 350,
			PrimaryColor = Color3.fromRGB(212, 175, 55),
			SecondaryColor = Color3.fromRGB(245, 224, 152),
			Description = "Signature gilded trail of Summit climbers.",
		},
		{
			Id = "Trail_Starlight",
			Category = "Trail",
			Name = "Stratosphere Starlight",
			PriceCoins = 750,
			PrimaryColor = Color3.fromRGB(245, 244, 240),
			SecondaryColor = Color3.fromRGB(144, 196, 255),
			Description = "Crisp white-blue comet streak across the sky.",
		},

		-- ROPE SKINS (Applied live to Elastic Tether Beam!)
		{
			Id = "Rope_GoldChain",
			Category = "RopeSkin",
			Name = "Champagne Gold Link",
			PriceCoins = 250,
			PrimaryColor = Color3.fromRGB(212, 175, 55),
			SecondaryColor = Color3.fromRGB(255, 236, 170),
			Description = "Solid radiant champagne-gold tether line.",
		},
		{
			Id = "Rope_Lightning",
			Category = "RopeSkin",
			Name = "Stratosphere Lightning",
			PriceCoins = 600,
			PrimaryColor = Color3.fromRGB(120, 210, 255),
			SecondaryColor = Color3.fromRGB(245, 250, 255),
			Description = "High-voltage electric cyan tether arc.",
		},
		{
			Id = "Rope_MoltenGold",
			Category = "RopeSkin",
			Name = "Molten Sovereign",
			PriceCoins = 1200,
			PrimaryColor = Color3.fromRGB(255, 175, 45),
			SecondaryColor = Color3.fromRGB(255, 92, 64),
			Description = "Blazing molten gold-amber prestige tether.",
		},

		-- AURAS
		{
			Id = "Aura_AmethystGlow",
			Category = "Aura",
			Name = "Amethyst Mist",
			PriceCoins = 300,
			PrimaryColor = Color3.fromRGB(183, 148, 246),
			SecondaryColor = Color3.fromRGB(92, 56, 168),
			Description = "Subtle rising amethyst embers around your avatar.",
		},
		{
			Id = "Aura_GoldHalo",
			Category = "Aura",
			Name = "Summit Gold Aura",
			PriceCoins = 800,
			PrimaryColor = Color3.fromRGB(212, 175, 55),
			SecondaryColor = Color3.fromRGB(255, 240, 190),
			Description = "Radiant champagne-gold sparkles worthy of 500m.",
		},
		{
			Id = "Aura_Void",
			Category = "Aura",
			Name = "Obsidian Void Aura",
			PriceCoins = 1500,
			PrimaryColor = Color3.fromRGB(32, 18, 64),
			SecondaryColor = Color3.fromRGB(183, 148, 246),
			Description = "Dark architectural obsidian mist with violet sparks.",
		},

		-- FUNCTIONAL CLIMBER GEAR (Auto-disabled in Pure Skill speedruns)
		{
			Id = "Gear_ChalkGloves",
			Category = "Gear",
			Name = "Chalk Grip Gloves",
			PriceCoins = 300,
			PrimaryColor = Color3.fromRGB(245, 244, 240),
			SecondaryColor = Color3.fromRGB(183, 148, 246),
			Description = "Reduces Zone 4 ice slip & improves landing stability.",
		},
		{
			Id = "Gear_AnchorCapacitor",
			Category = "Gear",
			Name = "Anchor Capacitor",
			PriceCoins = 450,
			PrimaryColor = Color3.fromRGB(212, 175, 55),
			SecondaryColor = Color3.fromRGB(110, 231, 183),
			Description = "Extends maximum ANCHOR catch stamina from 5s to 7.5s.",
		},
		{
			Id = "Gear_KineticReel",
			Category = "Gear",
			Name = "Kinetic Rope Reel",
			PriceCoins = 600,
			PrimaryColor = Color3.fromRGB(120, 210, 255),
			SecondaryColor = Color3.fromRGB(212, 175, 55),
			Description = "Boosts upward jump recovery (+3 JumpPower) when climbing.",
		},

		-- SOCIAL & VICTORY EMOTES
		{
			Id = "Emote_CrownSalute",
			Category = "Emote",
			Name = "Crown Salute",
			PriceCoins = 250,
			PrimaryColor = Color3.fromRGB(212, 175, 55),
			SecondaryColor = Color3.fromRGB(245, 224, 152),
			Description = "Regal victory salute animation at checkpoints & Summit.",
		},
		{
			Id = "Emote_SovereignBow",
			Category = "Emote",
			Name = "Sovereign Bow",
			PriceCoins = 400,
			PrimaryColor = Color3.fromRGB(183, 148, 246),
			SecondaryColor = Color3.fromRGB(212, 175, 55),
			Description = "Dramatic dark-luxury bow after clutching a stage.",
		},

		-- OVERHEAD TITLES
		{
			Id = "Title_Unbroken",
			Category = "Title",
			Name = "[UNBROKEN]",
			PriceCoins = 500,
			PrimaryColor = Color3.fromRGB(110, 231, 183),
			SecondaryColor = Color3.fromRGB(245, 244, 240),
			Description = "Displays [UNBROKEN] overhead title above your avatar.",
		},
		{
			Id = "Title_Sovereign",
			Category = "Title",
			Name = "[SOVEREIGN]",
			PriceCoins = 1200,
			PrimaryColor = Color3.fromRGB(212, 175, 55),
			SecondaryColor = Color3.fromRGB(255, 236, 170),
			Description = "Displays prestigious Champagne Gold [SOVEREIGN] title.",
		},
	} :: { CosmeticItem },

	PlaytimeChests = {
		{
			Id = "Chest_5m",
			Label = "5 MIN CHEST",
			RequiredSeconds = 300,
			Coins = 75,
			BonusSaveTokens = 0,
		},
		{
			Id = "Chest_15m",
			Label = "15 MIN CHEST",
			RequiredSeconds = 900,
			Coins = 200,
			BonusSaveTokens = 0,
		},
		{
			Id = "Chest_30m",
			Label = "30 MIN CHEST",
			RequiredSeconds = 1800,
			Coins = 500,
			BonusSaveTokens = 1,
		},
	} :: { PlaytimeChestDef },

	DailyStreakRewards = {
		[1] = { Coins = 50, SaveTokens = 0 },
		[2] = { Coins = 100, SaveTokens = 0 },
		[3] = { Coins = 150, SaveTokens = 0 },
		[4] = { Coins = 225, SaveTokens = 0 },
		[5] = { Coins = 325, SaveTokens = 0 },
		[6] = { Coins = 450, SaveTokens = 0 },
		[7] = { Coins = 750, SaveTokens = 1 },
	},

	CreatorCodes = {
		MERCIAN = { Coins = 250, Label = "Mercian Wealth Launch Bonus" },
		TETHERED = { Coins = 200, Label = "TETHERED Community Code" },
		SUMMIT500 = { Coins = 300, Label = "500m Summit Climber Code" },
	} :: { [string]: { Coins: number, Label: string } },
}

function Cosmetics.GetItemById(id: string): CosmeticItem?
	for _, item in ipairs(Cosmetics.Items) do
		if item.Id == id then
			return item
		end
	end
	return nil
end

return Cosmetics
