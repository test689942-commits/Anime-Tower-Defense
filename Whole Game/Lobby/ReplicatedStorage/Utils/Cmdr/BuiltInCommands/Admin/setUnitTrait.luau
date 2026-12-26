--// Configuration \\--

return {
	Name = "setUnitTrait",
	Aliases = { "trait" },
	Description = "Set a trait on one owned unit.",
	Group = "DefaultAdmin",
	Args = {
		{ Type = "player", Name = "Target", Description = "Player who owns the unit." },
		{ Type = "lobbyUnit", Name = "Unit", Description = "Choose a unit name." },
		{ Type = "lobbyTrait", Name = "Trait", Description = "Choose the trait to apply." },
		{
			Type = "integer",
			Name = "Copy",
			Description = "Copy number if multiple are owned, in inventory order.",
			Optional = true,
		},
	},
}
