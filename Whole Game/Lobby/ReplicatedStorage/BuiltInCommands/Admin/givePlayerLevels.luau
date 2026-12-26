--// Configuration \\--

return {
	Name = "givePlayerLevels",
	Aliases = { "playerlvl" },
	Description = "Give player levels to an online player.",
	Group = "DefaultAdmin",
	Args = {
		{ Type = "player", Name = "Target", Description = "Player receiving player levels." },
		{ Type = "number", Name = "Amount", Description = "Positive whole amount." },
	},
}
