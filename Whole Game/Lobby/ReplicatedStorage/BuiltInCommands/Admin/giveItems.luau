--// Configuration \\--

return {
	Name = "giveItems",
	Description = "Grant Items to an online player.",
	Group = "DefaultAdmin",
	Args = {
		{ Type = "player", Name = "Target", Description = "Player receiving the grant." },
		{ Type = "string", Name = "ItemId", Description = "Catalog ID." },
		{ Type = "number", Name = "Amount", Description = "Positive whole amount." },
	},
}
