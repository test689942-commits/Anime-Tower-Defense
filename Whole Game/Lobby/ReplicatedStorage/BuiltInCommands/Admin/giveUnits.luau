--// Configuration \\--

return {
	Name = "giveUnits",
	Aliases = { "unit" },
	Description = "Grant Units to an online player.",
	Group = "DefaultAdmin",
	Args = {
		{ Type = "player", Name = "Target", Description = "Player receiving the grant." },
		{ Type = "lobbyUnit", Name = "Unit", Description = "Choose a unit name." },
		{ Type = "number", Name = "Amount", Description = "Positive whole amount." },
		{
			Type = "lobbyUnitRarity",
			Name = "Rarity",
			Description = "Optional test rarity.",
			Optional = true,
		},
	},
}
