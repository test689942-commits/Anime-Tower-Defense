--// Validation \\--

local SummonPool = {}

local function finitePositive(value)
	return type(value) == "number" and value == value and value > 0 and value < math.huge
end

local function validate(entries, ranks)
	assert(type(entries) == "table" and #entries > 0, "Summon pool must not be empty")
	assert(type(ranks) == "table", "Rarity ranks are required")
	local ids = {}
	for _, entry in ipairs(entries) do
		local definition = entry.Definition
		assert(type(definition) == "table" and type(definition.Id) == "string" and definition.Id ~= "", "Invalid summon unit")
		assert(type(definition.Name) == "string" and type(ranks[definition.Rarity]) == "number", "Invalid summon rarity")
		assert(finitePositive(entry.Weight) and not ids[definition.Id], "Invalid or duplicate summon weight")
		ids[definition.Id] = true
	end
end

local function choose(entries, minimumRank, ranks, random)
	local total = 0
	for _, entry in ipairs(entries) do
		if ranks[entry.Definition.Rarity] >= minimumRank then
			total += entry.Weight
		end
	end
	if total == 0 then
		return nil
	end
	local value = random() * total
	assert(value >= 0 and value < total, "Random value must be at least zero and less than one")
	local cumulative = 0
	local last
	for _, entry in ipairs(entries) do
		if ranks[entry.Definition.Rarity] >= minimumRank then
			last = entry.Definition
			cumulative += entry.Weight
			if value < cumulative then
				return entry.Definition
			end
		end
	end
	return last
end

--// Odds \\--

function SummonPool.Odds(entries, ranks)
	validate(entries, ranks)
	local total, rarityWeights = 0, {}
	for _, entry in ipairs(entries) do
		total += entry.Weight
		local rarity = entry.Definition.Rarity
		rarityWeights[rarity] = (rarityWeights[rarity] or 0) + entry.Weight
	end
	local odds = {}
	for rarity, weight in pairs(rarityWeights) do
		table.insert(odds, { Rarity = rarity, Chance = weight / total * 100 })
	end
	table.sort(odds, function(first, second)
		return ranks[first.Rarity] < ranks[second.Rarity]
	end)
	return odds
end

--// Selection \\--

function SummonPool.Roll(entries, ranks, limits, pity, random)
	validate(entries, ranks)
	assert(type(limits) == "table" and type(pity) == "table" and type(random) == "function", "Summon state is required")
	local highestAvailable = -math.huge
	for _, entry in ipairs(entries) do
		highestAvailable = math.max(highestAvailable, ranks[entry.Definition.Rarity])
	end
	local minimumRank = -math.huge
	for rarity, limit in pairs(limits) do
		local rank, count = ranks[rarity], pity[rarity]
		assert(type(rank) == "number" and type(limit) == "number" and limit > 0 and limit % 1 == 0, "Invalid pity limit")
		assert(type(count) == "number" and count >= 0 and count % 1 == 0 and count < math.huge, "Invalid pity count")
		if rank <= highestAvailable and count + 1 >= limit then
			minimumRank = math.max(minimumRank, rank)
		end
	end
	local selected = choose(entries, minimumRank, ranks, random)
	local updated = table.clone(pity)
	local selectedRank = ranks[selected.Rarity]
	for rarity, limit in pairs(limits) do
		local rank = ranks[rarity]
		if rank <= highestAvailable then
			updated[rarity] = selectedRank >= rank and 0 or math.min(pity[rarity] + 1, limit)
		end
	end
	return selected, updated
end

return SummonPool
