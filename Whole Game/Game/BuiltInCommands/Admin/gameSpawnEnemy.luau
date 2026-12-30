--// Command \\--

return {
	Name = "spawnEnemy",
	Aliases = { "sE" },
	Description = "Spawn Grunt, Runner, Brute, or Queen Ghoul during a match.",
	Group = "DefaultAdmin",
	Args = {
		{ Type = "string", Name = "Enemy", Description = "Grunt, Runner, Brute, or Queen Ghoul." },
		{ Type = "integer", Name = "Amount", Description = "How many to spawn, from 1 to 25.", Optional = true },
	},
}
