--// Command \\--

return {
	Name = "spawnUnit",
	Aliases = { "sU" },
	Description = "Select an equipped unit for normal placement.",
	Group = "DefaultAdmin",
	Args = {
		{ Type = "string", Name = "Unit", Description = "Name of a placeable unit in your loadout." },
	},
}
