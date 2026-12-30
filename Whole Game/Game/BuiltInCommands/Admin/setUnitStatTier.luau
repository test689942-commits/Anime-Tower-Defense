--// Configuration \\--

return {
	Name = "setUnitStatTier",
	Aliases = { "stat" },
	Description = "Set one owned unit's stat tier.",
	Group = "DefaultAdmin",
	Args = {
		{ Type = "player", Name = "Target", Description = "Player who owns the unit." },
		{ Type = "lobbyUnit", Name = "Unit", Description = "Choose a unit name." },
		{ Type = "lobbyStat", Name = "Stat", Description = "Damage, Range, SPA, or All." },
		{ Type = "lobbyStatTier", Name = "Tier", Description = "F, E, D, C, B, A, or S." },
		{
			Type = "integer",
			Name = "Copy",
			Description = "Copy number if multiple are owned, in inventory order.",
			Optional = true,
		},
	},
}
