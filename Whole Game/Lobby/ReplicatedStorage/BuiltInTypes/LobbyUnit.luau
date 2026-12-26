--// Services \\--

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local catalog = require(ReplicatedStorage:WaitForChild("LobbyUnitCatalog"))

--// Registration \\--

return function(registry)
	local names, ids = {}, {}
	for _, unit in ipairs(catalog) do
		table.insert(names, unit.Name)
		ids[unit.Name] = unit.Id
	end

	local unitType = registry.Cmdr.Util.MakeEnumType("unit name", names)
	local parseName = unitType.Parse
	unitType.Parse = function(text)
		return ids[parseName(text)]
	end
	registry:RegisterType("lobbyUnit", unitType)
	registry:RegisterType(
		"lobbyUnitRarity",
		registry.Cmdr.Util.MakeEnumType("rarity", {
			"Common",
			"Uncommon",
			"Rare",
			"Epic",
			"Legendary",
			"Mythic",
			"Omega",
		})
	)
	registry:RegisterType(
		"lobbyStat",
		registry.Cmdr.Util.MakeEnumType("unit stat", { "Damage", "Range", "SPA", "All" })
	)
	registry:RegisterType(
		"lobbyStatTier",
		registry.Cmdr.Util.MakeEnumType("stat tier", { "F", "E", "D", "C", "B", "A", "S" })
	)
	local traitIds = {
		Powerful = "Powerful",
		Swift = "Swift",
		Rang = "Range",
		Adapt = "Adept",
		Radiant = "Radiant",
		Lightning = "Lighting",
		Acceleration = "Ascension",
		Fortune = "Fortune",
		Ethereal = "Ethereal",
		Celestial = "Celestial",
		Golden = "Golden",
		Astral = "Astral",
		Aurora = "Aurora",
		Xenith = "Xenith",
		Warrior = "Warrior",
		Hunter = "Hunter",
	}
	local traitNames = {}
	for name in pairs(traitIds) do
		table.insert(traitNames, name)
	end
	table.sort(traitNames)
	local traitType = registry.Cmdr.Util.MakeEnumType("trait", traitNames)
	local parseTrait = traitType.Parse
	traitType.Parse = function(text)
		return traitIds[parseTrait(text)]
	end
	registry:RegisterType("lobbyTrait", traitType)
end
