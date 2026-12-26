--// Setup \\--

return {

	EnableStudioSaving = false,
	LiveDataStoreName = "AnimeDefenseLobby_v1",
	StudioDataStoreName = "AnimeDefenseLobby_StudioTest_v1",
	SummonPrice = 100,
	SellRefundRate = 0.5,
	BannerRefreshSeconds = 3600,
	MaxInventory = 100,
	MaxEquipped = 5,

	StudioRarityWeights = {
		{ "Common", 50 },
		{ "Uncommon", 28 },
		{ "Rare", 16 },
		{ "Epic", 5.5 },
		{ "Legendary", 0.45 },
		{ "Mythic", 0.045 },
		{ "Omega", 0.005 },
	},

	StudioPityLimits = { Legendary = 100, Mythic = 1000, Omega = 5000 },

	StatRarityFactors = {
		Common = 1,
		Uncommon = 1.025,
		Rare = 1.05,
		Epic = 1.075,
		Legendary = 1.3,
		Mythic = 1.6,
		Omega = 2,
	},
	RarityRank = {
		Common = 0,
		Uncommon = 1,
		Rare = 2,
		Epic = 3,
		Legendary = 4,
		Mythic = 5,
		Omega = 6,
	},

	TierWeights = {
		{ "F", 65 },
		{ "E", 23 },
		{ "D", 8 },
		{ "C", 2.5 },
		{ "B", 1 },
		{ "A", 0.4 },
		{
			"S",
			0.1,
		},
	},
	Multipliers = {
		F = { Power = 1, Speed = 1 },
		E = { Power = 1.12, Speed = 1.05 },
		D = { Power = 1.25, Speed = 1.10 },
		C = { Power = 1.40, Speed = 1.20 },
		B = { Power = 1.60, Speed = 1.35 },
		A = { Power = 1.85, Speed = 1.50 },
		S = { Power = 2.15, Speed = 1.70 },
	},
	Unit = {
		Id = "TempUnit",
		Name = "Temp Unit",
		Rarity = "Common",
		Level = 1,
		Damage = 5,
		Range = 10,
		SPA = 5,
	},
}
