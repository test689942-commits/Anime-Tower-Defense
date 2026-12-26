--// Configuration \\--

return {
	LobbyPlaceId = 110906534535723,
	GamePlaceId = 87309381238658,
	Maps = {
		{ Id = "Chapter1", Name = "Chapter 1", Modes = { Story = true, Infinite = true } },
		{ Id = "Chapter2", Name = "Chapter 2", Modes = { Story = true, Infinite = true } },
		{ Id = "Chapter3", Name = "Chapter 3", Modes = { Story = true, Infinite = true } },
	},
	Modes = { "Story", "Infinite" },
	Difficulties = { "Normal", "Hard", "Expert" },
	Rewards = {
		Story = {
			Normal = { Coins = 100, Gems = 10, TraitTokens = 0 },
			Hard = { Coins = 200, Gems = 20, TraitTokens = 1 },
			Expert = { Coins = 350, Gems = 35, TraitTokens = 2 },
		},
		Infinite = {
			Normal = { Coins = 150, Gems = 15, TraitTokens = 0 },
			Hard = { Coins = 300, Gems = 30, TraitTokens = 1 },
			Expert = { Coins = 500, Gems = 50, TraitTokens = 2 },
		},
	},
	Default = { Mode = "Story", Map = "Chapter1", Difficulty = "Normal" },
}
