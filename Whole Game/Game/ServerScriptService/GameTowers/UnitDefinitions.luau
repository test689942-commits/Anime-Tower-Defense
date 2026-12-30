--// Unit Definitions \\--

local definitions = {
	Sukuna = {
		Id = "Sukuna",
		Name = "Sukuna",
		Rarity = "Mythic",
		ModelName = "Sukuna",
		PlacementCost = 800,
		FinalBaseRange = 30,
		BaseStats = {
			Damage = 50,
			Range = 18,
			SPA = 6,
		},
		Upgrades = {
			{ Cost = 600, Damage = 75, Range = 20, SPA = 6, AttackIndex = 1 },
			{ Cost = 1000, Damage = 110, Range = 22, SPA = 5.8, AttackIndex = 1 },
			{ Cost = 1600, Damage = 160, Range = 24, SPA = 5.5, AttackIndex = 2 },
			{ Cost = 2500, Damage = 230, Range = 27, SPA = 5.2, AttackIndex = 2 },
			{ Cost = 4000, Damage = 320, Range = 30, SPA = 5, AttackIndex = 3 },
			{ Cost = 6000, Damage = 420, Range = 30, SPA = 4.8, AttackIndex = 4 },
		},
		Attacks = {
			{ Name = "Dismantle", Animation = "Move 1", Shape = "Circle" },
			{ Name = "Cleave", Animation = "Move 2", Shape = "Line" },
			{ Name = "Flame Arrow", Animation = "Move 3", Shape = "Circle" },
			{ Name = "Malevolent Shrine", Animation = "Move 4", Shape = "FullAoE", CanTargetAir = true },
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
