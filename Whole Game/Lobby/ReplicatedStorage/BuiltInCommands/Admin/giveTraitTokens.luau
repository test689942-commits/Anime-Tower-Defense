--// Configuration \\--

return {
	Name = "giveTraitTokens",
	Aliases = { "tokens" },
	Description = "Give Trait Tokens to an online player.",
	Group = "DefaultAdmin",
	Args = {
		{ Type = "player", Name = "Target", Description = "Player receiving Trait Tokens." },
		{ Type = "number", Name = "Amount", Description = "Positive whole amount." },
	},
}
