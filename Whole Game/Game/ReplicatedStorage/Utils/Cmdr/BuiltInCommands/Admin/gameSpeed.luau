--// Command \\--

return {
	Name = "gameSpeed",
	Aliases = { "speed" },
	Description = "Set the match speed to a positive multiplier.",
	Group = "DefaultAdmin",
	Args = {
		{
			Type = "number",
			Name = "multiplier",
			Description = "Positive multiplier, such as 0.5, 3 or 25.",
		},
	},
}
