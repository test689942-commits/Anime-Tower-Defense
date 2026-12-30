--// Unit Definitions \\--

local definitions = {
	Sukuna = {
		Id = "Sukuna",
		Name = "Sukuna",
		Rarity = "Mythic",
		ModelName = "Sukuna",
		PlacementCost = 800,
		BaseStats = {
			Damage = 50,
			Range = 18,
			SPA = 6,
		},
		Attacks = {
			{ Name = "Dismantle", Animation = "Move 1", Shape = "Line" },
			{ Name = "Cleave", Animation = "Move 2", Shape = "Cone" },
			{ Name = "Flame Arrow", Animation = "Move 3", Shape = "Circle" },
			{ Name = "Malevolent Shrine", Animation = "Move 4", Shape = "Circle" },
		},
		StartingAttack = 1,
	},
}

--// Lookup \\--

local UnitDefinitions = {}

function UnitDefinitions.Get(unitId)
	return definitions[unitId]
end

return UnitDefinitions
