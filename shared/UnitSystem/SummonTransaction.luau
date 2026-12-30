--// Dependencies \\--

local SummonPool = require(script.Parent:WaitForChild("SummonPool"))
local UnitFactory = require(script.Parent:WaitForChild("UnitFactory"))
local SummonTransaction = {}

--// Staging \\--

function SummonTransaction.Stage(state, entries, config, count, newId, random)
	if count ~= 1 and count ~= 10 then
		return nil, "Invalid summon amount"
	end
	if type(state) ~= "table" or type(state.Inventory) ~= "table" or type(state.AutoSell) ~= "table" or type(state.Pity) ~= "table" then
		return nil, "Invalid summon state"
	end
	if type(state.Gems) ~= "number" or state.Gems ~= state.Gems or state.Gems < 0 or state.Gems >= math.huge or state.Gems % 1 ~= 0 then
		return nil, "Gems unavailable"
	end
	local cost = config.SummonPrice * count
	if state.Gems < cost then
		return nil, "Not enough Gems"
	end
	local stagedPity = table.clone(state.Pity)
	local summoned, kept, refund = {}, {}, 0
	local ids = {}
	for _, owned in ipairs(state.Inventory) do
		if type(owned) ~= "table" or type(owned.Id) ~= "string" or ids[owned.Id] then
			return nil, "Invalid inventory"
		end
		ids[owned.Id] = true
	end
	for _ = 1, count do
		local definition
		definition, stagedPity = SummonPool.Roll(entries, config.RarityRank, config.StudioPityLimits, stagedPity, random)
		local id = newId()
		if type(id) ~= "string" or id == "" or ids[id] then
			return nil, "Could not generate a unique unit ID"
		end
		ids[id] = true
		local unit = UnitFactory.Create(definition, config, id, config.SummonPrice, random)
		if state.AutoSell[unit.Rarity] then
			unit.AutoSold = true
			unit.SellRefund = math.floor(unit.PurchaseCost * config.SellRefundRate)
			refund += unit.SellRefund
		else
			table.insert(kept, unit)
		end
		table.insert(summoned, unit)
	end
	if #state.Inventory + #kept > config.MaxInventory then
		return nil, "Inventory full: not enough room for kept units"
	end
	return {
		Summoned = summoned,
		Kept = kept,
		Pity = stagedPity,
		Gems = state.Gems - cost + refund,
		AutoSellRefund = refund,
	}
end

return SummonTransaction
