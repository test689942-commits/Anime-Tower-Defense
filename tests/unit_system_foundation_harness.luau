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

local pool = require("../shared/UnitSystem/SummonPool")
local factory = require("../shared/UnitSystem/UnitFactory")
local config = require("../Whole Game/Lobby/ServerScriptService/LobbyUnitServer/Config")
local ranks = config.RarityRank
local limits = config.StudioPityLimits
local entries = { { Definition = sukuna, Weight = 1 } }
local odds = pool.Odds(entries, ranks)
assert(#odds == 1 and odds[1].Rarity == "Mythic" and odds[1].Chance == 100)
local pity = { Legendary = 99, Mythic = 999, Omega = 4999 }
local picked, updated = pool.Roll(entries, ranks, limits, pity, function() return 0 end)
assert(picked == sukuna and updated.Legendary == 0 and updated.Mythic == 0 and updated.Omega == 4999)
assert(pity.Legendary == 99 and pity.Mythic == 999 and pity.Omega == 4999)
local unit = factory.Create(picked, config, "unique", 100, function() return 0 end)
assert(unit.UnitId == "Sukuna" and unit.Rarity == "Mythic" and unit.PurchaseCost == 100)
assert(unit.Stats.Damage == 50 and unit.Stats.Range == 18 and unit.Stats.SPA == 6)
local common = { Id = "Example", Name = "Example", Rarity = "Common", BaseStats = { Damage = 10, Range = 15, SPA = 4 } }
local omega = { Id = "ExampleOmega", Name = "Example Omega", Rarity = "Omega", BaseStats = { Damage = 20, Range = 16, SPA = 3 } }
local varied = { { Definition = common, Weight = 99 }, { Definition = omega, Weight = 1 } }
local normal = pool.Odds(varied, ranks)
assert(#normal == 2 and normal[1].Chance == 99 and normal[2].Chance == 1)
local selected = pool.Roll(varied, ranks, limits, { Legendary = 0, Mythic = 0, Omega = 4999 }, function() return 0 end)
assert(selected == omega)
local normalPick, nextPity = pool.Roll(varied, ranks, limits, { Legendary = 0, Mythic = 0, Omega = 0 }, function() return 0 end)
assert(normalPick == common and nextPity.Legendary == 1 and nextPity.Mythic == 1 and nextPity.Omega == 1)
local different = factory.Create(common, config, "other", 0, function() return 0 end)
assert(different.Stats.Damage == 10 and different.Stats.Range == 15 and different.Stats.SPA == 4)
assert(not pcall(pool.Roll, {}, ranks, limits, pity, function() return 0 end))
assert(not pcall(pool.Roll, entries, ranks, limits, pity, function() return 1 end))
