--// Variables \\--

local random = Random.new()
local RARITY_ORDER = {
	"Common",
	"Uncommon",
	"Rare",
	"Epic",
	"Legendary",
	"Mythic",
	"Omega",
	"Secret",
}

--// Functions \\--

local RARITY_CHANCES = {
	Common = 50,
	Uncommon = 25,
	Rare = 13,
	Epic = 7,
	Legendary = 3.5,
	Mythic = 1,
	Omega = 0.4,
	Secret = 0.1,
}

local function rollRarity()
	local roll = random:NextNumber(0, 100)
	local total = 0

	for _, rarity in RARITY_ORDER do
		total += RARITY_CHANCES[rarity]

		if roll <= total then
			return rarity
		end
	end

	return RARITY_ORDER[1]
end

local function rankStars(count, rarityFor)
	local rarities = {}

	for i = 1, count do
		table.insert(rarities, rarityFor(i) or "None")
	end

	table.sort(rarities, function(first, second)
		return (table.find(RARITY_ORDER, first) or 0) > (table.find(RARITY_ORDER, second) or 0)
	end)

	return rarities
end

return {
	order = RARITY_ORDER,
	roll = rollRarity,
	rankStars = rankStars,
}
