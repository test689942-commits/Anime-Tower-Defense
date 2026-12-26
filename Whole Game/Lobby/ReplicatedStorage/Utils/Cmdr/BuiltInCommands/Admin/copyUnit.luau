--// Configuration \\--

return {
	Name = "copyUnit",
	Aliases = { "copy" },
	Description = "Copy an owned unit, including its level, XP, rarity, stats and trait.",
	Group = "DefaultAdmin",
	Args = {
		{ Type = "player", Name = "Target", Description = "Player who owns the unit." },
		{ Type = "lobbyUnit", Name = "Unit", Description = "Choose a unit name." },
		{
			Type = "integer",
			Name = "Copy",
			Description = "Source copy number if multiple are owned.",
			Optional = true,
		},
		{
			Type = "integer",
			Name = "Amount",
			Description = "Number of duplicates, defaults to one.",
			Optional = true,
		},
	},
}
