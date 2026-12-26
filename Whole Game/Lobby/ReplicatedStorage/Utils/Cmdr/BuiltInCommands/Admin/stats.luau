--// Configuration \\--

return {
	Name = "stats",
	Description = "Set Damage, Range and SPA tiers in one command.",
	Group = "DefaultAdmin",
	Args = {
		{ Type = "player", Name = "Target", Description = "Player who owns the unit." },
		{ Type = "lobbyUnit", Name = "Unit", Description = "Choose a unit name." },
		{ Type = "lobbyStatTier", Name = "Damage", Description = "Damage tier." },
		{ Type = "lobbyStatTier", Name = "Range", Description = "Range tier." },
		{ Type = "lobbyStatTier", Name = "SPA", Description = "SPA tier." },
		{
			Type = "integer",
			Name = "Copy",
			Description = "Copy number if multiple are owned.",
			Optional = true,
		},
	},
}
