--// Configuration \\--

return {
	Name = "giveUnitLevels",
	Aliases = { "unitlvl" },
	Description = "Grant UnitLevels to an online player.",
	Group = "DefaultAdmin",
	Args = {
		{ Type = "player", Name = "Target", Description = "Player receiving the grant." },
		{ Type = "lobbyUnit", Name = "Unit", Description = "Choose an owned unit name." },
		{ Type = "number", Name = "Amount", Description = "Positive whole amount." },
		{
			Type = "integer",
			Name = "Copy",
			Description = "Copy number if multiple are owned, in inventory order.",
			Optional = true,
		},
	},
}
