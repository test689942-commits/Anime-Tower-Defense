--// Configuration \\--

return {
	Name = "giveGems",
	Aliases = { "gems" },
	Description = "Give Gems to an online player.",
	Group = "DefaultAdmin",
	Args = {
		{ Type = "player", Name = "Target", Description = "Player receiving Gems." },
		{ Type = "number", Name = "Amount", Description = "Positive whole amount." },
	},
}
