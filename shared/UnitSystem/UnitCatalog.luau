--// Definitions \\--

local definitions = {
	Sukuna = {
		Id = "Sukuna",
		Name = "Sukuna",
		Rarity = "Mythic",
		LobbyModelName = "Sukuna",
		MatchModelName = "Sukuna",
		CombatHandler = "Sukuna",
		AnimationFolder = "Sukuna's Anims",
		PlacementCost = 800,
		FinalBaseRange = 30,
		BaseStats = { Damage = 50, Range = 18, SPA = 6 },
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

local UnitCatalog = {}

function UnitCatalog.Get(unitId)
	if type(unitId) ~= "string" then
		return nil
	end
	return definitions[unitId]
end

function UnitCatalog.List()
	local result = {}
	for _, definition in pairs(definitions) do
		table.insert(result, definition)
	end
	table.sort(result, function(first, second)
		return first.Id < second.Id
	end)
	return result
end

return UnitCatalog
