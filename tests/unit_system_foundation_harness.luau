local catalog = require("../shared/UnitSystem/UnitCatalog")
local migration = require("../shared/UnitSystem/RemoveTempUnits")

local sukuna = catalog.Get("Sukuna")
assert(sukuna and sukuna.Rarity == "Mythic" and sukuna.CombatHandler == "Sukuna")
assert(sukuna.BaseStats.Damage == 50 and sukuna.BaseStats.Range == 18 and sukuna.BaseStats.SPA == 6)
assert(#sukuna.Upgrades == 6 and sukuna.Upgrades[6].Range == 30)
assert(sukuna.Attacks[4].CanTargetAir == true and sukuna.Attacks[4].Shape == "FullAoE")
assert(catalog.Get("TempUnit") == nil and catalog.Get("Unknown") == nil)
assert(#catalog.List() == 1)

local profile = {
	Inventory = {
		{ Id = "a", UnitId = "TempUnit" },
		{ Id = "b", UnitId = "Sukuna", Trait = "Adept" },
		{ Id = "c", UnitId = "TempUnit_Omega" },
		{ Id = "d", UnitId = "Other" },
	},
	Equipped = { "a", "d", "c", "b" },
	Gems = 123,
	Coins = 456,
	Progress = { TraitTokens = 9 },
}
local inventory, equipped = profile.Inventory, profile.Equipped
assert(migration.Apply(profile) == 2)
assert(profile.Inventory == inventory and profile.Equipped == equipped)
assert(#inventory == 2 and inventory[1].Id == "b" and inventory[2].Id == "d")
assert(#equipped == 2 and equipped[1] == "d" and equipped[2] == "b")
assert(profile.Gems == 123 and profile.Coins == 456 and profile.Progress.TraitTokens == 9)
assert(inventory[1].Trait == "Adept" and migration.Apply(profile) == 0)

local existing = require("../Whole Game/Game/ServerScriptService/GameTowers/UnitDefinitions").Get("Sukuna")
assert(sukuna.PlacementCost == existing.PlacementCost and sukuna.StartingAttack == existing.StartingAttack)
for _, stat in ipairs({ "Damage", "Range", "SPA" }) do
	assert(sukuna.BaseStats[stat] == existing.BaseStats[stat])
end
for index, upgrade in ipairs(existing.Upgrades) do
	for _, key in ipairs({ "Cost", "Damage", "Range", "SPA", "AttackIndex" }) do
		assert(sukuna.Upgrades[index][key] == upgrade[key])
	end
end
for index, attack in ipairs(existing.Attacks) do
	for _, key in ipairs({ "Name", "Animation", "Shape", "CanTargetAir" }) do
		assert(sukuna.Attacks[index][key] == attack[key])
	end
end
