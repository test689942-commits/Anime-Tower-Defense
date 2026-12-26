--// Configuration \\--

return {
	Name = "giveCoins",
	Aliases = { "coins" },
	Description = "Give Coins to an online player.",
	Group = "DefaultAdmin",
	Args = {
		{
			Type = "player",
			Name = "Target",
			Description = "Player receiving Coins.",
		},
		{
			Type = "number",
			Name = "Amount",
			Description = "Positive whole number of Coins to give.",
		},
	},
}
