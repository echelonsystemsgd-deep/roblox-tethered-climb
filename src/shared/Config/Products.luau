--!strict

export type DevProductInfo = {
	Key: string,
	ProductId: number, -- Replace 0 with real Creator Hub Developer Product ID before live launch
	DisplayName: string,
	PriceRobux: number,
	Description: string,
}

export type GamePassInfo = {
	Key: string,
	PassId: number, -- Replace 0 with real Creator Hub Game Pass ID before live launch
	DisplayName: string,
	PriceRobux: number,
	Description: string,
}

local Products = {
	DevProducts = {
		INSTANT_SAVE = {
			Key = "INSTANT_SAVE",
			ProductId = 3739491853,
			DisplayName = "Instant Save / Rewind",
			PriceRobux = 39,
			Description = "Rewind instantly to your last verified safe ledge with 1.5s protection.",
		},
		DUO_RESCUE = {
			Key = "DUO_RESCUE",
			ProductId = 3739492117,
			DisplayName = "Duo Rescue — Save Both",
			PriceRobux = 59,
			Description = "Rewind BOTH you and your tethered partner back to safety with a heroic server toast.",
		},
		SKIP_STAGE = {
			Key = "SKIP_STAGE",
			ProductId = 3739492304,
			DisplayName = "Skip Stage",
			PriceRobux = 49,
			Description = "Advance immediately to the next stage checkpoint (disabled on Stage 50).",
		},
		SAVE_TOKEN_PACK_3 = {
			Key = "SAVE_TOKEN_PACK_3",
			ProductId = 0,
			DisplayName = "3x Instant Save Pack",
			PriceRobux = 99,
			Description = "Stockpile 3 Instant Save tokens for high-altitude emergencies.",
		},
		SERVER_LOW_GRAVITY = {
			Key = "SERVER_LOW_GRAVITY",
			ProductId = 3739492611,
			DisplayName = "Server Low Gravity (3m)",
			PriceRobux = 99,
			Description = "Lower gravity for the entire server for 3 minutes with your name in lights.",
		},
		SERVER_DOUBLE_COINS = {
			Key = "SERVER_DOUBLE_COINS",
			ProductId = 3739492736,
			DisplayName = "Server 2x Coins (10m)",
			PriceRobux = 129,
			Description = "Double all Coin drops for everyone in the server for 10 minutes.",
		},
		STARTER_PACK = {
			Key = "STARTER_PACK",
			ProductId = 3739492819,
			DisplayName = "Starter Climb Pack",
			PriceRobux = 79,
			Description = "One-time bundle: Jump Coil boost + 1 Free Instant Save Token + Champagne Gold Trail.",
		},
		MYTHIC_TETHER_BUNDLE = {
			Key = "MYTHIC_TETHER_BUNDLE",
			ProductId = 3739492957,
			DisplayName = "Mythic Tether Bundle",
			PriceRobux = 499,
			Description = "Exclusive Lightning & Molten Gold Rope Skins + Void Aura + 5 Instant Save Tokens.",
		},
		HOST_TOURNAMENT = {
			Key = "HOST_TOURNAMENT",
			ProductId = 3739493258,
			DisplayName = "Host 2x Jackpot Tournament",
			PriceRobux = 99,
			Description = "Instantly launch a 5-minute Sovereign Rush competition for the entire server with 2x Coin prizes!",
		},
		CREATE_CLAN = {
			Key = "CREATE_CLAN",
			ProductId = 0,
			DisplayName = "Instant Clan Charter",
			PriceRobux = 149,
			Description = "Found your own Climbing Clan immediately with a custom 4-letter Tag and +10% Clan Coin Aura.",
		},
		CLAN_SLOT_EXPANSION = {
			Key = "CLAN_SLOT_EXPANSION",
			ProductId = 0,
			DisplayName = "Clan Capacity +10 Slots",
			PriceRobux = 79,
			Description = "Expand your Climbing Clan roster by +10 members to dominate the Weekly Clan Leaderboard.",
		},
		COINS_500 = {
			Key = "COINS_500",
			ProductId = 3739493593,
			DisplayName = "500 Coins Pouch",
			PriceRobux = 49,
			Description = "Instant +500 Coins to unlock Trails, Rope Skins, Emotes, and Climber Gear.",
		},
		COINS_1500 = {
			Key = "COINS_1500",
			ProductId = 3739493726,
			DisplayName = "1,500 Coins Chest",
			PriceRobux = 129,
			Description = "Instant +1,500 Coins — unlock Auras, Titles, and Lightning Rope Skin.",
		},
		COINS_5000 = {
			Key = "COINS_5000",
			ProductId = 3739493833,
			DisplayName = "5,000 Coins Vault",
			PriceRobux = 349,
			Description = "Instant +5,000 Coins — enough to found a Clan or deck out your full avatar!",
		},
		COINS_15000 = {
			Key = "COINS_15000",
			ProductId = 3739493959,
			DisplayName = "15,000 Sovereign Hoard",
			PriceRobux = 799,
			Description = "Massive +15,000 Coins hoard for every Mythic Skin, Gear tier, and Title.",
		},
	} :: { [string]: DevProductInfo },

	GamePasses = {
		GRAVITY_COIL = {
			Key = "GRAVITY_COIL",
			PassId = 2111094756,
			DisplayName = "Gravity & Speed Coil",
			PriceRobux = 199,
			Description = "Toggleable mobility coil (auto-disabled in Pure Skill speedrun mode).",
		},
		CHECKPOINT_LOCK = {
			Key = "CHECKPOINT_LOCK",
			PassId = 2109551770,
			DisplayName = "Persistent Checkpoint Lock",
			PriceRobux = 249,
			Description = "Saves your highest stage across sessions (optional Restart from 0m anytime).",
		},
		VIP_CROWN = {
			Key = "VIP_CROWN",
			PassId = 2107506805,
			DisplayName = "VIP Crown & 2x Coins",
			PriceRobux = 349,
			Description = "Floating Champagne Gold VIP Crown, Amethyst-Gold Aura, and permanent 2x Coins.",
		},
	} :: { [string]: GamePassInfo },
}

function Products.GetDevProductById(productId: number): DevProductInfo?
	if productId <= 0 then
		return nil
	end
	for _, info in pairs(Products.DevProducts) do
		if info.ProductId == productId then
			return info
		end
	end
	return nil
end

function Products.GetGamePassById(passId: number): GamePassInfo?
	if passId <= 0 then
		return nil
	end
	for _, info in pairs(Products.GamePasses) do
		if info.PassId == passId then
			return info
		end
	end
	return nil
end

return Products
