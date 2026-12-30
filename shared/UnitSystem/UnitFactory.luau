--// Helpers \\--

local UnitFactory = {}

local function round(value)
	return math.floor(value * 100 + 0.5) / 100
end

local function rollTier(weights, bonus, random)
	local total = 0
	for _, entry in ipairs(weights) do
		assert(type(entry) == "table" and type(entry[1]) == "string" and type(entry[2]) == "number" and entry[2] >= 0 and entry[2] < math.huge, "Invalid tier weight")
		total += entry[2] * (entry[1] == "F" and 1 or bonus)
	end
	assert(total > 0 and total < math.huge, "Invalid tier weights")
	local value = random() * total
	assert(value >= 0 and value < total, "Random value must be at least zero and less than one")
	local cumulative = 0
	for _, entry in ipairs(weights) do
		cumulative += entry[2] * (entry[1] == "F" and 1 or bonus)
		if value < cumulative then
			return entry[1]
		end
	end
	return weights[#weights][1]
end

--// Creation \\--

function UnitFactory.Create(definition, config, id, purchaseCost, random)
	assert(type(definition) == "table" and type(definition.Id) == "string" and type(definition.BaseStats) == "table", "Unit definition is required")
	assert(type(id) == "string" and id ~= "" and type(purchaseCost) == "number" and purchaseCost >= 0 and purchaseCost % 1 == 0 and purchaseCost < math.huge, "Invalid unit identity or cost")
	assert(type(random) == "function", "Random source is required")
	local bonus = config.StatRarityFactors[definition.Rarity]
	assert(type(bonus) == "number" and bonus > 0 and bonus < math.huge, "Unknown unit rarity")
	local tiers, stats = {}, {}
	for _, stat in ipairs({ "Damage", "Range", "SPA" }) do
		local base = definition.BaseStats[stat]
		assert(type(base) == "number" and base > 0 and base < math.huge, "Invalid base stat")
		local tier = rollTier(config.TierWeights, bonus, random)
		local multiplier = config.Multipliers[tier]
		assert(multiplier and type(multiplier.Power) == "number" and multiplier.Power > 0 and multiplier.Power < math.huge and type(multiplier.Speed) == "number" and multiplier.Speed > 0 and multiplier.Speed < math.huge, "Invalid tier multiplier")
		tiers[stat] = tier
		stats[stat] = stat == "SPA" and round(base / multiplier.Speed) or round(base * multiplier.Power)
	end
	return {
		Id = id,
		UnitId = definition.Id,
		Name = definition.Name,
		Rarity = definition.Rarity,
		Level = 1,
		XP = 0,
		PurchaseCost = purchaseCost,
		StatTiers = tiers,
		Stats = stats,
	}
end

return UnitFactory
