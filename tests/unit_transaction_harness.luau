local entries = { { Definition = catalog.Get("Sukuna"), Weight = 1 } }
local state = {
	Inventory = {},
	AutoSell = {},
	Pity = { Legendary = 5, Mythic = 10, Omega = 20 },
	Gems = 1000,
}
local serial = 0
local function newId()
	serial += 1
	return tostring(serial)
end
local function random()
	return 0
end
local staged = transaction.Stage(state, entries, config, 10, newId, random)
assert(staged and #staged.Kept == 10 and #staged.Summoned == 10 and staged.Gems == 0)
assert(staged.Pity.Mythic == 0 and staged.Pity.Omega == 20)
assert(state.Gems == 1000 and #state.Inventory == 0 and state.Pity.Mythic == 10)
state.AutoSell.Mythic = true
staged = transaction.Stage(state, entries, config, 10, newId, random)
assert(staged and #staged.Kept == 0 and staged.Gems == 500 and staged.AutoSellRefund == 500)
assert(staged.Summoned[1].AutoSold and staged.Summoned[1].SellRefund == 50)
state.AutoSell.Mythic = false
for index = 1, config.MaxInventory do
	state.Inventory[index] = { Id = "owned" .. index }
end
local failed, reason = transaction.Stage(state, entries, config, 1, newId, random)
assert(not failed and string.find(reason, "Inventory full"))
assert(state.Gems == 1000 and #state.Inventory == config.MaxInventory and state.Pity.Mythic == 10)
state.Inventory = {}
failed = transaction.Stage(state, entries, config, 10, function() return "duplicate" end, random)
assert(not failed and state.Gems == 1000 and #state.Inventory == 0)
state.Gems = 0
failed, reason = transaction.Stage(state, entries, config, 1, newId, random)
assert(not failed and reason == "Not enough Gems")
